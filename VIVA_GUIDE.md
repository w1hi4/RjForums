# Viva Guide — Simple Explanation of Every File in `RjForums`

Use this sheet to explain any file in your project during your M.Sc. IT viva.

## 1. Project-Level Setup & Automation

| File | Simple Explanation |
|---|---|
| `config/college_setup.yml` | Stores **Ashnora** branding, security/UI settings, categories & subcategories (`M.Sc. IT` Part I/II, `B.Sc. IT` FY/SY/TY, `Practical Doubts`, `Projects`, `Internships`, `Jobs`, `Alumni`), groups (`Students`, `Teachers`, `Alumni`), and clean translation overrides. |
| `scripts/setup.sh` | One-command setup script. Clones Discourse into `~/discourse` (fast Linux filesystem), symlinks/mounts `plugins/rj-college`, pulls the Discourse Docker dev image, installs gems & JS packages, migrates dev & test databases, and runs `configure_college.rb`. |
| `scripts/configure_college.rb` | Reads `config/college_setup.yml` and safely creates/updates the forum title, settings, categories/subcategories, groups, Ashnora welcome topic, `/guidelines` topic, and dashboard defaults (idempotent). |
| `scripts/start.sh` | Starts `discourse_dev` and runs Discourse's `bin/dev` server. Automatically passes your local `.env` SMTP settings if present (without ever committing passwords). |
| `scripts/test.sh` | Runs the automated RSpec tests for `plugins/rj-college`. |
| `.env.example` | Safe template showing which SMTP environment variables to set locally for sending real emails. Contains zero real passwords. |
| `.gitignore` | Tells Git to ignore `.env`, keys, and real student CSV files so secrets and personal data are never pushed to GitHub. |
| `LICENSE` | Preserves Discourse's GPL-2.0-or-later attribution and license notice. |
| `README.md` | Full documentation of how to set up, run, configure email, and test the project. |

## 2. Custom Plugin (`plugins/rj-college/`)

| File | Simple Explanation |
|---|---|
| `plugin.rb` | The **entry point** of the plugin. Discourse reads this first. It loads the engine, attaches our signup hook to `UsersController` (without editing Discourse core), adds admin-only verification data to `ReviewableUserSerializer`, and releases a claimed CSV entry when a user is deleted. |
| `config/settings.yml` | Plugin settings admins can change in **Admin → Settings** (`rj_college_enabled`, `rj_college_require_roll_number` currently `false` for email-only signup, `rj_college_email_domain`, rate limit count & window). |
| `config/routes.rb` | Defines admin-only routes under `/admin/plugins/rj-college`. Every route enforces `AdminConstraint.new`. |
| `config/locales/server.en.yml` | Server-side messages (generic so attackers cannot guess who is in the CSV). |
| `config/locales/client.en.yml` | Frontend UI labels for signup, Review Queue card, and Admin CSV upload page. |
| `db/migrate/20261229000001_create_rj_college_tables.rb` | Creates `rj_college_roster_entries` (unique index on `roll_number` and unique partial index on `user_id`) and `rj_college_verifications` (unique index on `user_id`). |
| `lib/rj_college/engine.rb` | Creates an isolated Rails Engine (`RjCollege`) keeping plugin code separated from Discourse core. |
| `lib/rj_college/users_controller_extension.rb` | Safely extends `UsersController#create` and password-reset flows using Ruby `prepend` (zero core edits). Enforces `@rjcollege.edu.in` domain, allows valid Admin Invite keys (for alumni) and approved existing accounts, checks rate limit, optionally enforces roll number, and records CSV match without auto-approving. |
| `lib/rj_college/session_controller_extension.rb` | Safely extends `SessionController` email-login and 6-digit login code endpoints so unapproved `@gmail.com` strangers cannot request login links/codes, while `@rjcollege.edu.in` users, admins, and approved alumni (even after changing email to `@gmail.com`) work seamlessly. |
| `app/models/rj_college/roster_entry.rb` | Represents one row from the uploaded CSV (`roll_number`, `course`, `email`). Normalizes fields and enforces uniqueness. |
| `app/models/rj_college/verification.rb` | Stores each user's verification status (`matched`, `matched_email`, `matched_roll_only`, `email_mismatch`, `already_claimed`, `not_found`). |
| `app/services/rj_college/csv_importer.rb` | Safely reads an uploaded CSV, validates headers, skips bad/duplicate rows, and saves valid rows inside a database transaction. |
| `app/services/rj_college/verification_service.rb` | Core verification logic: domain check, Discourse `RateLimiter` for wrong attempts, atomic row-locked claiming (`FOR UPDATE`), releasing on delete, and building the admin-only summary hash. |
| `app/controllers/rj_college/admin_controller.rb` | Admin-only backend API for CSV import, listing roster entries, deleting unclaimed entries, and viewing verification records. Uses `before_action :ensure_admin`. |
| `assets/javascripts/discourse/lib/rj-college-state.js` | Small in-memory helper holding an optional roll number until signup submits. |
| `assets/javascripts/discourse/initializers/rj-college-signup.js` | Uses Discourse's official `create-account` behavior transformer to attach optional roll number data on signup. |
| `assets/javascripts/discourse/connectors/create-account-after-email/rj-college-roll-number.gjs` | Shows the `@rjcollege.edu.in` hint below the email field (and only shows the roll number box if `rj_college_require_roll_number` is turned on). |
| `assets/javascripts/discourse/connectors/reviewable-item-summary/rj-college-verification-card.gjs` | Shows the **Admin Only** blue verification card inside Discourse's Review Queue with email, domain check, CSV roll number (if matched), course, and match status. |
| `assets/javascripts/discourse/admin-rj-college-plugin-route-map.js` | Registers `/admin/plugins/rj-college` in Discourse's admin router. |
| `assets/javascripts/discourse/components/rj-college-admin-panel.gjs` | Admin UI component with CSV upload form, import summary, roster table, delete button, and verification records table. |
| `admin/assets/javascripts/discourse/routes/admin-plugins/show/rj-college.js` | Fetches roster and verification JSON data when an admin opens `/admin/plugins/rj-college`. |
| `admin/assets/javascripts/discourse/templates/admin-plugins/show/rj-college.gjs` | Renders `RjCollegeAdminPanel` on the admin plugin page. |
| `assets/stylesheets/rj-college.scss` | Styling for the plugin's signup hint, admin CSV page, and Review Queue verification card. |
| `assets/stylesheets/rj-college-theme.scss` | Global **Ashnora** look & feel (slate canvas, `#0E253D` Scholar Navy, `#C81E45` Crimson Rose) — unified cards across `/`, `/login`, `/signup`, `/u/activate-account`, `/guidelines`, `/about`, `/g`, `/badges`, `/u`, `/search`, `/chat`, `/review`, all profile/preference tabs, and trimmed Admin sidebar & settings pages — without editing Discourse core. |
| `assets/javascripts/discourse/connectors/above-login/rjc-login-hero.gjs` | Branded welcome hero showing the **Ashnora** logo mark, motto *"विद्या अमृतं अश्नुते"*, **Department of Information Technology**, and M.Sc. IT / B.Sc. IT / Faculty / Alumni badges. |
| `assets/javascripts/discourse/connectors/below-login-buttons/rjc-login-note.gjs` | Short `@rjcollege.edu.in` IT Department access & admin-approval notice beneath the login/signup buttons. |
| `assets/javascripts/discourse/connectors/below-footer/rjc-footer.gjs` | Branded **Ashnora** IT Department footer with logo mark and college details. |
| `public/images/ashnora-mark.png`, `rjc-*.png` | Custom **Ashnora** geometric `A` mark (derived from *Vidya Amritam Ashnute*), **`Ashnora | IT DEPARTMENT`** horizontal header logo lockup, small/app icon, and favicon. |
| `app/views/layouts/finish_installation.html.erb`, `index.html.erb` | Bespoke **Ashnora — IT Department** setup card & layout replacing the default party-popper screen, loaded cleanly via `prepend_view_path` with zero Discourse core edits. |
| `spec/fixtures/dummy_students.csv` | Dummy student rows used only for testing (no real student data). |
| `spec/models/rj_college_roster_entry_spec.rb` | Model tests for normalization and uniqueness constraints. |
| `spec/requests/rj_college_plugin_spec.rb` | Full request & lifecycle tests (21 total RSpec examples across model & request specs covering CSV upload, admin-only access, email-only signup, domain restriction, valid alumni invite bypass, approved `@gmail.com` alumni login/reset, anti-enumeration, no auto-approval, uniqueness, rate limiting, and signup → review → approval → login). |

## Top Viva Questions & Short Answers
- **Why isn't all of Discourse core copied into `RjForums`?** Discourse core has ~29,500 files (~355 MB). Keeping core separate and reproducing it via `scripts/setup.sh` makes upgrades safe, keeps the repo small, and lets examiners immediately see the code *you* built.
- **Did you modify any Discourse core files?** No. `git status` in `~/discourse` is completely clean.
- **How do you prevent two accounts from using the same student record?** Both a PostgreSQL `UNIQUE` index and a transaction row lock (`FOR UPDATE`).
- **Can an attacker check if an email is in the CSV?** No. Signup always returns the exact same generic message, and `hide_email_address_taken` hides whether an account email already exists.
- **Does matching approve a student automatically?** No. `must_approve_users` stays `true` — an admin must always review and approve manually.
