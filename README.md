# Ashnora — IT Department Community Forum (`RjForums`)

**Ashnora** *(inspired by Ramniranjan Jhunjhunwala College's motto **"विद्या अमृतं अश्नुते" — Vidya Amritam Ashnute**: attaining timeless knowledge through learning)* is a private, production-deployed **Information Technology Department** community forum built on **[Discourse](https://github.com/discourse/discourse)** (`2027.1.0-latest`, Rails `8.1.4.1`, Ruby `4.0.0`, GPL-2.0-or-later) for:

> **Hindi Vidya Prachar Samiti's Ramniranjan Jhunjhunwala College of Arts, Science & Commerce (Empowered Autonomous)**  
> NAAC Re-Accredited 'A' Grade · ESTD. 1963 · Ghatkopar (West), Mumbai – 400086

- **Live Production URL:** **`https://ashnora.me`** *(Azure Ubuntu 24.04 LTS · **Cloudflare Proxied + Full (strict) TLS** · Let's Encrypt Origin Cert · Brevo SMTP · Cloudflare Email Routing)*
- **Official Addresses:** `admin@ashnora.me` (Admin) · `contact@ashnora.me` (Contact) · `noreply@ashnora.me` (Outbound Notifications)
- **Repository:** `https://github.com/w1hi4/RjForums` *(Enterprise GitHub Actions CI/CD with CodeQL, Gitleaks, ShellCheck & automated production deploys)*

All custom logic, verification, domain access control, alumni onboarding, branding, responsive auth cards, and UI streamlining live strictly inside **`plugins/rj-college/`**, **`config/`**, **`scripts/`**, and **`.github/`** — **zero Discourse core files are modified**.

---

## Table of Contents

1. [Key Features Overview](#1-key-features-overview)
2. [System Architecture Diagrams (Production & Local)](#2-system-architecture-diagrams-production--local)
3. [Database Schema & ER Diagram](#3-database-schema--er-diagram)
4. [Student Onboarding & Verification Sequence Diagram](#4-student-onboarding--verification-sequence-diagram)
5. [Alumni Invite & Domain Access Control Diagram](#5-alumni-invite--domain-access-control-diagram)
6. [Security, Password Reset & Defense-in-Depth](#6-security-password-reset--defense-in-depth)
7. [API Endpoints & Routes](#7-api-endpoints--routes)
8. [Verification Statuses & How Matching Works](#8-verification-statuses--how-matching-works)
9. [Forum Structure: Categories, Chat Channels, Live Rooms & Groups](#9-forum-structure-categories-chat-channels-live-rooms--groups)
10. [Active Plugins & UI Streamlining Summary](#10-active-plugins--ui-streamlining-summary)
11. [Capacity, Performance & 1,000-User Rollout Guide](#11-capacity-performance--1000-user-rollout-guide)
12. [Configuration Reference](#12-configuration-reference)
13. [User Manual (Students, Faculty & Alumni)](#13-user-manual-students-faculty--alumni)
14. [Admin Operations Handbook (Complete Admin Manual)](#14-admin-operations-handbook-complete-admin-manual)
15. [Repository Structure](#15-repository-structure)
16. [Local Setup Guide (Windows + WSL2 + Docker)](#16-local-setup-guide-windows--wsl2--docker)
17. [Email Architecture (Cloudflare Email Routing + Brevo SMTP)](#17-email-architecture-cloudflare-email-routing--brevo-smtp)
18. [Enterprise CI/CD Pipeline (`GitHub Actions`)](#18-enterprise-cicd-pipeline-github-actions)
19. [Automated Testing (`21` RSpec Examples)](#19-automated-testing-21-rspec-examples)
20. [Production Status & Post-Launch Checklist](#20-production-status--post-launch-checklist)
21. [Viva Preparation, Attribution & License](#21-viva-preparation-attribution--license)

---

## 1. Key Features Overview

| Area | What Ashnora Does | How It Works |
|---|---|---|
| **Private Department Access** | Only authenticated, admin-approved members can view any topic, category, group, chat channel, or live room. | `login_required = true`, `must_approve_users = true`, `hide_email_address_taken = true`. |
| **College Email Restriction** | Blocks unknown external domains (e.g., stranger `@gmail.com`) from signing up or requesting login links, 6-digit codes, or password resets. | `UsersControllerExtension` & `SessionControllerExtension` prepended onto Discourse controllers. |
| **Staff-Only Alumni Invites** | Only Admins & Moderators can generate invite links (`invite_allowed_groups = "1|2"`), preventing TL2 students from bypassing the `@rjcollege.edu.in` domain gate. | `VerificationService.valid_invite_key?` + `allowed_for_login_link?` allow valid invites and approved active alumni. |
| **Single Editable Primary Email** | Users maintain one clean primary email (graduates can update from `@rjcollege.edu.in` to personal email after approval). | `enable_secondary_emails = false`, `email_editable = true`. |
| **CSV Roster Verification** | Admins upload student CSVs (`roll_number,course,email` or `roll_number,course`). Matching never auto-approves accounts. | `CsvImporter` transactional import + `VerificationService.record_signup!` with PostgreSQL `FOR UPDATE` row lock. |
| **One Account Per Student Record** | Prevents duplicate claims on the same roll number or email; deleting/rejecting a pending user automatically releases it. | Partial unique index on `rj_college_roster_entries.user_id WHERE user_id IS NOT NULL` + `user_destroyed` hook. |
| **Anti-Enumeration & Rate Limiting** | Never leaks whether an email or roll number exists; blocks repeated unmatched attempts per IP. | Generic error/success payloads + Redis `RateLimiter` (`5` attempts / `15` min default). |
| **Admin-Only Verification Privacy** | Roll numbers, expected emails, courses, and match badges are invisible to students and moderators. | `AdminConstraint` + `before_action :ensure_admin` + `ReviewableUserSerializer` `include_condition: -> { scope.is_admin? }`. |
| **Real-Time Chat & Group DMs** | `#General`, `#Staff` (staff-only), threaded replies, uploads, reactions, and private DMs / group chats (up to `20` people) from TL0+. | Built-in `chat` plugin (`chat_allowed_groups = "1|2|10"`, `direct_message_enabled_groups = "1|2|10|11"`). |
| **Live Rooms (`Watercooler`)** | Built-in peer-to-peer WebRTC voice, video (up to `8` publishers), screen share, background blur & room chat at \$0 extra cost. | Built-in `live` plugin (`live_livekit_room_policy = "disabled"`, public Google/Twilio STUN servers). |
| **Alumni & Teacher Discovery** | Logged-in approved students can browse `/g/Alumni` & `/g/Teachers` to find mentors and start DMs (outsiders blocked, emails hidden, mass-pings disabled). | `visibility_level = 1` & `members_visibility_level = 1` (`logged_on_users`), `mentionable = 0`, `messageable = 0`. |
| **Academic Q&A Tools** | Best answers (**Solved**), polls, checklists, collapsible `[details]` blocks, presence indicators, and reactions. | **10** focused plugins enabled out of **51** bundled on disk; unused extras (`discourse-rewind`, `discobot`, etc.) off. |
| **Brand-Locked Light UI & Mobile Polish** | Locked to **RJ College Official** light palette (`#0E253D` Scholar Navy, `#C81E45` Crimson Rose, `#F8FAFC` slate canvas), `dark_color_scheme_id = nil`, `color-scheme: light`, light autofill, natural-flow login links, clean `/signup` card with bottom `Already have an account? Sign in` footer (no redundant Back button), compact `500px` setup cards, and full breakpoints for extra-small phones (`≤ 380px`), phones (`≤ 640px`, `16px` input font), tablets (`641px–1024px`), and desktop with `100dvh` sticky footer. | `rj-college-theme.scss`, `rj-college.scss`, `finish_installation` overrides, and `rjc-signup-nav.gjs`. |
| **Zero Visible Discourse Branding** | No `Discourse`, `discobot`, `Admin Guide`, `discourse-rewind`, or `discourse.org` links in UI, overrides, topics, badges, or categories. | Cleaned DB + `college_setup.yml` + CSS safeguards *(GPL-2.0 source attribution preserved in `LICENSE`, `README.md`, and `VIVA_GUIDE.md`)*. |
| **Automated Email (`@ashnora.me`)** | Real activation links, 6-digit codes, password resets, and notifications from `noreply@ashnora.me`; incoming mail forwarded via Cloudflare Email Routing. | Brevo SMTP (`smtp-relay.brevo.com:587`, domain authenticated, IP-allowlisted) + Cloudflare Email Routing. |

---

## 2. System Architecture Diagrams (Production & Local)

### Production Architecture (`https://ashnora.me`)

```mermaid
flowchart LR
    subgraph Users["Students, Faculty & Alumni (Desktop & Mobile)"]
        BR["Browser (HTTPS / WebRTC P2P)"]
    end

    subgraph CF["Cloudflare (Proxied Edge, DDoS/WAF & Email Routing)"]
        DNS["Proxied A Record (ashnora.me -> <VM_PUBLIC_IP> hidden, Full strict SSL)"]
        ER["Email Routing (admin@ / contact@ashnora.me)"]
    end

    subgraph Azure["Azure VM: ashnora-vm (East Asia · Ubuntu 24.04 · 2 vCPU · 4 GB RAM · 4 GB Swap · 61 GB SSD)"]
        FW["UFW Firewall (22/80/443) + fail2ban"]
        subgraph Docker["Official Discourse Docker (app container)"]
            NGX["Nginx + cloudflare.template.yml (Real-IP) + Let's Encrypt TLS (HSTS + Nonce CSP)"]
            UNI["Unicorn Web Server (2 workers · Rails 8.1.4.1 / Ruby 4.0.0)"]
            SK["Sidekiq Worker (1 worker · Mail & Background Jobs)"]
            PLG["Custom Plugin: plugins/rj-college"]
            PG[("PostgreSQL (512 MB shared buffers)")]
            RD[("Redis (Cache, Sessions, RateLimiter, Queue)")]
            FS[("Persistent Volume /shared (Uploads, Backups, SSL)")]
        end
    end

    subgraph Ext["External Services ($0 Free Tiers)"]
        BRV["Brevo SMTP Relay (smtp-relay.brevo.com:587 · 300/day)"]
        STUN["Public STUN (Google / Twilio · P2P Live Rooms)"]
        GHA["GitHub Actions (CI Quality Gate + Automated CD)"]
    end

    BR -->|"DNS Lookup"| DNS
    BR <-->|"HTTPS :443 (HTTP/2)"| FW
    FW <--> NGX
    NGX <--> UNI
    UNI <--> PLG
    UNI <--> PG
    UNI <--> RD
    UNI <--> FS
    UNI -->|"Enqueue Mail / Jobs"| RD
    RD --> SK
    SK -->|"STARTTLS (IP Allowlisted)"| BRV
    BRV -->|"noreply@ashnora.me"| BR
    ER -->|"Forwarded Inbox"| Users
    BR <-->|"ICE / NAT Discovery"| STUN
    GHA -->|"SSH Deploy + Pre-Backup + Rebuild + Verify"| Azure
```

### Local Development Architecture (Windows + WSL2 + Docker)

```mermaid
flowchart LR
    DEV["Developer Browser (http://localhost:3000)"] <--> PF["Pitchfork (3 workers) + Rolldown/Ember Dev Server"]
    PF <--> PLG["plugins/rj-college (symlinked)"]
    PF <--> PG[("PostgreSQL")]
    PF <--> RD[("Redis")]
    RD --> SK["Sidekiq"] --> SMTP["Dev SMTP from git-ignored .env"]
```

---

## 3. Database Schema & ER Diagram

All custom data resides in **two dedicated plugin tables** linked cleanly to Discourse's core `users` table without altering any core Discourse table schema.

```mermaid
erDiagram
    users ||--o| rj_college_roster_entries : "claims (0..1)"
    users ||--o| rj_college_verifications : "has verification (0..1)"
    users ||--o{ user_emails : "primary email (1)"
    users ||--o{ email_tokens : "hashed single-use tokens"
    users ||--o{ reviewables : "pending admin review"
    users ||--o{ invites : "staff-created invite"
    rj_college_roster_entries ||--o{ rj_college_verifications : "matched via (ON DELETE SET NULL)"

    users {
        int id PK
        string username UK
        bool admin
        bool moderator
        bool active
        bool approved
        int trust_level
        datetime created_at
    }

    user_emails {
        int id PK
        int user_id FK
        string email UK
        bool primary
    }

    email_tokens {
        int id PK
        int user_id FK
        string email
        string token_hash UK "hashed, never plaintext"
        int scope "signup / password_reset / email_change"
        bool confirmed
        bool expired
    }

    rj_college_roster_entries {
        bigint id PK
        string roll_number UK "NOT NULL (uppercase normalized)"
        string course "NOT NULL (e.g. M.Sc. IT)"
        string email "NULLABLE (lowercase @rjcollege.edu.in)"
        int user_id FK "NULLABLE, PARTIAL UNIQUE WHERE user_id IS NOT NULL"
        datetime claimed_at "NULLABLE"
        datetime created_at
        datetime updated_at
    }

    rj_college_verifications {
        bigint id PK
        int user_id FK "NOT NULL, UNIQUE"
        string entered_roll_number "NOT NULL (empty string in email-only mode)"
        string entered_email "NOT NULL (lowercase normalized)"
        string status "NOT NULL, INDEXED"
        string matched_course "NULLABLE"
        string expected_email "NULLABLE"
        bigint roster_entry_id FK "NULLABLE, ON DELETE SET NULL"
        datetime created_at
        datetime updated_at
    }

    reviewables {
        bigint id PK
        string type "ReviewableUser / FlaggedPost"
        int status "pending / approved / rejected"
        int target_id FK
        int created_by_id FK
    }

    invites {
        bigint id PK
        string invite_key UK
        string email "NULLABLE"
        int invited_by_id FK
        datetime expires_at
    }
```

### Indexes & Integrity Guarantees

| Table | Index | Type | Purpose |
|---|---|---|---|
| `rj_college_roster_entries` | `roll_number` | `UNIQUE` | Prevents importing duplicate student roll numbers. |
| `rj_college_roster_entries` | `user_id WHERE user_id IS NOT NULL` | `PARTIAL UNIQUE` | Guarantees one account claims at most one CSV student record while allowing unlimited unclaimed rows (`NULL`). |
| `rj_college_verifications` | `user_id` | `UNIQUE` | Stores exactly one verification audit record per user account. |
| `rj_college_verifications` | `status` | `B-TREE` | Fast filtering/reporting by match outcome. |
| `rj_college_verifications` | `roster_entry_id` | `FK (ON DELETE SET NULL)` | Keeps verification history safe if an unclaimed roster row is removed. |

---

## 4. Student Onboarding & Verification Sequence Diagram

```mermaid
sequenceDiagram
    actor S as Student (@rjcollege.edu.in)
    participant UI as Ashnora Frontend (Ember)
    participant UC as UsersControllerExtension
    participant VS as VerificationService
    participant PG as PostgreSQL (FOR UPDATE)
    participant RD as Redis (RateLimiter + Sidekiq)
    actor A as IT Dept Admin

    S->>UI: Open /signup, enter email & optional roll number
    UI->>UC: POST /u (create account)
    UC->>VS: valid_college_email?(email) or valid_invite_key?
    alt Non-college email without valid staff invite
        UC-->>UI: Generic error (no enumeration leak)
    else Allowed email / valid invite
        UC->>VS: rate_limited?(request.remote_ip)
        alt Exceeded 5 attempts / 15 min
            UC-->>UI: HTTP 429 Too Many Requests
        else Within limit
            UC->>PG: Create inactive, unapproved User
            UC->>VS: record_signup!(user, roll_number, ip)
            VS->>PG: BEGIN TRANSACTION + SELECT ... FOR UPDATE on roster_entry
            PG-->>VS: Matched / Already Claimed / Mismatch / Not Found
            VS->>PG: Claim row atomically (if valid) + INSERT verification + COMMIT
            VS->>RD: Increment failed IP counter (if unmatched/mismatch)
            UC->>RD: Enqueue Activation Email (Sidekiq -> Brevo SMTP)
            UC-->>UI: Generic "Check your email" confirmation
        end
    end

    S->>UI: Click email activation link (/u/activate-account/:token)
    UI-->>S: "Email verified. An IT Dept admin will review your account."
    Note over S,UI: Login stays BLOCKED while approved = false

    A->>UI: Open /review
    UI->>PG: Fetch ReviewableUser + Admin-Only verification summary
    Note over UI,A: Shows email, domain badge, roll no, course, match status
    A->>UI: Click Approve User (or Reject / Delete)
    alt Approved
        UI->>PG: Set user.approved = true + send Approval Email
        S->>UI: Sign in to Ashnora (password or 6-digit email code)
    else Rejected / Deleted
        UI->>VS: release_for_user!(user)
        VS->>PG: Reset roster_entry.user_id = NULL, claimed_at = NULL
    end
```

---

## 5. Alumni Invite & Domain Access Control Diagram

```mermaid
flowchart TD
    REQ["Incoming Request: Signup / Login Link / 6-Digit Code / Password Reset"]
    REQ --> KIND{"Which flow?"}

    KIND -->|"Public Signup (POST /u)"| INV{"Has valid, unexpired Admin/Mod Invite key matching email?"}
    INV -->|"Yes (Alumni / Guest Faculty)"| ALLOW_S["Allow Signup -> Still requires Admin Approval"]
    INV -->|"No"| DOM_S{"Email ends with @rjcollege.edu.in?"}
    DOM_S -->|"Yes"| ALLOW_S
    DOM_S -->|"No"| BLOCK_S["Block Signup (Generic message, no CSV leak)"]

    KIND -->|"Login Link / 6-Digit Code / Reset"| DOM_L{"@rjcollege.edu.in?"}
    DOM_L -->|"Yes"| ALLOW_L["Allow & Send Email via Brevo SMTP"]
    DOM_L -->|"No"| ADM{"Admin / Developer Email?"}
    ADM -->|"Yes"| ALLOW_L
    ADM -->|"No"| APP{"Existing user with active = true AND approved = true?"}
    APP -->|"Yes (Approved Alumni on personal email)"| ALLOW_L
    APP -->|"No (Stranger / Unapproved email)"| BLOCK_L["Silently Block — Send ZERO Emails"]
```

---

## 6. Security, Password Reset & Defense-in-Depth

```mermaid
flowchart TD
    E["External HTTPS Request"] --> L0["Layer 0: Host Firewall (UFW 22/80/443, fail2ban, SSH Key-Only)"]
    L0 --> L1["Layer 1: TLS & Browser Headers (Let's Encrypt, HSTS, Nonce CSP, SAMEORIGIN, nosniff, CORS off)"]
    L1 --> L2["Layer 2: Private Access Gate (login_required + must_approve_users)"]
    L2 --> L3["Layer 3: Domain & Invite Control (@rjcollege.edu.in / Admin / Staff Invite / Approved Alumni)"]
    L3 --> L4["Layer 4: Anti-Enumeration (hide_email_address_taken + Generic Responses)"]
    L4 --> L5["Layer 5: Rate Limiting (5 failed CSV / 15m · 6 logins/min · 30 logins/hr per IP)"]
    L5 --> L6["Layer 6: Database Integrity (FOR UPDATE Row Lock + Partial Unique Index + Hashed email_tokens)"]
    L6 --> L7["Layer 7: RBAC & Privacy (AdminConstraint + ensure_admin + Admin-Only Serializer)"]
    L7 --> L8["Layer 8: CI/CD Supply Chain Security (Gitleaks, CodeQL, ShellCheck, Branch Protection)"]
```

### Verified Password-Reset Safety (Production `https://ashnora.me`)
- **Only the real account owner can reset their password:** reset links are delivered exclusively to the verified email registered on that user's account — never returned in HTML/JSON and never sent to an attacker-supplied address.
- **Hashed single-use scoped tokens:** `email_tokens` stores only `token_hash` (never plaintext tokens), scoped per action, invalidated immediately after use (`email_token_valid_hours = 48`, tunable lower in Admin → Security).
- **No Host-header poisoning:** `Discourse.base_url` is locked to `https://ashnora.me` with `force_https = true`.
- **No account enumeration:** `hide_email_address_taken = true` and `SessionControllerExtension#forgot_password` returns the exact same generic `success_json` regardless of whether an account exists.
- **Password & login policy:** `min_password_length = 10`, **`min_admin_password_length = 15`**, `max_logins_per_ip_per_minute = 6`, `max_logins_per_ip_per_hour = 30`, `cors_origins = ""`, `allowed_user_api_auth_redirects = ""`.
- **HTTP security headers verified live:** `Strict-Transport-Security: max-age=31536000`, nonce-based `Content-Security-Policy`, `X-Frame-Options: SAMEORIGIN`, `X-Content-Type-Options: nosniff`, `Referrer-Policy: strict-origin-when-cross-origin`, `Cross-Origin-Opener-Policy: same-origin-allow-popups`.

### Static Security Scan Status (`plugins/rj-college/`)
- **Zero** `eval()`, `system()`, `exec()`, `find_by_sql()`, `permit!`, `html_safe`, or CSRF-skipping `skip_before_action` calls across `app/`, `lib/`, and `plugin.rb`.
- Only one static `raw(t 'finish_installation.register.no_emails')` call exists on the one-time setup view (zero user input).
- **Zero Discourse core files modified** — upstream security rebuilds apply cleanly.

---

## 7. API Endpoints & Routes

All custom endpoints are mounted at **`/admin/plugins/rj-college`** and protected by **both** `AdminConstraint.new` (router level) and `before_action :ensure_admin` (controller level). Anonymous users and regular students receive `404` / `403`.

| Method | Path | Auth | Purpose | Response |
|---|---|---|---|---|
| `GET` | `/admin/plugins/rj-college/roster` *(UI)* | Admin only | Renders the Ashnora Student Roster CSV management tab. | Ember HTML |
| `GET` | `/admin/plugins/rj-college/roster.json` | Admin only | Lists all imported CSV roster rows with claim status & linked user details. | `{ roster: [...] }` |
| `POST` | `/admin/plugins/rj-college/import.json` | Admin only | Multipart upload of `file` (`roll_number,course[,email]`); validates & imports in a transaction. | `{ imported, updated, skipped, errors, roster }` |
| `DELETE` | `/admin/plugins/rj-college/roster/:id.json` | Admin only | Deletes an **unclaimed** roster row (`422` if already claimed by a user). | `{ success: "OK" }` |
| `GET` | `/admin/plugins/rj-college/verifications.json` | Admin only | Lists all student verification audit records ordered newest-first. | `{ verifications: [...] }` |

### Extended Core Endpoints (via Ruby `prepend`, zero core edits)

| Method | Path | Extension | Added Protection |
|---|---|---|---|
| `POST` | `/u` | `UsersControllerExtension` | Enforces `@rjcollege.edu.in` (unless valid staff invite key), optional roll number, rate limiter, transactional CSV match without auto-approval. |
| `POST` | `/u/email-login` | `UsersControllerExtension` | Blocks unknown/unapproved non-college emails silently (returns identical generic success). |
| `POST` | `/session/login-code` | `SessionControllerExtension` | Enforces domain/admin/invite/approved-alumni policy for 6-digit login codes. |
| `POST` | `/session/forgot_password` | `SessionControllerExtension` | Silently suppresses password-reset emails for unknown/unapproved non-college accounts. |

---

## 8. Verification Statuses & How Matching Works

| Status | When Recorded | Roster Entry Claimed? | Counts as Failed Attempt (Rate Limit)? | Admin Action |
|---|---|---|---|---|
| `matched` | Roll number **and** email both match CSV row | Yes (atomic) | No | Review & Approve |
| `matched_email` | Email-only signup mode matches CSV `email` | Yes (atomic) | No | Review & Approve |
| `matched_roll_only` | Roll number matches CSV row with blank `email` | Yes (atomic) | No | Verify identity & Approve |
| `email_mismatch` | Roll number exists, but signup email differs from CSV `email` | No | Yes | Reject / Investigate |
| `already_claimed` | CSV row was already claimed by another account | No | Yes | Reject duplicate |
| `not_found` | No matching CSV row found | No | Yes | Verify manually before approving |
| `not_provided` | Fallback (e.g., admin-invited alumni without CSV entry) | No | No | Approve if invited |

> **Important:** Even `matched` accounts are **never** auto-approved. An IT Department administrator always makes the final decision in `/review`.

---

## 9. Forum Structure: Categories, Chat Channels, Live Rooms & Groups

Academic order is locked (`fixed_category_positions = true`) and all real college categories are pinned in the default sidebar (`default_navigation_menu_categories = "4|7|11|12|13|14|15|3"`):

| Order | Category (`id`) | Subcategories | Purpose |
|---|---|---|---|
| 1 | **M.Sc. IT** (`4`) | `M.Sc. IT Part I` (`5`), `M.Sc. IT Part II` (`6`) | Postgraduate notices, syllabus, research & projects |
| 2 | **B.Sc. IT** (`7`) | `FY B.Sc. IT` (`8`), `SY B.Sc. IT` (`9`), `TY B.Sc. IT` (`10`) | Year-wise undergraduate notices, practicals & notes |
| 3 | **Practical Doubts** (`11`) | — | Lab code debugging & Q&A (mark answers **Solved**) |
| 4 | **Projects** (`12`) | — | Build logs, documentation, Git repos & viva prep |
| 5 | **Internships** (`13`) | — | Stipend leads, experiences & resume reviews |
| 6 | **Jobs** (`14`) | — | Fresher openings, campus drives & alumni referrals |
| 7 | **Alumni** (`15`) | — | Graduate mentorship, networking & career talks |
| 8 | **General** (`3`) | — | Department-wide announcements & discussions |

- **Pre-seeded `Site Feedback` (`id=1`):** hidden non-destructively everywhere via CSS.
- **Role Groups (`Students`, `Teachers`, `Alumni`):** set to `visibility_level = 1` & `members_visibility_level = 1` (`logged_on_users`) so approved students can browse `/g/Alumni` & `/g/Teachers` to find mentors and start chats, while outsiders stay blocked by `login_required = true` and mass-pings stay disabled (`mentionable = 0`, `messageable = 0`).
- **Chat Channels:**
  - **`#General`** (`open`, category `3`) — real-time chat for all approved members.
  - **`#Staff`** (`open`, category `2`, `read_restricted`) — private to Admins & Moderators.
  - **DMs & Group Chats:** enabled for all approved members (`direct_message_enabled_groups = "1|2|10|11"`, up to `20` participants per group chat). New channels can be added anytime at `/chat/browse/open` → **+ New channel**.
- **Live Rooms (`Watercooler`):** built-in Discourse `live` plugin providing free peer-to-peer WebRTC voice, video (up to `8` publishers), screen share, background blur, and room chat. Uses direct P2P mesh (`live_livekit_room_policy = "disabled"`), so zero media-server load hits the Azure VM (participants in the same room see a standard P2P IP-address privacy notice before joining).

### Live Rooms & Chat Permission Matrix

| Feature | New Student (`TL0`/`TL1`) | Trusted Student (`TL2`) | Admin / Moderator (`Staff`) |
|---|---|---|---|
| **Join Live Rooms (e.g., `Watercooler`)** | **Yes** | **Yes** | **Yes** |
| **Voice, video call** *(up to `8` cameras)* **& screen share** | **Yes** | **Yes** | **Yes** |
| **Local recording inside Live Room** | **Yes** | **Yes** | **Yes** |
| **Create new Live Rooms** *(max `5` per user)* | **No** | **Yes** | **Yes** |
| **Direct 1-on-1 Live Calls** *(ringing a user directly)* | **No** | **No** | **Yes** |
| **Use `#General` chat channel** | **Yes** | **Yes** | **Yes** |
| **Start private text DMs / group chats** *(up to `20` users)* | **Yes** | **Yes** | **Yes** |
| **Create public Chat Channels** *(e.g., `#M.Sc. IT`)* | **No** | **No** | **Yes** |
| **See `#Staff` channel** | **No** | **No** | **Yes** |

*(Limits: up to `50` participants per Live Room and `8` simultaneous video cameras; P2P mesh works smoothest with ~2–6 people on video at once.)*

### Trust Levels (`TL0`–`TL4`) & How Students Get Promoted

| Trust Level | How Achieved | Exact Live Requirements on `https://ashnora.me` | Key Unlocks |
|---|---|---|---|
| **`TL0` — New User** | Automatic on Admin approval | Approved by Admin in `/review` | Read/post/reply, `#General`, text DMs/group chats, browse `/g/Alumni` & `/g/Teachers`, join `Watercooler` (voice/video/screen share) |
| **`TL1` — Basic User** | Automatic | Enter **`5`** topics · Read **`30`** posts · Spend **`10`** min reading | Forum-style long **Personal Messages** (`personal_message_enabled_groups = "1|2|11"`) |
| **`TL2` — Member** | Automatic | Visit **`15`** days · Enter **`20`** topics · Read **`100`** posts · Spend **`60`** min reading · Give **`1`** like · Receive **`1`** like · Reply to **`3`** topics | **Create up to `5` Live Rooms** of their own (`live_create_room_allowed_groups = "1|2|12"`) |
| **`TL3` — Regular** | Automatic *(rolling 100 days)* | Visit **`50`** days · Reply to **`10`** topics · View **`25%`** of topics *(cap `250`)* · Read **`25%`** of posts *(cap `2,000`)* · Give **`30`** likes · Receive **`20`** likes · Max **`5`** flagged posts · All-time `200` topics / `500` posts | High-trust community privileges (reverts to `TL2` if inactive) |
| **`TL4` — Leader** | **Manual Admin only** | Assigned by Admin | Global edit/pin/close/archive tools |

> **Manual Admin Shortcut (Skip Waiting 15 Days):** To immediately promote a class representative (CR), project lead, or teacher to **`TL2` / `TL3` / `TL4`**, open **`https://ashnora.me/admin/users`** → click their name → **Trust Level → Change** *(optionally **Lock** it so it never drops).*

---

## 10. Active Plugins & UI Streamlining Summary

### Enabled Plugins on Production (`10` of `51` bundled)
`rj-college` *(custom)*, `chat`, `live`, `discourse-solved`, `discourse-reactions`, `discourse-details`, `poll`, `checklist`, `discourse-presence`, `docker_manager`.

### Disabled / Removed Unneeded Extras
- **`discourse-rewind`** (`false`), `discourse-narrative-bot` (`false`), `boards`, `discourse-workflows`, `discourse-templates`, `discourse-lazy-videos`, `discourse-local-dates`, `discourse-topic-voting`, `footnote`, `spoiler-alert`, plus all ad/AI/SSO/monetization plugins disabled.
- **`discobot` (`id=-2`):** deactivated (`active = false`, `admin = false`, `name = "Ashnora Assistant"`, removed from all `7` groups).
- **Tutorial badges (`Certified`, `Licensed`):** disabled.
- **Orphaned `"Admin Guide: Getting Started"` topic & post (`id=7`):** permanently deleted.
- **`allowed_user_api_auth_redirects`:** cleared (`""`).
- **Verified production zero counts:** `0` posts, `0` topics, `0` categories, `0` enabled badges, and `0` translation overrides mentioning `"Discourse"`.

### Streamlined Admin & User Surfaces
- **Admin sidebar:** `~48` → **`19` essential items** (entire `Appearance` section, `MCP`, `Embedding`, `Experimental`, `API keys`, `Webhooks`, `Developer`, and unused plugin links hidden).
- **Trimmed Admin settings pages:** `/admin/users/settings` (`51` → **`15`**), `/admin/groups` (`14` → **`6` cards**), `/admin/site_settings` (`63` → **`22` categories** + 500+ dead plugin rows hidden), `/review` (`View All` queue only), **Email** (`61` → `~11`), **Security** (`34` → `10`), **Spam** (`30` → `10`), **Login** (`28` → `~12`), **Flags** (`16` → `~9`).
- **Auth & Setup UI:**
  - Compact symmetrical `500px` setup cards (`finish_installation`, `confirm_email`, `resend_email`, `register`) with crimson top accent & wrapped college footer.
  - Brand-locked light inputs (`dark_color_scheme_id = nil`, `color-scheme: light`, light `-webkit-autofill`).
  - Natural flex layout inside `#credentials` (no `position: absolute` overlaps), properly lifted floating labels, `2.9rem` right padding for the password eye-toggle icon, and `-webkit-text-security: disc` on `input[type="password"]`.
  - Symmetrical `/login` & `/signup` cards: clean bottom **`Already have an account? Sign in`** footer on `/signup` (matching `/login`'s **`Don't have an account? Sign Up`**; redundant top Back button removed).
  - Full cross-screen responsiveness: `100dvh` centered auth shell + sticky bottom footer, extra-small phones (`≤ 380px`), phones (`≤ 640px`, `16px` input font, single-column category cards), tablets (`641px–1024px`), global `overflow-x: clip`, and scrollable CSV table.
  - Hardened permissions: `live_allowed_groups = "5"` (zero `anonymous_users` group `4` references anywhere), `allow_featured_topic_on_user_profiles = false`, `.svg` uploads blocked (`jpg|jpeg|png|gif|heic|heif|webp|avif|jxl`), `allow_index_in_robots_txt = true` (indexes public landing/login page only while `login_required = true` blocks all private data).

---

## 11. Capacity, Performance & 1,000-User Rollout Guide

### Verified Live VM (`ashnora-vm` · Azure `Standard_B2als_v2`, East Asia)
- **Specs:** `2` vCPU · `3.8 GiB` RAM + `4.0 GiB` swap · `61 GiB` SSD (`~14 GiB` used, `~48 GiB` free) · `UNICORN_WORKERS=2` · `UNICORN_SIDEKIQS=1` · `db_shared_buffers=512MB`.

| Metric | Realistic Capacity | Notes |
|---|---|---|
| **Total registered users** | **1,000–3,000+** | Comfortable headroom on disk, DB & RAM |
| **Daily active users** | **~50–200 / day** | Fast & responsive |
| **Simultaneous active users** | **~20–50 at once** | Brief queueing only on sudden 150–300+ same-second spikes (`4 GB` swap prevents OOM crashes) |
| **Live Rooms (`Watercooler`)** | **~2–6 per call** smoothly | P2P mesh — for 50-student lectures, paste a Google Meet / Teams link instead |
| **Outbound email (Brevo Free)** | **300 emails / day** | **Main onboarding bottleneck** — roll out in batches below |

### Recommended Batch Rollout for 1,000 Students + Alumni
1. Upload the full department CSV first at **`/admin/plugins/rj-college/roster`**.
2. Invite/onboard **~100–120 students per day** (each signup uses ~2 emails: verification + approval notice), leaving headroom for password resets & notifications:
   - Day 1: M.Sc. IT Part I & II
   - Day 2: TY B.Sc. IT
   - Day 3: SY B.Sc. IT
   - Day 4: FY B.Sc. IT
   - Day 5+: Alumni (via staff invite links)
3. Keep `default_email_digest_frequency = 10080` (weekly — Discourse spreads digests across 7 days, ~140/day for 1,000 users, staying inside Brevo's 300/day free limit).

### Scaling Beyond 1,000 Users
| Tier | Hardware | Registered Users | Concurrent Active |
|---|---|---|---|
| **Current VM (`ashnora-vm`)** | 2 vCPU · 4 GB RAM · 61 GB SSD | **1,000–3,000+** | **~20–50** |
| **Upgraded Single VPS** | 4 vCPU · 8 GB RAM · 80 GB SSD | **2,000–10,000** | **~200–400** |
| **Multi-Node** | Managed Postgres + Redis + Web nodes + S3 | **50,000+** | **1,000+** |

---

## 12. Configuration Reference

### Custom Plugin Settings (`plugins/rj-college/config/settings.yml`)

| Setting | Default | Client-Exposed? | Description |
|---|---|---|---|
| `rj_college_enabled` | `true` | Yes | Master switch for the plugin. |
| `rj_college_require_roll_number` | `false` | Yes | `false` = email-only signup; `true` = require roll number input during signup. |
| `rj_college_email_domain` | `"rjcollege.edu.in"` | Yes | Allowed college domain for public signups & login links. |
| `rj_college_max_failed_attempts` | `5` (`1–50`) | No | Max unmatched signup attempts allowed per IP per window. |
| `rj_college_attempt_window_minutes` | `15` (`1–1440`) | No | Sliding window duration for the IP rate limiter. |

### Key Declarative Forum Settings (`config/college_setup.yml`)
- **Identity & Contact:** `title: "Ashnora"`, `short_site_description: "IT Department"`, `contact_url: "https://www.rjcollege.edu.in/"`, `contact_email: "contact@ashnora.me"`, `site_contact_username: "4shnora"`, `email_site_title: "Ashnora — IT Department"`, `email_accent_bg_color: "#0E253D"`, `email_accent_fg_color: "#FFFFFF"`, `email_link_color: "#C81E45"`, `enable_powered_by_discourse: false`
- **Access & Privacy:** `login_required: true`, `must_approve_users: true`, `hide_email_address_taken: true`, `invite_allowed_groups: "1|2"`, `anonymous_posting_allowed_groups: "1"`, `allow_anonymous_mode: false`, `user_api_key_allowed_groups: "1|2"`, `email_in_allowed_groups: "1|2"`, `enable_passkeys: false`, `enable_secondary_emails: false`, `email_editable: true`, `gravatar_enabled: false`, `allow_profile_backgrounds: false`, `allow_featured_topic_on_user_profiles: false`, `allow_index_in_robots_txt: true`, `live_allowed_groups: "5"`, `authorized_extensions: "jpg|jpeg|png|gif|heic|heif|webp|avif|jxl"`, `share_links: ""`, `tagging_enabled: false`, `allowed_user_api_auth_redirects: ""`
- **Chat & Sidebar:** `chat_allowed_groups: "1|2|10"`, `direct_message_enabled_groups: "1|2|10|11"`, `default_navigation_menu_categories: "4|7|11|12|13|14|15|3"`
- **Disabled Unused Features:** `discourse_narrative_bot_enabled: false`, `discourse_rewind_enabled: false`, `mcp_server_enabled: false`, `enable_ai_content_labelling_in_composer: false`, `enable_form_templates: false`

---

## 13. User Manual (Students, Faculty & Alumni)

Welcome to **Ashnora** (`https://ashnora.me`), the private online community for the **Department of Information Technology, Ramniranjan Jhunjhunwala College**. Follow these steps to get started and use every feature safely.

### 13.1 Creating Your Account
1. **Current Students & Faculty (`@rjcollege.edu.in`):**
   - Open **`https://ashnora.me/signup`**.
   - Enter your official **`@rjcollege.edu.in`** email, choose a **username**, **full name**, and a strong **password** (minimum `10` characters; Admins require `15+`).
   - Submit the form and open the activation email sent from **`noreply@ashnora.me`** *(check **Spam/Junk** if you don't see it within 1 minute)*.
   - Click the verification link, then **wait for Admin approval**. You will receive an approval email once verified — nobody can log in before approval.
2. **Alumni & External Guest Faculty (without `@rjcollege.edu.in`):**
   - Ask an **IT Department Admin or Moderator** for a personal **Invite link**.
   - Open the invite link, create your account with your personal email, verify your email, and wait for Admin approval.
   - *(Direct signups with unknown external domains like strangers' `@gmail.com` are blocked automatically.)*

### 13.2 Signing In & Recovering Your Account
- **Normal Sign-In:** Go to **`https://ashnora.me/login`** → enter your **email or username** and **password** → **Sign in to Ashnora**.
- **Passwordless Sign-In:** Click **`Email me a one-time login code`** → enter the 6-digit code sent to your registered email.
- **Forgot Password:** Click **`I forgot my password`** → enter your registered email → open the single-use reset link *(only the real owner of the registered email inbox receives the link)*.
- **Mobile Tip:** All auth forms support phone, tablet, and desktop screens smoothly without zooming or overlapping.

### 13.3 Navigating the Forum & Posting Doubts
- **Left Sidebar (`☰`):** Click **`☰`** to open or collapse the sidebar anytime. It pins all department categories (**M.Sc. IT**, **B.Sc. IT**, **Practical Doubts**, **Projects**, **Internships**, **Jobs**, **Alumni**, **General**), **Live Rooms** (`Watercooler`), and **Chat Channels** (`#General`).
- **Searching Before Posting:** Use the centered **Search** bar to check if a similar doubt or notice already exists.
- **Creating a Topic:** Click **`+ New Topic`** → pick the right category (e.g., **Practical Doubts**, **Projects**, **Internships**, **Jobs**) → write a clear title and include code blocks/screenshots when asking for debugging help.
- **Supported Uploads:** Images only (`jpg`, `jpeg`, `png`, `gif`, `heic`, `heif`, `webp`, `avif`, `jxl`, up to `10 MB`).
- **Marking Solutions:** In **Practical Doubts** and Q&A topics, click **`Solution`** on the reply that fixed your issue so classmates can find verified answers quickly.
- **Interactive Tools:** Use **polls**, **checklists**, **reactions**, and `[details="Title"]...[/details]` collapsible blocks inside your posts.

### 13.4 Real-Time Chat & Finding Mentors / Alumni
- **`#General` Channel:** Open **Channels → General** in the sidebar for live department conversation.
- **Full-Screen vs. Floating Drawer:** Clicking `#General` opens a floating drawer at the bottom-right so you can chat while browsing topics. Click **`⤢`** in the drawer header to switch to full-page chat (`/chat`), **`—`** to minimize, or drag the top-left corner to resize.
- **Direct Messages & Group Chats (`TL0+`):**
  1. Browse **`/g/Alumni`**, **`/g/Teachers`**, or **`/g/Students`** *(visible to approved logged-in members only — never public)*, **or** click the **chat icon** in the top header → **`+` New chat / DM**.
  2. Pick up to **`20` participants** to start a private text chat or project-group chat.
- *(Note: If you just updated the site and a panel looks cached, press **`Ctrl + Shift + R`** to hard-refresh.)*

### 13.5 Live Rooms (`Watercooler` — Voice, Video & Screen Share)
- **Joining a Room:** Click **Live Rooms → Watercooler** in the sidebar.
- **P2P Notice:** Live Rooms use direct peer-to-peer WebRTC (zero cost, up to `50` participants / `8` cameras; smoothest with `2–6` people on video). Read and accept the standard P2P IP-address notice before joining.
- **Features:** Mute/unmute mic, toggle camera, share screen, blur background, and use room chat.
- **Creating Your Own Room:** Automatically unlocks at **`TL2` (Member)** (up to `5` rooms per user) — see Section 9 for exact TL2 promotion requirements.

### 13.6 Managing Your Account & Switching Email After Graduation
- Click your **avatar (top-right) → Preferences**:
  - **Account → Email:** Graduates can update their single primary email from `@rjcollege.edu.in` to a personal email **after** approval. All future login codes, password resets, and notifications move to the new email automatically.
  - **Account → Avatar / Name:** Upload a profile photo and set your real full name so faculty and alumni recognize you.
  - **Notifications / Emails:** Choose instant, daily, or weekly email digests and mute busy topics.
  - **Security:** Change your password and optionally enable **Two-Factor Authentication (2FA)** with an authenticator app.

### 13.7 Community Safety & Reporting
- **Flagging:** If you spot spam, abusive content, leaked exam material, or personal data posted without consent, click **`...` → Flag** on the post. Do not argue in the thread — IT Department Staff review every flag privately.
- **Privacy:** Never share passwords, OTPs, API keys, or private college exam papers in any topic, chat, or DM.

---

## 14. Admin Operations Handbook (Complete Admin Manual)

### 14.1 Daily Admin Tasks

| Task | Exact URL / Steps |
|---|---|
| **Upload student CSV** | **`https://ashnora.me/admin/plugins/rj-college/roster`** → upload `.csv` (`roll_number,course,email` or `roll_number,course`). |
| **Approve / reject pending students** | **`https://ashnora.me/review`** → check the **Admin-Only Verification Card** → **Approve User** or **Reject/Delete** (frees the CSV row automatically). |
| **Invite Alumni / Faculty (no `@rjcollege.edu.in`)** | Left sidebar **`Invite`** *(Admins & Moderators only)* → create invite link → send to alumnus/teacher. Still requires admin approval in `/review`. |
| **Graduate switches to personal email** | After login, user opens **Preferences → Account → Email** and updates their single primary email. Login links, 6-digit codes & password resets continue working. |
| **Assign groups (`Students`, `Teachers`, `Alumni`)** | **`https://ashnora.me/admin/groups`** → click group → **`+ Add`** → enter `@username`. *(Groups appear under `/g/Alumni`, `/g/Teachers`, `/g/Students` for logged-in members only.)* |
| **Create new Chat Channels** | **`https://ashnora.me/chat/browse/open`** → **`+ New channel`** → pick matching category (`M.Sc. IT`, `B.Sc. IT`, `Projects`, `Jobs`, etc.). |
| **Manage Live Rooms (`Watercooler`, etc.)** | **`https://ashnora.me/admin/plugins/live/live-rooms`** (edit/rename/delete/end call) · **`/admin/plugins/live/live-rooms/new`** (create new room) · **`/admin/plugins/live/live-dashboard`** (stats) · **`/admin/plugins/live/live-recordings`** (recordings). |
| **Preview / test branded emails** | **Admin → Email → Test** *(sends a live branded email via Brevo)* · **`/admin/email/logs`** *(sent, bounced, skipped logs)*. |
| **Backups (weekly auto, keeps `5`)** | **`https://ashnora.me/admin/backups`** — download `.tar.gz` off-VM periodically for disaster recovery. |
| **Re-apply declarative config** | Run `scripts/configure_college.rb` as `-u discourse:discourse` *(idempotent; runs automatically on every CD deploy)*. |

### 14.2 How to Promote a Teacher, Staff Moderator, or Co-Admin

Nobody can self-register as Staff or Admin — every signup arrives as a normal pending user.

1. **Approve them:** Open **`https://ashnora.me/review`** → verify their email → click **Approve User**.
2. **Add to `Teachers` group** *(so students can find them at `/g/Teachers`)*:  
   Open **`https://ashnora.me/admin/groups/Teachers`** → **`+ Add`** → enter `@username` → **Add**.
3. **Grant role on the Admin User page** *(NOT the public `/u/...` profile page!)*:  
   Open **`https://ashnora.me/admin/users/<id>/<username>`** (or **Admin → Users** → click their username) and scroll to **Permissions** — you'll see 3 consecutive rows:
   - **`Admin`** → **`Grant Admin`** *(full control: settings, CSV roster, backups, deleting users. Discourse sends a confirmation email to `admin@ashnora.me` before activating a new Admin!)*
   - **`Moderator`** → **`Grant Moderation`** *(Staff role: `#Staff` chat, `Staff` category, Review Queue, creating Live Rooms & public chat channels, direct 1-on-1 calls, and sending Alumni invites — cannot change server/security settings.)*
   - **`Trust Level`** → dropdown **`0`–`4`** *(set to **`2: Member`** and optionally **Lock** to let a class CR or teacher create up to `5` Live Rooms without waiting 15 days).*
4. **Require 2FA:** Have every promoted Moderator/Admin enable an authenticator app under **Preferences → Security**.

### 14.3 Branded HTML Emails (Header Logo, Circular Emblem & Sender Name)

All outgoing transactional emails (activation, 6-digit login code, password reset, approval notice, replies, invites, digests) automatically use **`config/email_template.html`** stored inside Discourse's native `email_custom_template` + `email_custom_css` settings (zero core edits):
- **Header:** Ashnora logo (`rjc-logo-header.png`, `21 KB`, served `HTTP 200` through Cloudflare) + **`IT DEPARTMENT`** label + `4px` Crimson Rose (`#C81E45`) top stripe.
- **Colors:** Scholar Navy (`#0E253D`) accent + Crimson Rose (`#C81E45`) links and buttons.
- **Footer:** Crisp circular **RJ College Official Emblem** (`rjc-emblem.png`, `44×44` inside a white circular badge), full HVPS Ramniranjan Jhunjhunwala College name, NAAC grade, Ghatkopar address, and `contact@ashnora.me`.
- **Sender display names:**
  - Site notifications (login codes, password resets, approvals, digests): **`"Ashnora — IT Department" <noreply@ashnora.me>`**
  - Automated system/group-add PMs: **`"Ashnora Team" <noreply@ashnora.me>`** (`User.find(-1).name = "Ashnora Team"`, `username` kept as `"system"` for Discourse internals; persisted in `scripts/configure_college.rb`).
  - *(Gmail's sender avatar circle showing `A` next to `noreply@ashnora.me` is normal on free custom domains — Gmail requires a paid BIMI VMC certificate to display a logo there.)*
- **Client compatibility:** Pure inline CSS table layout + generic font fallback (`courier, monospace`) — renders cleanly in Gmail, Outlook, and Apple Mail.
- **Updating the email design:** Edit **`config/email_template.html`**, merge into `main`, and `CD` automatically runs `configure_college.rb` to apply it (`__ASHNORA_BASE_URL__` resolves dynamically to `Discourse.base_url`).

### 14.4 Cloudflare Proxy & DNS Rules (Critical — Do Not Break Email!)

| DNS Record | Proxy Status | Why |
|---|---|---|
| **`ashnora.me` (`A`)** | **`Proxied` (orange cloud)** | Hides origin VM IP & enables free DDoS/WAF protection |
| **`www.ashnora.me` (`CNAME`)** | **`Proxied` (orange cloud)** | Same edge protection |
| **`brevo1._domainkey`, `brevo2._domainkey`, `img`, `r` (`CNAME`)** | **`DNS only` (grey cloud)** | **NEVER proxy** — breaks Brevo DKIM & email authentication |
| **All `MX` & `TXT` records (SPF, DKIM, DMARC)** | **`DNS only`** | Cloudflare Email Routing & Brevo auth |

- **SSL/TLS mode:** Set to **`Full (strict)`** *(not `Flexible`, which causes redirect loops)*.
- **Origin real-IP:** `templates/cloudflare.template.yml` is active in `/var/discourse/containers/app.yml` so rate limits & `fail2ban` see real student IPs instead of Cloudflare edge IPs.

### 14.5 GitHub Maintenance & Branch Cleanup
- Enable **Settings → General → Pull Requests → `Automatically delete head branches`** so merged PR branches clean themselves up automatically.
- Keep Branch Protection ON for `main` (`CI Quality Gate`, no force pushes).
- External **SonarCloud Code Analysis** app is separate from your GitHub Actions CI/CD (all 12/12 GitHub Actions & CodeQL checks run independently).

### 14.6 Troubleshooting Quick Reference

| Symptom | Cause | Fix |
|---|---|---|
| **`DNS_PROBE_STARTED` / site can't be reached** | ISP/router DNS timeout | Enable **Use secure DNS → Cloudflare (`1.1.1.1`)** in Brave/Chrome settings or run `ipconfig /flushdns`. |
| **`503 Server experiencing high load` / brief downtime (2–5 min)** | GitHub Actions `CD` running `launcher rebuild app` | Normal single-VM rebuild downtime — wait 2–3 minutes for `Deploy & Verify` to turn green. |
| **Brevo SMTP `525 5.7.1 Unauthorized IP address`** | VM IP not authorized in Brevo | **Brevo → Security → Authorized IPs** → add your VM's outbound public IP → Save (no rebuild needed). |
| **Can't see message box inside bottom-right Chat drawer** | Stale browser cache or older CSS | Press **`Ctrl + Shift + R`** to hard-refresh (PRs `#15` & `#18` fixed the `.c-drawer-routes` flex height chain), or click **`⤢`** for full-page chat. |
| **Faint white line on left when sidebar is collapsed** | Pre-polish `.sidebar-wrapper` border | Scoped to `body.has-sidebar-page .sidebar-wrapper` — hard-refresh with **`Ctrl + Shift + R`**. |
| **Can't find `Grant Admin` / `Grant Moderation`** | Viewing public `/u/...` profile instead of Admin page | Open **`/admin/users/<id>/<username>`** → scroll to **Permissions**. |
| **`GH006: Protected branch update failed`** | Branch protection blocks direct/force pushes | Always merge via PR after **`CI Quality Gate`** turns green. |
| **`521` / `ERR_TOO_MANY_REDIRECTS` on Cloudflare** | SSL mode set to `Flexible` | Switch **Cloudflare → SSL/TLS → Overview** to **`Full (strict)`**. |
| **Azure credit running low / budget safety** | `Standard_B2als_v2` runs ~₹4,300/mo 24/7 | Set an Azure budget alert at **₹5,000**; stop VM overnight when unused or migrate using `/admin/backups` `.tar.gz`. |

---

## 15. Repository Structure

```text
RjForums/
├── .github/
│   ├── workflows/
│   │   ├── ci.yml                             # 7-job enterprise CI (Ruby, Erubi, ShellCheck, Gitleaks, SAST, CodeQL, Docs)
│   │   └── deploy.yml                         # Pre-deploy gate, backup, rebuild (< /dev/null), configure_college.rb, HTTPS/TLS check
│   └── dependabot.yml                         # Automated GitHub Actions / dependency update PRs
├── .gitleaks.toml                             # Secret scanning allowlist (excludes dummy spec fixtures only)
├── config/
│   ├── college_setup.yml                      # Brand, settings, categories, groups, translations
│   └── email_template.html                    # Branded Gmail/Outlook-safe HTML email wrapper (logo + RJ College footer)
├── scripts/
│   ├── setup.sh                               # Reproducible WSL2 + Docker setup
│   ├── configure_college.rb                   # Idempotent setup (brand, light lock, groups, guidelines, bot cleanup)
│   ├── start.sh                               # Local dev launcher (loads git-ignored .env)
│   └── test.sh                                # Runs 21 RSpec specs against dummy CSV data
├── plugins/
│   └── rj-college/
│       ├── plugin.rb                          # Entry point, hooks, serializer extensions
│       ├── config/
│       │   ├── settings.yml                   # 5 plugin settings
│       │   ├── routes.rb                      # AdminConstraint-protected engine routes
│       │   └── locales/{server,client}.en.yml # Generic anti-enumeration & UI labels
│       ├── db/migrate/
│       │   └── 20261229000001_create_rj_college_tables.rb
│       ├── lib/rj_college/
│       │   ├── engine.rb                      # Isolated Rails Engine
│       │   ├── users_controller_extension.rb  # Signup domain/invite/CSV + email_login gate
│       │   └── session_controller_extension.rb# Login code & password-reset gate
│       ├── app/
│       │   ├── models/rj_college/             # RosterEntry, Verification
│       │   ├── services/rj_college/           # CsvImporter, VerificationService
│       │   ├── controllers/rj_college/        # AdminController (ensure_admin)
│       │   └── views/                         # Symmetrical Ashnora finish_installation views & layout
│       ├── assets/
│       │   ├── javascripts/discourse/
│       │   │   ├── connectors/
│       │   │   │   ├── create-account-before-modal-body/rjc-signup-nav.gjs  # Bottom Sign in footer on /signup
│       │   │   │   ├── create-account-after-email/rj-college-roll-number.gjs
│       │   │   │   ├── reviewable-item-summary/rj-college-verification-card.gjs
│       │   │   │   └── below-footer/rjc-footer.gjs
│       │   │   └── initializers/              # Signup transformer & Admin plugin nav
│       │   └── stylesheets/                   # rj-college.scss + global rj-college-theme.scss (light-locked + mobile)
│       ├── admin/assets/javascripts/          # /admin/plugins/rj-college/roster UI
│       ├── public/images/                     # ashnora-mark.png, rjc-logo-header.png, rjc-emblem.png, favicon
│       └── spec/                              # Dummy CSV fixture + model & request specs (21 examples)
├── .env.example                               # Safe SMTP/admin env template (no real secrets)
├── .gitignore                                 # Excludes .env, *.pem keys, real student CSVs
├── DEPLOYMENT.md                              # Standalone production VPS setup guide
├── SECURITY.md                                # Security policy & responsible disclosure
├── LICENSE                                    # GPL-2.0-or-later license notice
├── README.md                                  # This documentation
└── VIVA_GUIDE.md                              # Plain-English file-by-file viva guide
```

---

## 16. Local Setup Guide (Windows + WSL2 + Docker)

1. Install **Docker Desktop** with **WSL2** and **Ubuntu 24.04** integration enabled.
2. In Ubuntu 24.04:
   ```bash
   cd /mnt/f/w4hid_discourse
   chmod +x scripts/*.sh
   ./scripts/setup.sh
   ```
3. Copy `.env.example` to `.env` and fill in `DISCOURSE_DEVELOPER_EMAILS` + SMTP credentials (`.env` is git-ignored).
4. Start the local dev stack:
   ```bash
   ./scripts/start.sh
   ```
5. Open `http://localhost:3000` (Admin: `/admin`, CSV Roster: `/admin/plugins/rj-college/roster`, Approvals: `/review`).

---

## 17. Email Architecture (Cloudflare Email Routing + Brevo SMTP)

| Direction | Provider | Addresses | Cost |
|---|---|---|---|
| **Receiving** | **Cloudflare Email Routing** | `admin@ashnora.me`, `contact@ashnora.me` → forwarded to admin inbox | **\$0 forever** |
| **Sending** | **Brevo SMTP** (`smtp-relay.brevo.com:587`, STARTTLS) | `noreply@ashnora.me` *(DKIM/SPF authenticated, VM IP allowlisted)* | **\$0 forever** (`300/day`) |

- **Production:** SMTP credentials live only inside `/var/discourse/containers/app.yml` (`chmod 600` on `ashnora-vm`) — never in Git.
- **Brevo IP Security:** Add the server public IP under **Brevo → Security → Authorized IPs** (otherwise SMTP returns `525 5.7.1 Unauthorized IP address`).
- **Local Dev:** Copy `.env.example` → `.env`, set `DISCOURSE_USE_SMTP_ENVIRONMENT_IN_DEVELOPMENT=true` + SMTP vars, and restart `./scripts/start.sh`.

---

## 18. Enterprise CI/CD Pipeline (`GitHub Actions`)

- **CI (`.github/workflows/ci.yml`) — runs on every PR and push to `main`:**
  1. **Syntax, Lint & Config Validation:** `ruby -c`, Rails `ActionView::Template::Handlers::ERB::Erubi` on all `.erb` templates, `bash -n` + `ShellCheck`, and YAML validation.
  2. **Secret Scan:** Gitleaks (`--no-git` + `.gitleaks.toml`) preventing leaked keys/CSVs/passwords.
  3. **SAST & Plugin Security Audit:** checks for dangerous Ruby/Rails sinks.
  4. **CodeQL Security Analysis (`ruby` & `javascript-typescript`):** generates SARIF reports as workflow artifacts.
  5. **Documentation & Mermaid Integrity:** checks Markdown links & diagrams.
  6. **`CI Quality Gate`:** required branch-protection check before merging into `main`.
- **CD (`.github/workflows/deploy.yml`) — runs automatically on push/merge to `main` touching `plugins/rj-college/**`, `config/college_setup.yml`, or `scripts/configure_college.rb`:**
  1. Pre-deploy validation (`ruby -c`, `Erubi`, YAML) + verifies repository secrets (`VPS_HOST`, `VPS_USER`, `VPS_SSH_KEY`).
  2. Creates a **pre-deploy backup** snapshot on `ashnora-vm`.
  3. Runs `sudo ./launcher rebuild app < /dev/null`.
  4. Clones `main` inside `app` and executes `scripts/configure_college.rb` as `-u discourse:discourse`.
  5. Polls HTTPS health (`HTTP 200/302`) and verifies TLS certificate has **> 7 days** remaining.
  6. Uses `concurrency: production-deploy` (`cancel-in-progress: false`) so concurrent merges queue cleanly without colliding.

---

## 19. Automated Testing (`21` RSpec Examples)

```bash
./scripts/test.sh
```

Uses dummy fixture data only (`plugins/rj-college/spec/fixtures/dummy_students.csv`) and passes **`21 examples, 0 failures`**:
- **CSV Import & RBAC:** `roll_number,course,email` and `roll_number,course` imports; anonymous & student users blocked from admin endpoints and roll numbers.
- **Signup Validation & Privacy:** `@rjcollege.edu.in` enforcement, email-only vs. roll-number-required toggle, zero enumeration on `/u` and `/u/check_email`.
- **Matching, Concurrency & Lifecycle:** no auto-approval on CSV match, one account per roll number, release on user deletion, IP rate limiting (`HTTP 429`), admin-only `ReviewableUserSerializer` fields, and full **signup → email activation → blocked → admin review → approval → first login** flow.
- **Domain, Alumni Invite & Reset Rules:** blocks unknown/unapproved external addresses from login links, 6-digit codes, and password resets; permits `@rjcollege.edu.in`, admins, valid staff Invite keys, and approved alumni on personal emails.

---

## 20. Production Status & Post-Launch Checklist

### Already Completed & Verified Live on `https://ashnora.me`
- [x] Deployed official Discourse production Docker on Azure VM **`ashnora-vm`** (`East Asia`, `Standard_B2als_v2`, 2 vCPU / 4 GB RAM / 4 GB swap / 61 GB SSD)
- [x] Valid **Let's Encrypt TLS** cert (`HSTS`, nonce `CSP`, `SAMEORIGIN`, `nosniff`, `Referrer-Policy`) + **UFW** (`22/80/443`) + **fail2ban**
- [x] Domain **`ashnora.me`** behind **Cloudflare Proxied (orange cloud)** + **`Full (strict)` SSL** + `templates/cloudflare.template.yml` (origin IP hidden behind Cloudflare DDoS/WAF edge, real student IPs preserved) + **Email Routing** (`admin@ashnora.me`, `contact@ashnora.me`)
- [x] **Brevo SMTP** authenticated & verified (`BREVO_SMTP_AUTH_OK`, `noreply@ashnora.me`) with **branded Ashnora HTML email template** (logo header, `#0E253D`/`#C81E45`, official RJ College footer, SonarCloud-clean)
- [x] Admin account **`4shnora`** (`admin@ashnora.me`) created, approved, TL4, password set (`15+` chars)
- [x] Group visibility opened to logged-in members (`Alumni`, `Teachers`, `Students`), invites locked to staff (`1|2`), college categories pinned in sidebar
- [x] Brand-locked light palette (`dark_color_scheme_id = nil`), fixed dark-mode inputs, login overlap & mobile responsiveness (`≤ 640px`)
- [x] Zero visible Discourse branding (`discourse-rewind` off, `discobot` deactivated, orphan guide deleted, API redirects cleared)
- [x] Enterprise GitHub Actions **CI/CD** active with Branch Protection on `main`
- [x] Clean auth cards (**PR #6**, **PR #9**) & full responsive polish (`≤ 380px`, `≤ 640px`, `641px–1024px`, desktop, `100dvh` sticky footer)
- [x] Hardened permissions (`live_allowed_groups = "5"`, zero `anonymous_users` refs, `.svg` blocked, `allow_featured_topic_on_user_profiles = false`, `anonymous_posting_allowed_groups = "1"`, `allow_anonymous_mode = false`, `user_api_key_allowed_groups = "1|2"`, `email_in_allowed_groups = "1|2"`) while keeping `allow_index_in_robots_txt = true` for landing-page discoverability
- [x] Full desktop width polish (`--d-max-width: 1280px`, ghost border removed when sidebar collapsed, `/login` `0.8px` scrollbar trimmed) & complete User + Admin Manuals in `README.md`
- [x] Circular RJ College emblem (`rjc-emblem.png`) in email footer & `system` display name set to **`Ashnora Team`**
- [x] Chat drawer flexbox fix verified live in Chrome (**PR #18**)
- [x] Full Git history audit & IP scrub verified (`0` secrets, `0` IP matches across all branches & commits)

### Owner Actions Recommended After Launch
- [ ] **Enable 2FA** on **`4shnora`**, then set **`enforce_second_factor = "staff"`** under **Admin → Security** *(optional: lower `email_token_valid_hours` from `48` to `2`–`6`)*
- [ ] **Upload real student CSV** at **`https://ashnora.me/admin/plugins/rj-college/roster`** and roll out in batches of **~100–120 students/day**
- [ ] **Rotate credentials** previously shared during setup (old Google App Password & Brevo SMTP key; update `/var/discourse/containers/app.yml` when rotating Brevo)
- [ ] **Move local SSH key** (`ashnora-vm-key.pem`) out of the project directory into `~/.ssh/` (`C:\Users\ciarl\.ssh\`) and change WSL password via `passwd`
- [ ] **Set Azure budget alert** at **₹5,000** (**Cost Management → Budgets**; Azure for Students credit lasts ~1.6 months running 24/7 or ~3–4 months stopped overnight) and periodically download backups from **`/admin/backups`**
- [ ] **Tune campus Wi-Fi NAT limit** (`max_new_accounts_per_registration_ip`) if a whole computer lab registers simultaneously

---

## 21. Viva Preparation, Attribution & License

- See **[VIVA_GUIDE.md](VIVA_GUIDE.md)** for a plain-English file-by-file walkthrough and top viva Q&A.
- See **[DEPLOYMENT.md](DEPLOYMENT.md)** for the full step-by-step VPS deployment guide.
- See **[SECURITY.md](SECURITY.md)** for the security policy and vulnerability reporting process.
- **Attribution & License:** Built on **[Discourse](https://github.com/discourse/discourse)** under the **GNU General Public License v2.0 or later (GPL-2.0-or-later)**. Original Discourse copyright and license notices are preserved in **[LICENSE](LICENSE)**.
