# Ashnora — IT Department Community Forum (`RjForums`)

**Ashnora** *(inspired by Ramniranjan Jhunjhunwala College's motto **"विद्या अमृतं अश्नुते" — Vidya Amritam Ashnute**: attaining timeless knowledge through learning)* is a private, production-ready-styled **Information Technology Department** community forum built on **[Discourse](https://github.com/discourse/discourse)** (`2027.1.0-latest`, Rails `8.1.4.1`, Ruby `4.0.0`, GPL-2.0-or-later) for:

> **Hindi Vidya Prachar Samiti's Ramniranjan Jhunjhunwala College of Arts, Science & Commerce (Empowered Autonomous)**  
> NAAC Re-Accredited 'A' Grade · ESTD. 1963 · Ghatkopar (West), Mumbai – 400086

All custom logic, verification, domain access control, alumni onboarding, branding, and UI streamlining live strictly inside **`plugins/rj-college/`**, **`config/`**, and **`scripts/`** — **zero Discourse core files are modified**.

---

## Table of Contents

1. [Key Features Overview](#1-key-features-overview)
2. [System Architecture Diagram](#2-system-architecture-diagram)
3. [Database Schema & ER Diagram](#3-database-schema--er-diagram)
4. [Student Onboarding & Verification Sequence Diagram](#4-student-onboarding--verification-sequence-diagram)
5. [Alumni Invite & Domain Access Control Diagram](#5-alumni-invite--domain-access-control-diagram)
6. [Security & Defense-in-Depth Architecture](#6-security--defense-in-depth-architecture)
7. [API Endpoints & Routes](#7-api-endpoints--routes)
8. [Verification Statuses & How Matching Works](#8-verification-statuses--how-matching-works)
9. [Forum Structure: Categories, Subcategories & Groups](#9-forum-structure-categories-subcategories--groups)
10. [Active Plugins & UI Cleanup Summary](#10-active-plugins--ui-cleanup-summary)
11. [Capacity, Performance & User Scaling Guide](#11-capacity-performance--user-scaling-guide)
12. [Configuration Reference](#12-configuration-reference)
13. [Admin Operations Handbook](#13-admin-operations-handbook)
14. [Repository Structure](#14-repository-structure)
15. [Local Setup Guide (Windows + WSL2 + Docker)](#15-local-setup-guide-windows--wsl2--docker)
16. [Real Email SMTP Configuration](#16-real-email-smtp-configuration)
17. [Automated Testing (`21` RSpec Examples)](#17-automated-testing-21-rspec-examples)
18. [Production VPS Launch & Security Hardening Checklist](#18-production-vps-launch--security-hardening-checklist)
19. [Viva Preparation, Attribution & License](#19-viva-preparation-attribution--license)

---

## 1. Key Features Overview

| Area | What Ashnora Does | How It Works |
|---|---|---|
| **Private Department Access** | Only authenticated, admin-approved members can view any topic, category, or chat. | `login_required = true`, `must_approve_users = true`, `hide_email_address_taken = true`. |
| **College Email Restriction** | Blocks unknown external domains (e.g., stranger `@gmail.com`) from signing up or requesting login links, 6-digit codes, or password resets. | `UsersControllerExtension` & `SessionControllerExtension` prepended onto Discourse controllers. |
| **Alumni Invite Bypass** | Alumni who no longer hold `@rjcollege.edu.in` can register via a valid Admin Invite link and keep using their personal Gmail afterward. | `VerificationService.valid_invite_key?` + `allowed_for_login_link?` permit valid invites and existing `active? && approved?` accounts. |
| **Single Editable Primary Email** | Users maintain one clean primary email (graduates can update from `@rjcollege.edu.in` to `@gmail.com` after login). | `enable_secondary_emails = false`, `email_editable = true`. |
| **CSV Roster Verification** | Admins upload student CSVs (`roll_number,course,email` or `roll_number,course`). Matching never auto-approves accounts. | `CsvImporter` transactional import + `VerificationService.record_signup!` with PostgreSQL `FOR UPDATE` row locking. |
| **One Account Per Student Record** | Prevents duplicate registration against the same roll number or email; deleting/rejecting a pending user automatically releases it. | Partial unique index on `rj_college_roster_entries.user_id WHERE user_id IS NOT NULL` + `before_destroy` / `user_destroyed` hook. |
| **Anti-Enumeration & Rate Limiting** | Never leaks whether an email or roll number is in the CSV or registered; blocks repeated unmatched attempts per IP. | Generic error/success messages + Discourse `RateLimiter` (`5` attempts / `15` min default). |
| **Admin-Only Verification Privacy** | Roll numbers, expected emails, courses, and CSV match badges are invisible to students and moderators. | `AdminConstraint` + `before_action :ensure_admin` + `ReviewableUserSerializer` `include_condition: -> { scope.is_admin? }`. |
| **Real-Time Chat & DMs** | Department chat channels (`General`, `Staff`), threads, and direct/group messages for all approved students. | Built-in `chat` plugin with `direct_message_enabled_groups = "1|2|10|11"`. |
| **Q&A Academic Tools** | Mark best answers in Practical Doubts, run polls, add collapsible code/output blocks, checklists, and emoji reactions. | Only 8 of 49 bundled plugins enabled (`rj-college`, `solved`, `reactions`, `details`, `poll`, `chat`, `checklist`, `presence`). |
| **Unified Ashnora Design System** | Cohesive `#0E253D` Scholar Navy, `#C81E45` Crimson Rose, `#F8FAFC` slate canvas, crisp rounded cards across every User & Admin view, custom logos/favicon, and rewritten college `/guidelines`. | Non-destructive SCSS theme (`rj-college-theme.scss`), plugin view overrides (`prepend_view_path`), and Glimmer/Ember connectors. |
| **Real Email Delivery (SMTP)** | Sends real activation links, 6-digit login codes, password resets, and notifications without storing secrets in Git. | Loaded from git-ignored `.env` (`DISCOURSE_USE_SMTP_ENVIRONMENT_IN_DEVELOPMENT=true`). |

---

## 2. System Architecture Diagram

```mermaid
flowchart LR
    subgraph Client["User / Admin Browser"]
        UI["Ashnora Web UI (Ember.js SPA + Ashnora Theme)"]
    end

    subgraph Host["Windows Host + Docker Desktop (WSL2 Ubuntu 24.04)"]
        subgraph Container["discourse_dev Container"]
            PF["Pitchfork Web Server (Rails 8.1.4.1 / Ruby 4.0.0)"]
            SK["Sidekiq Background Worker (Emails, Jobs, Rebake)"]
            EMB["Rolldown / Ember Dev Server (150 JS/GJS Modules)"]
            PLG["Custom Plugin: plugins/rj-college (Isolated Rails Engine)"]
        end
        PG[("PostgreSQL Database (Core + rj_college_* tables)")]
        RD[("Redis (Cache, Sessions, RateLimiter, Sidekiq Queue)")]
        FS[("Local Storage (Uploads, Backups, Branding Assets)")]
    end

    SMTP["SMTP Server (smtp.gmail.com:587 STARTTLS or College SMTP)"]

    UI <-->|"HTTP/HTTPS :3000"| PF
    UI <-->|"Dev Assets / Live Reload"| EMB
    PF <--> PLG
    PF <--> PG
    PF <--> RD
    PF <--> FS
    PF -->|"Enqueue Email / Async Jobs"| RD
    RD --> SK
    SK <--> PG
    SK -->|"STARTTLS Auth"| SMTP
    SMTP -->|"Activation, 6-Digit Code, Reset, Invite"| UI
```

---

## 3. Database Schema & ER Diagram

All custom data resides in **two dedicated plugin tables** linked cleanly to Discourse's core `users` table without altering any core Discourse table schema.

```mermaid
erDiagram
    users ||--o| rj_college_roster_entries : "claims (0..1)"
    users ||--o| rj_college_verifications : "has verification (0..1)"
    users ||--o{ reviewables : "pending admin review"
    users ||--o{ invites : "creates alumni invite"
    rj_college_roster_entries ||--o{ rj_college_verifications : "matched via (ON DELETE SET NULL)"

    users {
        int id PK
        string username UK
        string email UK
        bool admin
        bool moderator
        bool active
        bool approved
        int trust_level
        datetime created_at
    }

    rj_college_roster_entries {
        bigint id PK
        string roll_number UK "NOT NULL (uppercase normalized)"
        string course "NOT NULL (e.g. M.Sc. IT Part I)"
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
        string type "ReviewableUser / FlaggedPost / etc."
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

### How Core Discourse Tables Are Used Alongside the Plugin
- **`users` & `user_emails`:** stores the single editable primary email (`enable_secondary_emails = false`), approval flag (`approved`), and trust level (`0`–`4`).
- **`reviewables` & `reviewable_scores`:** holds pending user signups (`ReviewableUser`) and flagged posts until staff approve/reject them.
- **`categories` & `groups`:** stores academic hierarchy (`M.Sc. IT` → Part I/II, `B.Sc. IT` → FY/SY/TY, plus `Jobs`, `Internships`, `Projects`, `Practical Doubts`, `Alumni`, `General`) and role groups (`Students`, `Teachers`, `Alumni`).
- **`topics` & `posts`:** includes Welcome topic (`id=5`), Ashnora Community Guidelines (`id=4`), and category descriptions.
- **`chat_channels` & `chat_messages`:** powers `General`, `Staff`, and direct/group chats.
- **`site_settings`, `translation_overrides`, `admin_dashboard_sections`:** holds declarative config applied idempotently by `scripts/configure_college.rb`.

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
    alt Non-college email without valid invite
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
            UC->>RD: Enqueue Activation Email (Sidekiq -> SMTP)
            UC-->>UI: Generic "Check your email" confirmation
        end
    end

    S->>UI: Click email activation link (/u/activate-account/:token)
    UI-->>S: "Email verified. An IT Dept admin will review your account."
    Note over S,UI: Login stays BLOCKED while approved = false

    A->>UI: Open /review?type=ReviewableUser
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

    KIND -->|"Public Signup (POST /u)"| INV{"Has valid, unexpired Admin Invite key matching email?"}
    INV -->|"Yes (Alumni)"| ALLOW_S["Allow Signup -> Still requires Admin Approval"]
    INV -->|"No"| DOM_S{"Email ends with @rjcollege.edu.in?"}
    DOM_S -->|"Yes"| ALLOW_S
    DOM_S -->|"No"| BLOCK_S["Block Signup (Generic message, no CSV leak)"]

    KIND -->|"Login Link / 6-Digit Code / Reset"| DOM_L{"@rjcollege.edu.in?"}
    DOM_L -->|"Yes"| ALLOW_L["Allow & Send Email via SMTP"]
    DOM_L -->|"No"| ADM{"Admin / Developer Email?"}
    ADM -->|"Yes"| ALLOW_L
    ADM -->|"No"| APP{"Existing user with active = true AND approved = true?"}
    APP -->|"Yes (Approved Alumni on Gmail)"| ALLOW_L
    APP -->|"No (Stranger / Unapproved Gmail)"| BLOCK_L["Silently Block — Send ZERO Emails"]
```

---

## 6. Security & Defense-in-Depth Architecture

```mermaid
flowchart TD
    E["External HTTP Request"] --> L1["Layer 1: Private Access Gate (login_required + must_approve_users)"]
    L1 --> L2["Layer 2: Domain & Invite Control (@rjcollege.edu.in / Admin / Valid Invite / Approved Alumni)"]
    L2 --> L3["Layer 3: Anti-Enumeration (hide_email_address_taken + Generic Responses)"]
    L3 --> L4["Layer 4: Rate Limiting (Redis RateLimiter: 5 failed / 15 min per IP + Discourse Limits)"]
    L4 --> L5["Layer 5: Database Concurrency & Integrity (FOR UPDATE Row Lock + Partial Unique Index)"]
    L5 --> L6["Layer 6: RBAC & Privacy (AdminConstraint + ensure_admin + Admin-Only Serializer)"]
    L6 --> L7["Layer 7: Browser Hardening (CSP + frame-ancestors + no Gravatar + no external sharing)"]
    L7 --> L8["Layer 8: Secrets & Code Hygiene (.env git-ignored, zero eval/system/sql-interp/html_safe)"]
```

### Static Security Scan Status (`plugins/rj-college/`)
- **Zero** `eval()`, `system()`, `exec()`, `find_by_sql()`, `permit!`, `html_safe`, or CSRF-skipping `skip_before_action` calls across `app/`, `lib/`, and `plugin.rb`.
- Only one static `raw(t 'finish_installation.register.no_emails')` call exists on the one-time setup view (zero user input).
- **No Discourse core files modified** — safe to upgrade upstream Discourse security patches cleanly.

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
| `POST` | `/u` | `UsersControllerExtension` | Enforces `@rjcollege.edu.in` (unless valid invite key), optional roll number, rate limiter, transactional CSV match without auto-approval. |
| `POST` | `/session/forgot_password` | `UsersControllerExtension` | Suppresses reset emails for unknown/unapproved non-college accounts while allowing `@rjcollege.edu.in`, admins, and approved alumni. |
| `POST` | `/u/email-login` | `SessionControllerExtension` | Same domain/admin/approved-alumni check for one-time email login links. |
| `POST` | `/session/login-code` | `SessionControllerExtension` | Same domain/admin/approved-alumni check for 6-digit email login codes. |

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

> **Important:** Even `matched` accounts are **never** auto-approved. An IT Department administrator always makes the final decision in `/review?type=ReviewableUser`.

---

## 9. Forum Structure: Categories, Subcategories & Groups

Academic order is locked (`fixed_category_positions = true`) across `/` and `/categories`:

| Order | Category | Subcategories | Purpose |
|---|---|---|---|
| 1 | **M.Sc. IT** | `M.Sc. IT Part I`, `M.Sc. IT Part II` | Postgraduate notices, syllabus, research & projects |
| 2 | **B.Sc. IT** | `FY B.Sc. IT`, `SY B.Sc. IT`, `TY B.Sc. IT` | Year-wise undergraduate notices, practicals & notes |
| 3 | **Practical Doubts** | — | Lab code debugging & Q&A (use **Solved** badge!) |
| 4 | **Projects** | — | Build logs, documentation, Git repos & viva prep |
| 5 | **Internships** | — | Stipend leads, experiences & resume reviews |
| 6 | **Jobs** | — | Fresher openings, campus drives & alumni referrals |
| 7 | **Alumni** | — | Graduate mentorship, networking & career talks |
| 8 | **General** | — | Department-wide announcements & discussions |

- **Groups:** `Students`, `Teachers`, `Alumni` (internal system groups such as `trust_level_0..4`, `everyone`, `anonymous_users`, and `logged_in_users` remain intact in PostgreSQL for permissions and are hidden visually on `/admin/groups` and `/g`).
- **Pre-seeded `Site Feedback` (`id=1`):** hidden non-destructively everywhere (cards, sidebar, dropdowns, composer) via CSS.

---

## 10. Active Plugins & UI Cleanup Summary

### Enabled Plugins (`8` of `49` bundled on disk)
`rj-college` *(custom)*, `discourse-solved`, `discourse-reactions`, `discourse-details`, `poll`, `chat`, `checklist`, `discourse-presence`.

### Disabled Unneeded Plugins
`boards`, `discourse-narrative-bot`, `discourse-workflows`, `discourse-templates`, `discourse-lazy-videos`, `discourse-local-dates`, `discourse-topic-voting`, `footnote`, `spoiler-alert`, plus all ad/AI/SSO/monetization plugins remain off (`false`).

### Streamlined Admin & User Surfaces
- **Admin sidebar:** `~48` → **`19` essential items** (`Home`, `Users`, `Groups`, `All site settings`, `Review`, `Reports`, `About`, `Categories`, `Login`, `Watched words`, `Flags`, `Email settings`, `Email logs`, `Security`, `Spam`, `Logs`, `Installed plugins`, **`RJ College`**, `Backups`, `Problem checks`). Entire `Appearance` section, `MCP`, `Embedding`, `Experimental`, `API keys`, `Webhooks`, `Developer`, and unused plugin links are hidden.
- **Trimmed Admin settings pages:** `/admin/users/settings` (`51` → **`15`**), `/admin/groups` (`14` → **`6` cards**), `/admin/site_settings` (`63` → **`22` categories** + 500+ dead plugin rows hidden), `/review` (`View All` queue only), **Email** (`61` → `~11`), **Security** (`34` → `10`), **Spam** (`30` → `10`), **Login** (`28` → `~12`), **Flags** (`16` → `~9`).
- **Admin Dashboard (`/admin`):** hides `Search`, Discourse Version / `View on GitHub`, `What's new in Discourse`, and `Configure` button; keeps **Highlights**, **Reports**, **Traffic**, **Engagement**, and **Storage**.
- **User UI:** unified Ashnora cards across `/`, `/login`, `/signup`, `/u/activate-account`, `/guidelines`, `/about`, `/g`, `/badges`, `/u`, `/search`, `/chat` (incl. drawer & Start DM modal), and all 6 profile tabs; hides `Calendar`, `Theme`, `Color Palette`, `Interface language`, `Content languages`, `Auto-translate`, `Default calendar`, `Filter` (`More...`), passkeys, secondary emails, and all external `discourse.org` / `github.com/discourse` links.

---

## 11. Capacity, Performance & User Scaling Guide

Because **Ashnora** runs on Discourse's battle-tested **Rails + PostgreSQL + Redis + Sidekiq** stack, it scales smoothly from a small college cohort to thousands of students and alumni:

| Deployment Tier | Hardware Specs | Registered Users | Concurrent Active Users | Typical Use Case |
|---|---|---|---|---|
| **Current Local Dev** *(Docker `bin/dev`)* | Windows + WSL2 laptop (`3` Pitchfork workers, `1` Sidekiq) | Up to **~200** (for testing) | **~5–15** simultaneous | Final project development, viva demo & testing |
| **Small Production VPS** | 2 vCPU · 4 GB RAM · 40 GB SSD (Linux + official `discourse_docker`) | **500–2,000** | **~50–100** simultaneous | Full RJ College IT Dept (FY/SY/TY B.Sc. IT + M.Sc. IT + faculty + alumni) |
| **Medium Production VPS** | 4 vCPU · 8 GB RAM · 80 GB SSD | **2,000–10,000** | **~200–400** simultaneous | Multi-department / whole-college rollout |
| **Large / Multi-Node** | Separate Postgres + Redis + Web nodes + S3/Object Storage | **50,000+** | **1,000+** simultaneous | University-wide network |

**Estimated Storage Footprint (for a typical IT Department of ~500 students + alumni):**
- **PostgreSQL DB:** ~50–250 MB / year (text, Q&A, chat messages, audit logs)
- **Uploads (screenshots, PDFs, code images):** ~1–5 GB / year (configure upload size limits in `Files`)
- **Automated Backups:** keep 5–10 rolling backups (compresses nicely; store off-server in production)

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
- **Identity:** `title: "Ashnora"`, `short_site_description: "IT Department"`, `contact_url: "https://www.rjcollege.edu.in/"`, `enable_powered_by_discourse: false`
- **Access & Privacy:** `login_required: true`, `must_approve_users: true`, `hide_email_address_taken: true`, `enable_passkeys: false`, `enable_secondary_emails: false`, `email_editable: true`, `gravatar_enabled: false`, `allow_profile_backgrounds: false`, `share_links: ""`, `tagging_enabled: false`, `direct_message_enabled_groups: "1|2|10|11"`
- **Disabled Unused Backend Features:** `mcp_server_enabled: false`, `enable_ai_content_labelling_in_composer: false`, `enable_form_templates: false`

---

## 13. Admin Operations Handbook

| Task | Where / How |
|---|---|
| **Upload student CSV** | Go to `/admin/plugins/rj-college/roster` → choose `.csv` (`roll_number,course,email` or `roll_number,course`) → **Upload CSV**. |
| **Approve or reject pending students** | Go to `/review` → inspect the blue **Admin-Only Verification Card** → **Approve User** or **Reject/Delete** (deleting frees their CSV row). |
| **Invite Alumni (no college email)** | Click **`Invite`** in sidebar (`/new-invite`) → generate invite link/email → send to alumnus. They can sign up using `@gmail.com` and still require admin approval. |
| **Graduate switches to `@gmail.com`** | After login, user opens **Preferences → Account → Email** and updates their single primary email. Because they are `active? && approved?`, login links, 6-digit codes, and password resets continue working on Gmail. |
| **Add / remove another Admin** | Open `/admin/users` → click the user → **Grant Admin** / **Revoke Admin**. *(Also add/remove from `DISCOURSE_DEVELOPER_EMAILS` in `.env` for fallback recovery.)* |
| **Check sent / bounced / skipped emails** | Go to **Admin → Email → Email logs** (`/admin/email/logs`). |
| **Create / download backup** | Go to **Admin → Advanced → Backups** (`/admin/backups`). |
| **Re-apply declarative config safely** | Re-run `scripts/configure_college.rb` (idempotent — safe to run repeatedly without duplicating categories/groups). |

---

## 14. Repository Structure

```text
RjForums/
├── config/
│   └── college_setup.yml                      # Brand, settings, categories/subcategories, groups, translations
├── scripts/
│   ├── setup.sh                               # Full reproducible WSL2 + Docker setup
│   ├── configure_college.rb                   # Idempotent setup, Welcome topic, /guidelines, dashboard defaults
│   ├── start.sh                               # Launches discourse_dev + bin/dev (loads git-ignored .env)
│   └── test.sh                                # Runs the 21 RSpec specs against dummy CSV data
├── plugins/
│   └── rj-college/
│       ├── plugin.rb                          # Plugin entry point, hooks, serializer extensions
│       ├── config/
│       │   ├── settings.yml                   # 5 plugin settings
│       │   ├── routes.rb                      # AdminConstraint-protected engine routes
│       │   └── locales/{server,client}.en.yml # Generic anti-enumeration & UI labels
│       ├── db/migrate/
│       │   └── 20261229000001_create_rj_college_tables.rb
│       ├── lib/rj_college/
│       │   ├── engine.rb                      # Isolated Rails Engine
│       │   ├── users_controller_extension.rb  # Signup domain/invite/CSV + password-reset gate
│       │   └── session_controller_extension.rb# Email login link & 6-digit code gate
│       ├── app/
│       │   ├── models/rj_college/             # RosterEntry, Verification
│       │   ├── services/rj_college/           # CsvImporter, VerificationService
│       │   ├── controllers/rj_college/        # AdminController (ensure_admin)
│       │   └── views/                         # Bespoke Ashnora finish_installation views
│       ├── assets/
│       │   ├── javascripts/discourse/         # Signup transformer, Admin nav, Review card, Hero, Footer
│       │   └── stylesheets/                   # rj-college.scss + global rj-college-theme.scss
│       ├── admin/assets/javascripts/          # /admin/plugins/rj-college/roster route & template
│       ├── public/images/                     # ashnora-mark.png, rjc-logo-header.png, rjc-emblem.png, favicon
│       └── spec/                              # Dummy CSV fixture + model & request specs (21 examples)
├── .env.example                               # Safe SMTP/admin env var template (no real secrets)
├── .gitignore                                 # Excludes .env, keys, real student CSVs
├── LICENSE                                    # GPL-2.0-or-later license notice
├── DEPLOYMENT.md                              # Step-by-step production VPS deployment guide
├── README.md                                  # This documentation
└── VIVA_GUIDE.md                              # Plain-English file-by-file viva guide
```

---

## 15. Local Setup Guide (Windows + WSL2 + Docker)

1. Install **Docker Desktop** with **WSL2** and **Ubuntu 24.04** integration enabled.
2. Open Ubuntu 24.04 and run:
   ```bash
   cd /mnt/f/w4hid_discourse   # or wherever you cloned RjForums
   chmod +x scripts/*.sh
   ./scripts/setup.sh
   ```
   *(Discourse core is cloned into `~/discourse` on Ubuntu's fast ext4 filesystem — never inside `/mnt/c`.)*
3. Copy `.env.example` to `.env` and fill in `DISCOURSE_DEVELOPER_EMAILS` + SMTP settings (never commit `.env`).
4. Start the forum:
   ```bash
   ./scripts/start.sh
   ```
5. Open:
   - Forum Home / Login: **`http://localhost:3000`**
   - Admin Dashboard: **`http://localhost:3000/admin`**
   - Admin CSV Roster: **`http://localhost:3000/admin/plugins/rj-college/roster`**
   - Pending Approvals: **`http://localhost:3000/review`**

> **Tip (Docker Desktop + WSL2 boot race):** If `discourse_dev` reports missing `bin/dev` immediately after a Windows reboot, run `docker restart discourse_dev` once and then `./scripts/start.sh`.

---

## 16. Real Email SMTP Configuration

1. Copy `.env.example` to `.env` (`.env` is git-ignored):
   ```bash
   cp .env.example .env
   ```
2. Set the required variables in `.env` (example for Gmail SMTP with an App Password):
   ```env
   DISCOURSE_DEVELOPER_EMAILS=admin@rjcollege.edu.in
   DISCOURSE_USE_SMTP_ENVIRONMENT_IN_DEVELOPMENT=true
   DISCOURSE_SMTP_ADDRESS=smtp.gmail.com
   DISCOURSE_SMTP_PORT=587
   DISCOURSE_SMTP_USER_NAME=your-sender@gmail.com
   DISCOURSE_SMTP_PASSWORD=your-16-char-app-password
   DISCOURSE_SMTP_ENABLE_START_TLS=true
   DISCOURSE_SMTP_AUTHENTICATION=plain
   ```
3. Restart `./scripts/start.sh` — it automatically passes `.env` into `discourse_dev` via `--env-file`.
4. Verify delivery in **Admin → Email → Email logs**.

---

## 17. Automated Testing (`21` RSpec Examples)

```bash
./scripts/test.sh
```

Tests run against dummy fixture data only (`plugins/rj-college/spec/fixtures/dummy_students.csv`) and pass **`21 examples, 0 failures`**:
- **CSV Import & RBAC:** `roll_number,course,email` and `roll_number,course` import; anonymous & regular users blocked from CSV endpoints and roll numbers.
- **Signup Validation & Privacy:** `@rjcollege.edu.in` enforcement, email-only vs. roll-number-required toggle, zero enumeration on `/u` and `/u/check_email`.
- **Matching, Concurrency & Lifecycle:** no auto-approval on CSV match, one account per roll number, release on user deletion, IP rate limiting (`HTTP 429`), admin-only `ReviewableUserSerializer` fields, and full **signup → email activation → blocked → admin review → approval → first login** flow.
- **Domain, Alumni Invite & Reset Rules:** blocks unknown/unapproved Gmail strangers from login links, 6-digit codes, and password resets; allows `@rjcollege.edu.in`, admins, valid Admin Invite keys (while rejecting invalid keys), and approved alumni who moved to Gmail.

---

## 18. Production VPS Launch & Security Hardening Checklist

> **Current local environment runs in `RAILS_ENV=development` on `http://localhost:3000` — great for local demo & viva, NOT for public internet hosting.**  
> **For complete step-by-step live server setup (hosting, DNS, SSL, `app.yml` plugin hook, backups, and troubleshooting), see [DEPLOYMENT.md](DEPLOYMENT.md).**

Before launching Ashnora to real students online:

- [ ] **Deploy in Production Mode:** install official Discourse production Docker (`discourse_docker`) on a Linux VPS with a custom domain and mount `plugins/rj-college` in `app.yml`.
- [ ] **Enable HTTPS/TLS:** provision a valid SSL certificate (Let's Encrypt built into `discourse_docker`) and set **`force_https = true`**.
- [ ] **Rotate All Credentials:** revoke/regenerate any SMTP App Password used during dev and change Linux/WSL passwords.
- [ ] **Use Production SMTP:** configure official college SMTP or a transactional email service (Brevo / Postmark / SES / Mailgun) with SPF, DKIM, and DMARC records on your custom domain.
- [ ] **Enforce 2FA for Staff/Admins:** set **`enforce_second_factor = "staff"`** (or `"all"`) after enrolling authenticator apps.
- [ ] **Tune College Wi-Fi NAT Limit:** raise `max_new_accounts_per_registration_ip` (default `3`) if a whole lab/classroom shares one campus public IP during onboarding.
- [ ] **Confirm Email-Change Policy:** keep `require_change_email_confirmation = false` only if alumni lose old college inboxes before switching to Gmail; set `true` for stronger takeover protection if college inboxes remain active.
- [ ] **Enable Automated Backups:** schedule daily backups in `/admin/backups` with off-server storage.
- [ ] **Keep Upstream Updated:** regularly rebuild Discourse to receive security patches (zero core edits makes upgrades painless).

---

## 19. Viva Preparation, Attribution & License

- See **[VIVA_GUIDE.md](VIVA_GUIDE.md)** for a plain-English explanation of every file and top viva questions & answers.
- **Attribution & License:** Built on **[Discourse](https://github.com/discourse/discourse)** under the **GNU General Public License v2.0 or later (GPL-2.0-or-later)**. Original Discourse copyright and license notices are preserved in **[LICENSE](LICENSE)**.
