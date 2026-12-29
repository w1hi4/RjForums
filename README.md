# Ashnora — IT Department Community Forum (RjForums)

**Ashnora** *(inspired by Ramniranjan Jhunjhunwala College's motto **"Vidya Amritam Ashnute"** — attaining timeless knowledge through community)* is a complete, reproducible **IT Department** forum built on **[Discourse](https://github.com/discourse/discourse)** (GPL-2.0-or-later) for:

> **Department of Information Technology — Ramniranjan Jhunjhunwala College of Arts, Science & Commerce (Empowered Autonomous), Ghatkopar, Mumbai**

All custom functionality lives cleanly in **`plugins/rj-college`** and declarative setup scripts — **no Discourse core files are edited**.

---

## Project Structure

```text
RjForums/
├── config/
│   └── college_setup.yml        # Forum name, auth settings, 6 categories, 3 groups
├── scripts/
│   ├── setup.sh                 # Full one-command setup (clones Discourse, mounts plugin, migrates, configures)
│   ├── configure_college.rb     # Applies config/college_setup.yml idempotently
│   ├── start.sh                 # Starts the local Discourse dev server (loads optional .env)
│   └── test.sh                  # Runs all RSpec tests for plugins/rj-college
├── plugins/
│   └── rj-college/              # Custom Discourse plugin (backend, frontend, migrations, specs)
├── .env.example                 # SMTP environment variable template (NO real passwords)
├── .gitignore                   # Blocks .env, keys, and real student CSVs
├── LICENSE                      # GPL-2.0-or-later notice (preserving Discourse license)
├── README.md                    # This file
└── VIVA_GUIDE.md                # Simple explanation of every file for viva prep
```

---

## What Was Configured & Built

### 1. College Forum Setup (`config/college_setup.yml`)
- **Forum Title:** `Hindi Vidya Prachar Samiti's RAMNIRANJAN JHUNJHUNWALA COLLEGE OF ARTS, SCIENCE & COMMERCE (EMPOWERED AUTONOMOUS) Forum`
- **Access Control:** `login_required = true`, `must_approve_users = true`, `hide_email_address_taken = true`
- **Categories:** `M.Sc. IT`, `B.Sc. IT`, `Practical Doubts`, `Projects`, `Internships`, `Alumni`
- **Groups:** `Students`, `Teachers`, `Alumni`

### 2. Custom Plugin (`plugins/rj-college`)
- **Admin CSV Upload** (`/admin/plugins/rj-college`): upload a CSV of student `roll_number,course,email` (or `roll_number,course`).
- **College Email-Only Signup (Default):** requires an `@rjcollege.edu.in` email address on signup. *(Roll number input is built-in and toggled via `rj_college_require_roll_number = false`; admins can re-enable it anytime in Admin → Settings.)*
- **No Auto-Approval:** matching the CSV never approves a user automatically; an admin must manually review and approve every account in `/review?type=ReviewableUser`.
- **One Account Per Student Record:** PostgreSQL unique indexes + row locks (`FOR UPDATE`) guarantee a single CSV record can be claimed by only one account. Deleting/rejecting a pending user automatically releases it.
- **Anti-Enumeration:** signup never reveals whether an email or roll number exists in the CSV (or whether an email is already registered).
- **Rate Limiting:** repeated unmatched signup attempts are limited per IP using Discourse's built-in `RateLimiter`.
- **Admin-Only Privacy:** roll numbers, CSV records, and match status badges are protected by `AdminConstraint`, `ensure_admin`, and `ReviewableUserSerializer` `include_condition: -> { scope.is_admin? }`.
- **Official RJ College Branding & Theme:** uses the official RJC emblem (`plugins/rj-college/public/images/`), a crisp horizontal header logo lockup, favicon, custom **`RJ College Official`** Discourse color scheme (`#D91E48` Crimson, `#1A4E7A` Scholar Navy, `#E5A900` Gold), global theme stylesheet (`rj-college-theme.scss`), branded login hero (`above-login`), college access note (`below-login-buttons`), and official footer (`below-footer`).

---

## How to Run on a Fresh Windows PC (WSL2 Ubuntu 24.04 + Docker)

1. Install **Docker Desktop** with **WSL2** and **Ubuntu 24.04** integration enabled.
2. Open Ubuntu 24.04 and run:
   ```bash
   cd /mnt/f/w4hid_discourse   # or wherever you cloned RjForums
   chmod +x scripts/*.sh
   ./scripts/setup.sh
   ```
   *(Discourse core is cloned into `~/discourse` — kept fast on Ubuntu's ext4 filesystem, not `/mnt/c`.)*
3. Start the forum:
   ```bash
   ./scripts/start.sh
   ```
4. Open **`http://localhost:3000`** in your browser and register your initial admin account.
5. Admin CSV upload page: **`http://localhost:3000/admin/plugins/rj-college`**
6. Pending user review queue: **`http://localhost:3000/review?type=ReviewableUser`**

---

## Sending Real Local Development Emails (No Secrets in Git!)

1. Copy `.env.example` to `.env` (`.env` is git-ignored):
   ```bash
   cp .env.example .env
   ```
2. Fill in your SMTP settings (e.g., Gmail App Password or college SMTP) inside `.env`.
3. Restart `./scripts/start.sh` — it loads `.env` automatically into the container.

---

## Running Automated Tests

```bash
./scripts/test.sh
```
Tests run against dummy student data only (`plugins/rj-college/spec/fixtures/dummy_students.csv`) and verify:
- CSV import (`roll_number,course,email` and `roll_number,course`)
- Admin-only access protection
- Required `@rjcollege.edu.in` domain & email-only signup mode (plus optional roll number mode)
- Zero enumeration leak on signup and `/u/check_email`
- No auto-approval on CSV match
- Uniqueness (one account per CSV record) & release on user delete
- Rate limiting repeated wrong attempts (`HTTP 429`)
- Admin-only Review Queue visibility
- Full lifecycle: **signup → email activation → blocked while unapproved → admin review → approval → first login**

---

## Viva Preparation
See [VIVA_GUIDE.md](VIVA_GUIDE.md) for a plain-English explanation of every file and common viva questions.

## Attribution & License
Built on **[Discourse](https://github.com/discourse/discourse)** (GPL-2.0-or-later).  
Original Discourse copyright and license notices are preserved — see [LICENSE](LICENSE).
