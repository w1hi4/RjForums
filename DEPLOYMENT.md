# Ashnora — Production VPS Deployment Guide

This guide walks step-by-step through deploying **Ashnora — IT Department Community Forum (`RjForums`)** onto a live **Ubuntu 24.04 LTS Linux VPS** using Discourse's official **`discourse_docker`** production setup with HTTPS, PostgreSQL, Redis, Sidekiq, SMTP email delivery, and your custom **`plugins/rj-college`** plugin.

> **Why a VPS?** Discourse requires Rails, PostgreSQL, Redis, Sidekiq, persistent storage, and SMTP. Static/serverless platforms (GitHub Pages, Vercel, Netlify) cannot host it.

---

## Table of Contents

1. [Production Architecture Diagram](#1-production-architecture-diagram)
2. [Requirements & Recommended Hosting](#2-requirements--recommended-hosting)
3. [Step 1 — DNS & Email Domain Setup](#3-step-1--dns--email-domain-setup)
4. [Step 2 — Provision & Harden the VPS](#4-step-2--provision--harden-the-vps)
5. [Step 3 — Install Official Discourse Production Docker](#5-step-3--install-official-discourse-production-docker)
6. [Step 4 — Mount the Custom `rj-college` Plugin (`app.yml`)](#6-step-4--mount-the-custom-rj-college-plugin-appyml)
7. [Step 5 — Rebuild & Launch Production Ashnora](#7-step-5--rebuild--launch-production-ashnora)
8. [Step 6 — Apply College Setup (`college_setup.yml` & `/guidelines`)](#8-step-6--apply-college-setup-college_setupyml--guidelines)
9. [Step 7 — Post-Launch Admin & Security Hardening](#9-step-7--post-launch-admin--security-hardening)
10. [Step 8 — Backups, Restore & Scheduled Maintenance](#10-step-8--backups-restore--scheduled-maintenance)
11. [Updating Ashnora Later](#11-updating-ashnora-later)
12. [Troubleshooting](#12-troubleshooting)
13. [Optional: Private GitHub Repository Deploy Key](#13-optional-private-github-repository-deploy-key)

---

## 1. Production Architecture Diagram

```mermaid
flowchart LR
    U["Students, Faculty & Alumni"] -->|"HTTPS :443 (TLS / Let's Encrypt)"| FW["UFW Firewall (22, 80, 443)"]
    FW --> NG["Nginx Reverse Proxy (inside discourse_docker)"]
    subgraph VPS["Ubuntu 24.04 LTS VPS (2 vCPU / 4+ GB RAM / 40+ GB SSD)"]
        NG --> RAILS["Discourse Production Rails (Unicorn / Pitchfork)"]
        RAILS --> PLG["Custom Plugin: plugins/rj-college"]
        RAILS <--> PG[("PostgreSQL (Persistent Volume)")]
        RAILS <--> RD[("Redis (Cache, Sessions, RateLimiter, Sidekiq)")]
        RD <--> SK["Sidekiq Background Jobs"]
        RAILS <--> VOL[("Uploads & Backups (/var/discourse/shared/standalone)")]
    end
    SK -->|"STARTTLS :587"| SMTP["Production SMTP (College SMTP / Brevo / Postmark / SES)"]
    SMTP --> U
    VOL -.->|"Daily Off-Server Backup"| BK["Object Storage (S3 / Backblaze / Remote Backup)"]
```

---

## 2. Requirements & Recommended Hosting

| Item | Minimum (500–2,000 users) | Comfortable (2,000–10,000 users) |
|---|---|---|
| **OS** | Ubuntu 24.04 LTS (64-bit) | Ubuntu 24.04 LTS (64-bit) |
| **CPU** | 2 vCPU | 4 vCPU |
| **RAM** | 4 GB *(recommended; 2 GB needs swap)* | 8 GB |
| **Disk** | 40 GB SSD/NVMe | 80 GB SSD/NVMe |
| **Domain** | e.g., `ashnora.rjcollege.edu.in` or custom domain | Same |
| **SMTP Provider** | College SMTP, Brevo, Postmark, Mailgun, or AWS SES | Same |

**Reliable VPS providers:** Hetzner Cloud, DigitalOcean, Linode / Akamai, AWS Lightsail / EC2, or Oracle Cloud Always Free (Ubuntu with 4+ GB RAM).

> **Tip:** Avoid personal Gmail for production student launches (daily sending caps and spam-filtering issues). Use your college's official SMTP relay or a free-tier transactional SMTP provider verified with SPF, DKIM, and DMARC.

---

## 3. Step 1 — DNS & Email Domain Setup

In your DNS manager (College IT Cell / Cloudflare / registrar):

| Record Type | Host / Name | Value | Purpose |
|---|---|---|---|
| `A` | `ashnora` *(or `@`)* | `<YOUR_VPS_PUBLIC_IP>` | Routes traffic to your VPS |
| `TXT` *(SPF)* | `@` or sending subdomain | Provided by your SMTP service | Prevents spoofing & spam folder delivery |
| `TXT` / `CNAME` *(DKIM)* | Provided by SMTP | Provided by your SMTP service | Cryptographically signs outgoing emails |
| `TXT` *(DMARC)* | `_dmarc` | `v=DMARC1; p=quarantine; rua=mailto:admin@yourdomain` | Protects sender reputation |

Wait until `ping ashnora.yourdomain.edu.in` (or `nslookup`) resolves to `<YOUR_VPS_PUBLIC_IP>` before running `./discourse-setup` so Let's Encrypt can issue your SSL certificate automatically.

---

## 4. Step 2 — Provision & Harden the VPS

SSH into your new Ubuntu 24.04 server:

```bash
ssh root@<YOUR_VPS_PUBLIC_IP>

# Update OS packages and install required tools
apt update && apt upgrade -y
apt install -y git curl ufw fail2ban docker.io

# Enable Docker on boot
systemctl enable --now docker

# Configure firewall: allow SSH, HTTP (Let's Encrypt), and HTTPS only
ufw default deny incoming
ufw default allow outgoing
ufw allow 22/tcp
ufw allow 80/tcp
ufw allow 443/tcp
ufw enable
ufw status verbose
```

**Recommended SSH hardening:**
- Create a non-root sudo user and add your SSH public key (`~/.ssh/authorized_keys`).
- Disable password authentication (`PasswordAuthentication no`) in `/etc/ssh/sshd_config`, then `systemctl reload ssh`.

---

## 5. Step 3 — Install Official Discourse Production Docker

```bash
git clone https://github.com/discourse/discourse_docker.git /var/discourse
cd /var/discourse
chmod 700 containers
./discourse-setup
```

When prompted, enter:
- **Hostname:** your domain (e.g., `ashnora.rjcollege.edu.in`)
- **Email address for admin account(s):** comma-separated list (becomes `DISCOURSE_DEVELOPER_EMAILS`)
- **SMTP server address, port (`587`), username, password, and notification email**
- **Let's Encrypt email** (for automatic free SSL/TLS certificates)

`./discourse-setup` generates `/var/discourse/containers/app.yml` and runs an initial build. If you prefer to add the `rj-college` plugin in the first build itself, cancel after `app.yml` is written (or just run Step 4 + Step 5 right after).

---

## 6. Step 4 — Mount the Custom `rj-college` Plugin (`app.yml`)

Because `rj-college` lives inside the **`plugins/rj-college`** subfolder of the `RjForums` monorepo, copy it into `$home/plugins/rj-college` during the Docker build via the `after_code` hook.

Edit `/var/discourse/containers/app.yml`:

```bash
nano /var/discourse/containers/app.yml
```

Find the `hooks:` section and update `after_code:` to:

```yaml
hooks:
  after_code:
    - exec:
        cd: $home/plugins
        cmd:
          - git clone https://github.com/discourse/docker_manager.git
          - git clone --depth 1 https://github.com/w1hi4/RjForums.git /tmp/rjforums
          - rm -rf $home/plugins/rj-college
          - cp -r /tmp/rjforums/plugins/rj-college $home/plugins/rj-college
          - rm -rf /tmp/rjforums
```

> **Note:** Check YAML indentation carefully (2 spaces per level). Never commit real SMTP passwords or student CSV files to GitHub.

---

## 7. Step 5 — Rebuild & Launch Production Ashnora

```bash
cd /var/discourse
./launcher rebuild app
```

First build takes **~8–15 minutes**. During the rebuild, Discourse automatically:
1. Installs your `rj-college` plugin and compiles all JS/GJS/SCSS assets (`rj-college-theme.scss`, logos, modals, admin panel).
2. Runs your database migration (`20261229000001_create_rj_college_tables.rb`).
3. Configures Nginx + free Let's Encrypt HTTPS/TLS certificate.
4. Starts PostgreSQL, Redis, Unicorn/Pitchfork, and Sidekiq inside the `app` container.

Verify the container is running:
```bash
docker ps
curl -I https://your-domain.com
```

---

## 8. Step 6 — Apply College Setup (`college_setup.yml` & `/guidelines`)

Once the app is running, run `configure_college.rb` **inside the production container** to apply your Ashnora branding, settings, disabled bundled plugins, categories/subcategories, groups, Welcome topic, rewritten `/guidelines`, and dashboard cleanup idempotently:

```bash
cd /var/discourse
./launcher enter app

git clone --depth 1 https://github.com/w1hi4/RjForums.git /tmp/rjforums
cp /tmp/rjforums/config/college_setup.yml /tmp/college_setup.yml
RAILS_ENV=production COLLEGE_CONFIG_PATH=/tmp/college_setup.yml \
  bundle exec rails runner /tmp/rjforums/scripts/configure_college.rb
rm -rf /tmp/rjforums /tmp/college_setup.yml

exit
```

This command is **idempotent** — safe to re-run anytime without duplicating categories or groups.

---

## 9. Step 7 — Post-Launch Admin & Security Hardening

Visit **`https://your-domain.com`** and register your initial admin account, then verify every item below:

| Setting / Check | Location | Recommended Value | Why |
|---|---|---|---|
| **Force HTTPS** | Admin → Security | `true` | Forces all traffic, logins, and cookies over TLS |
| **Admin 2FA** | Admin → Security | `enforce_second_factor = "staff"` *(or `"all"`)* | Protects admin panel even if a password leaks |
| **Private Access** | Admin → Login | `login_required = true` | Blocks anonymous access completely |
| **Manual Approval** | Admin → Login | `must_approve_users = true` | Admin must approve every account manually |
| **Anti-Enumeration** | Admin → Login | `hide_email_address_taken = true` | Prevents checking who has registered |
| **Domain Gate** | Admin → Site Settings (`rj_college`) | `rj_college_email_domain = "rjcollege.edu.in"` | Enforces college email on public signups |
| **Campus Wi-Fi NAT Limit** | Admin → Site Settings (`rate_limits`/`spam`) | Raise `max_new_accounts_per_registration_ip` (e.g., `25`–`50`) during orientation | Prevents blocking legitimate students sharing one college Wi-Fi IP |
| **Email Change Confirmation** | Admin → Email | `true` if college emails stay active; `false` if alumni lose college email access | Balances takeover protection vs. alumni recovery |
| **SMTP Verification** | Admin → Email → Email logs | Send a test email & confirm `Sent` | Confirms SPF/DKIM/DMARC deliverability |
| **Student CSV Roster** | `/admin/plugins/rj-college/roster` | Upload real CSV (`roll_number,course,email`) | Never store real student CSVs in Git |
| **Rotate Dev Secrets** | Google / Linux | Revoke old dev App Password & change WSL password | Cleans up credentials used during local testing |

---

## 10. Step 8 — Backups, Restore & Scheduled Maintenance

### Automatic Daily Backups
1. Open **Admin → Advanced → Backups** (`/admin/backups`).
2. Confirm `backup_frequency` is set to **`1`** (daily) and `maximum_backups` is **`7`–`14`**.
3. For real safety against VPS disk failure, configure off-server **S3 / Backblaze B2** backup storage in Discourse settings (`enable_s3_backups`).

### Manual CLI Backup
```bash
cd /var/discourse
./launcher enter app
RAILS_ENV=production discourse backup
exit
# Backups are stored on host at: /var/discourse/shared/standalone/backups/default/
```

### Restore a Backup
1. Copy the `.tar.gz` backup into `/var/discourse/shared/standalone/backups/default/`.
2. Enable restore in Admin → Backups (or via CLI):
```bash
cd /var/discourse
./launcher enter app
discourse enable_restore
discourse restore <backup-filename.tar.gz>
exit
```

---

## 11. Updating Ashnora Later

Whenever you push new changes to `RjForums` (or Discourse releases security updates):

```bash
cd /var/discourse
git pull
./launcher rebuild app
```

Because **zero Discourse core files were modified**, upstream Discourse security updates merge smoothly without conflicts.

---

## 12. Troubleshooting

| Issue | Fix |
|---|---|
| **Plugin changes didn't appear after rebuild** | Confirm the `after_code` block in `/var/discourse/containers/app.yml` has valid YAML indentation and points to the right branch/repo; inspect build logs during `./launcher rebuild app`. |
| **SSL certificate failed during setup** | Verify DNS `A` record points to the VPS IP, ports `80` and `443` are open in both `ufw` and your cloud provider's security group, then re-run `./launcher rebuild app`. |
| **Activation emails not arriving / in spam** | Check **Admin → Email → Email logs** (`/admin/email/logs`), verify SMTP port `587` credentials, and check SPF/DKIM/DMARC DNS records using [mail-tester.com](https://www.mail-tester.com/). |
| **Out of memory during rebuild** | Add a 2–4 GB swap file (`fallocate -l 4G /swapfile && chmod 600 /swapfile && mkswap /swapfile && swapon /swapfile`) or upgrade VPS RAM to 4 GB. |
| **Students on campus Wi-Fi blocked from signing up** | Temporarily increase `max_new_accounts_per_registration_ip` or invite students in batches using Admin **Invite** (`/new-invite`). |
| **Inspect live production logs** | Run `cd /var/discourse && ./launcher logs app` or inspect `/var/discourse/shared/standalone/log/rails/production.log`. |

---

## 13. Optional: Private GitHub Repository Deploy Key

If you ever switch `w1hi4/RjForums` to a **private** GitHub repository:

1. Generate an SSH deploy key on the VPS (`ssh-keygen -t ed25519 -f /root/.ssh/rjforums_deploy -N ""`).
2. Add `/root/.ssh/rjforums_deploy.pub` as a **read-only Deploy Key** in GitHub → **Settings → Deploy keys**.
3. Use a fine-grained read-only GitHub token or mounted SSH key inside `app.yml` — never hardcode secrets in a public repository.

---

## Attribution & License

Built on **[Discourse](https://github.com/discourse/discourse)** (GPL-2.0-or-later). See [README.md](README.md), [VIVA_GUIDE.md](VIVA_GUIDE.md), and [LICENSE](LICENSE).
