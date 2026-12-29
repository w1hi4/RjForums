# Viva Guide — Simple Explanation of Every File

Use this sheet to explain any file in `rj-college` during your M.Sc. IT project viva.

| File | Simple Explanation |
|---|---|
| `plugin.rb` | The **entry point** of the plugin. Discourse reads this first. It loads our models/services, attaches our signup hook to `UsersController` (without editing Discourse core), adds the admin-only verification card data to `ReviewableUserSerializer`, and releases a roll number if a pending user is deleted. |
| `config/settings.yml` | Defines the plugin settings admins can tweak in **Admin → Settings** (enable plugin, `rj_college_require_roll_number` currently `false` for email-only signup, allowed domain `rjcollege.edu.in`, max failed attempts, time window). |
| `config/routes.rb` | Registers our admin-only URLs under `/admin/plugins/rj-college`. Every route uses `AdminConstraint.new`, so non-admins cannot access them. |
| `config/locales/server.en.yml` | Stores server-side text/error messages (like *"Please register using a valid @rjcollege.edu.in college email address"*). All messages are intentionally generic so attackers cannot guess who is in the CSV. |
| `config/locales/client.en.yml` | Stores frontend UI text shown on the signup form, Review Queue card, and Admin CSV upload page. |
| `db/migrate/20261229000001_create_rj_college_tables.rb` | Creates two database tables: `rj_college_roster_entries` (imported CSV students, with a **unique index** on `roll_number` and `user_id` so one roll number belongs to only one account) and `rj_college_verifications` (stores each signup attempt's match status for admins). |
| `lib/rj_college/engine.rb` | Creates an isolated Rails Engine namespace (`RjCollege`) so our plugin code stays cleanly separated from Discourse core. |
| `lib/rj_college/users_controller_extension.rb` | Safely extends Discourse's `UsersController#create` using Ruby `prepend` (zero core edits). It checks the rate limit, enforces `@rjcollege.edu.in` and a required roll number, and saves the verification record on `finish_registration`. It never auto-approves anyone and never reveals CSV matches. |
| `app/models/rj_college/roster_entry.rb` | Represents one row from the uploaded CSV. Cleans/normalizes roll numbers (uppercase, trimmed) and emails (lowercase), and enforces uniqueness. |
| `app/models/rj_college/verification.rb` | Links a Discourse user account to the roll number they entered and records the match status (`matched`, `matched_roll_only`, `email_mismatch`, `already_claimed`, or `not_found`). |
| `app/services/rj_college/csv_importer.rb` | Safely reads an uploaded CSV, validates headers (`roll_number`, `course`, optional `email`), skips bad/duplicate lines, and saves valid students inside a database transaction. |
| `app/services/rj_college/verification_service.rb` | Contains the core business logic: domain check, Discourse `RateLimiter` for wrong attempts, atomic row-locked claiming of a roll number, releasing a roll number when a user is deleted, and building the admin-only summary. |
| `app/controllers/rj_college/admin_controller.rb` | Admin-only backend API for uploading CSVs, listing roster entries, deleting unclaimed entries, and viewing verification logs. Uses `before_action :ensure_admin`. |
| `assets/javascripts/discourse/lib/rj-college-state.js` | A tiny temporary variable that holds the roll number the student typed until the signup request is sent, then clears it. |
| `assets/javascripts/discourse/initializers/rj-college-signup.js` | Uses Discourse's official `create-account` behavior transformer to attach `rj_college_roll_number` when the signup form submits. |
| `assets/javascripts/discourse/connectors/create-account-after-email/rj-college-roll-number.gjs` | Adds the required **College Roll Number** input box and `@rjcollege.edu.in` hint right below the email box on Discourse's signup page. |
| `assets/javascripts/discourse/connectors/reviewable-item-summary/rj-college-verification-card.gjs` | Displays the **Admin Only** blue verification card inside Discourse's Review Queue showing the student's email, roll number, course, and CSV match badge. |
| `assets/javascripts/discourse/admin-rj-college-plugin-route-map.js` | Registers `/admin/plugins/rj-college` in Discourse's admin frontend router. |
| `assets/javascripts/discourse/components/rj-college-admin-panel.gjs` | The Admin UI component: CSV upload form, import summary, roster table, delete button for unclaimed rows, and verification log table. |
| `admin/assets/javascripts/discourse/routes/admin-plugins/show/rj-college.js` | Fetches the roster and verification JSON data when the admin opens `/admin/plugins/rj-college`. |
| `admin/assets/javascripts/discourse/templates/admin-plugins/show/rj-college.gjs` | Renders `RjCollegeAdminPanel` on the admin plugin page. |
| `assets/stylesheets/rj-college.scss` | All visual styling (colors, badges, table layout, signup input). Change colors here anytime to customize the look! |
| `spec/fixtures/dummy_students.csv` | Dummy student rows used only for automated testing (no real student data). |
| `spec/models/rj_college_roster_entry_spec.rb` | Automated model tests for normalization and uniqueness constraints. |
| `spec/requests/rj_college_plugin_spec.rb` | Automated end-to-end request tests for CSV upload, admin-only access, required `@rjcollege.edu.in` email, no enumeration leak, no auto-approval, uniqueness, rate limiting, and the full flow: **signup → admin review → approval → first login**. |
| `.gitignore` | Prevents secrets, `.env` files, and real student CSVs from ever being committed to Git. |
| `LICENSE` | Keeps Discourse's GPL-2.0-or-later attribution and license notice intact. |
| `README.md` | Project overview, setup instructions, SMTP env var guide, test commands, and attribution. |

## Key Viva Questions & Quick Answers
- **Why didn't you edit Discourse core files?** So Discourse can still be upgraded safely and all college changes stay isolated in one Git repository (`plugins/rj-college`).
- **What prevents two students from claiming the same roll number?** Both a PostgreSQL `UNIQUE` index on `roll_number` / `user_id` AND a row lock (`FOR UPDATE`) inside a database transaction.
- **Can someone guess if an email is in the CSV?** No. The signup response is identical whether the email/roll number matches or not, and `hide_email_address_taken` hides duplicate account emails.
- **Does matching a roll number approve the student automatically?** No. `must_approve_users` stays `true`, so an admin must always review and approve every account manually.
- **Can students or moderators see roll numbers?** No. Every endpoint checks `AdminConstraint` + `ensure_admin`, and the Review Queue serializer only adds `rj_college_verification` when `scope.is_admin?` is true.
