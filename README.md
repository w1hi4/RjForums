# RJ College Discourse Verification Plugin (`rj-college`)

Built on **[Discourse](https://github.com/discourse/discourse)** (GPL-2.0-or-later).  
This plugin adds college-specific student verification to **Hindi Vidya Prachar Samiti's RAMNIRANJAN JHUNJHUNWALA COLLEGE OF ARTS, SCIENCE & COMMERCE (EMPOWERED AUTONOMOUS) Forum** **without modifying any Discourse core files**.

## What Was Added

### Forum Setup (Configured in Discourse)
- Forum title: `Hindi Vidya Prachar Samiti's RAMNIRANJAN JHUNJHUNWALA COLLEGE OF ARTS, SCIENCE & COMMERCE (EMPOWERED AUTONOMOUS) Forum`
- Security settings: `login_required = true`, `must_approve_users = true`, `hide_email_address_taken = true`
- Categories: `M.Sc. IT`, `B.Sc. IT`, `Practical Doubts`, `Projects`, `Internships`, `Alumni`
- Groups: `Students`, `Teachers`, `Alumni`

### Plugin Features (`rj-college`)
1. **Admin CSV Upload** (`/admin/plugins/rj-college`): upload a CSV with `roll_number,course,email` (or `roll_number,course`).
2. **Required College Email on Signup (Email-Only Mode by Default)**: users must sign up with an `@rjcollege.edu.in` email. *(The roll number input is currently disabled via `rj_college_require_roll_number = false` so only the college email is required; it can be re-enabled anytime from Admin → Settings without code changes.)*
3. **No Auto-Approval**: even when roll number and email match the CSV, the user stays unapproved until an admin manually reviews and approves them.
4. **One Roll Number = One Account**: enforced by a PostgreSQL unique constraint and row locking inside a transaction. Rejected/deleted users automatically release their roll number.
5. **No Enumeration Leak**: the signup screen never reveals whether an email or roll number exists in the CSV (or whether an email is already registered).
6. **Rate Limiting**: limits repeated wrong/unmatched roll number attempts per IP using Discourse's built-in `RateLimiter`.
7. **Admin-Only Visibility**: roll numbers, CSV entries, and match statuses are protected by `AdminConstraint`, `ensure_admin`, and serializer `include_condition: -> { scope.is_admin? }`.

> **Data & Secrets Policy:** Only dummy student data (`spec/fixtures/dummy_students.csv`) is stored in this repository. Never commit real student CSVs, passwords, SMTP credentials, or API keys.

## How to Run Locally (Windows + WSL2 Ubuntu 24.04 + Docker)

1. Start **Docker Desktop** with WSL2 integration enabled for `Ubuntu-24.04`.
2. In Ubuntu (`wsl -d Ubuntu-24.04`):
   - Discourse core lives at `~/discourse` (never modified).
   - This plugin repo is mounted/symlinked at `~/discourse/plugins/rj-college`.
3. Run database migrations:
   ```bash
   ~/discourse/bin/docker/migrate
   ```
4. Start the development server:
   ```bash
   ~/discourse/bin/docker/dev
   ```
5. Open `http://localhost:3000` in your browser.
6. Admin CSV upload page: `http://localhost:3000/admin/plugins/rj-college`
7. Pending user review queue: `http://localhost:3000/review?type=ReviewableUser`

## Sending Real Local Development Emails (No Passwords in Git!)

Set SMTP settings using **environment variables** when running Discourse — never hardcode passwords in code or commit them to Git:

```bash
export DISCOURSE_SMTP_ADDRESS="smtp.gmail.com"
export DISCOURSE_SMTP_PORT="587"
export DISCOURSE_SMTP_ENABLE_START_TLS="true"
export DISCOURSE_SMTP_AUTHENTICATION="plain"
export DISCOURSE_SMTP_USER_NAME="your-sender-email@example.com"
export DISCOURSE_SMTP_PASSWORD="your-app-password"
export DISCOURSE_DEVELOPER_EMAILS="your-admin-email@example.com"
```

## Running the Tests

```bash
~/discourse/bin/docker/rspec plugins/rj-college/spec
```

## Documentation for Viva
See [VIVA_GUIDE.md](VIVA_GUIDE.md) for a simple, file-by-file explanation of how this plugin works.

## Attribution & License
Built on [Discourse](https://github.com/discourse/discourse).  
All original Discourse copyright and GPL-2.0-or-later license notices are preserved — see [LICENSE](LICENSE).
