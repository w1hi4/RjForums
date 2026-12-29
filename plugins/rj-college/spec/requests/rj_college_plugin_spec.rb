# frozen_string_literal: true

require "rails_helper"

RSpec.describe "RJ College verification plugin", type: :request do
  fab!(:admin)
  fab!(:moderator)
  fab!(:regular_user) { Fabricate(:user) }

  before do
    admin # ensure forum already has an admin account
    SiteSetting.rj_college_enabled = true
    SiteSetting.rj_college_require_roll_number = true
    SiteSetting.rj_college_email_domain = "rjcollege.edu.in"
    SiteSetting.rj_college_max_failed_attempts = 3
    SiteSetting.rj_college_attempt_window_minutes = 15
    SiteSetting.must_approve_users = true
    SiteSetting.hide_email_address_taken = true
    SiteSetting.login_required = true
    RateLimiter.enable
    RateLimiter.clear_all_global!
    RjCollege::VerificationService.rate_limiter_for("127.0.0.1").clear!
  end

  def signup_user(email:, username:, roll_number:, password: "DummyPassword#12345")
    get "/session/hp.json"
    hp = response.parsed_body

    post "/u.json",
         params: {
           name: "Dummy Student",
           email: email,
           username: username,
           password: password,
           password_confirmation: hp["value"],
           challenge: hp["challenge"].reverse,
           rj_college_roll_number: roll_number,
         }
  end

  describe "admin CSV upload and access control" do
    let(:csv_path) { File.expand_path("../fixtures/dummy_students.csv", __dir__) }

    it "allows admin to upload a CSV of dummy roll numbers, courses, and emails" do
      sign_in(admin)

      post "/admin/plugins/rj-college/import.json",
           params: {
             file: fixture_file_upload(csv_path, "text/csv"),
           }

      expect(response.status).to eq(200)
      json = response.parsed_body
      expect(json["imported"]).to eq(4)
      expect(json["errors"]).to be_empty
      expect(RjCollege::RosterEntry.count).to eq(4)
    end

    it "blocks non-admin and anonymous users from viewing roll numbers or uploading CSV" do
      RjCollege::RosterEntry.create!(
        roll_number: "MSCIT001",
        course: "M.Sc. IT",
        email: "dummy001@rjcollege.edu.in",
      )

      # Anonymous
      get "/admin/plugins/rj-college/roster.json"
      expect(response.status).to eq(404)

      # Regular user
      sign_in(regular_user)
      get "/admin/plugins/rj-college/roster.json"
      expect(response.status).to eq(404)
      get "/admin/plugins/rj-college/verifications.json"
      expect(response.status).to eq(404)
      post "/admin/plugins/rj-college/import.json",
           params: {
             file: fixture_file_upload(csv_path, "text/csv"),
           }
      expect(response.status).to eq(404)

      # Moderator (non-admin)
      sign_in(moderator)
      get "/admin/plugins/rj-college/roster.json"
      expect(response.status).to eq(404)
    end

    it "supports CSV files containing only roll_number and course" do
      sign_in(admin)
      csv_text = "roll_number,course\nMSCIT099,M.Sc. IT\n"
      file = Tempfile.new(%w[roster .csv])
      file.write(csv_text)
      file.rewind

      post "/admin/plugins/rj-college/import.json",
           params: {
             file: Rack::Test::UploadedFile.new(file.path, "text/csv"),
           }

      expect(response.status).to eq(200)
      expect(response.parsed_body["imported"]).to eq(1)
      expect(RjCollege::RosterEntry.find_by(roll_number: "MSCIT099").email).to be_nil
    ensure
      file.close
      file.unlink
    end
  end

  describe "signup validation, privacy, and anti-enumeration" do
    before do
      RjCollege::RosterEntry.create!(
        roll_number: "MSCIT001",
        course: "M.Sc. IT",
        email: "dummy001@rjcollege.edu.in",
      )
    end

    it "requires a valid @rjcollege.edu.in email address" do
      signup_user(email: "someone@gmail.com", username: "badmail01", roll_number: "MSCIT001")

      expect(response.status).to eq(200)
      json = response.parsed_body
      expect(json["success"]).to eq(false)
      expect(json["message"]).to include("@rjcollege.edu.in")
      expect(User.find_by_email("someone@gmail.com")).to be_nil
    end

    it "allows email-only signup when rj_college_require_roll_number is false" do
      SiteSetting.rj_college_require_roll_number = false

      signup_user(
        email: "dummy001@rjcollege.edu.in",
        username: "emailonly01",
        roll_number: "",
      )

      expect(response.status).to eq(200)
      expect(response.parsed_body["success"]).to eq(true)

      user = User.find_by(username: "emailonly01")
      expect(user).to be_present
      expect(user.approved?).to eq(false)

      verification = RjCollege::Verification.find_by(user_id: user.id)
      expect(verification.status).to eq("matched_email")
      expect(verification.matched_course).to eq("M.Sc. IT")

      # Admin sees CSV roll number & match status; non-admins do not
      reviewable = ReviewableUser.find_by(target_id: user.id) || ReviewableUser.create_for(user)
      admin_json =
        ReviewableUserSerializer.new(reviewable, scope: Guardian.new(admin), root: false).as_json
      expect(admin_json[:rj_college_verification][:status]).to eq("matched_email")
      expect(admin_json[:rj_college_verification][:csv_roll_number]).to eq("MSCIT001")
      expect(admin_json[:rj_college_verification][:college_email]).to eq("dummy001@rjcollege.edu.in")
    end

    it "requires a roll number when rj_college_require_roll_number is true" do
      signup_user(email: "dummy001@rjcollege.edu.in", username: "noroll01", roll_number: "")

      expect(response.status).to eq(200)
      json = response.parsed_body
      expect(json["success"]).to eq(false)
      expect(json["message"]).to include("roll number")
    end

    it "does not reveal on signup whether an email or roll number is in the CSV" do
      signup_user(
        email: "dummy001@rjcollege.edu.in",
        username: "studentmatched",
        roll_number: "MSCIT001",
      )
      matched_json = response.parsed_body

      signup_user(
        email: "unknown@rjcollege.edu.in",
        username: "studentmissing",
        roll_number: "DOESNOTEXIST",
      )
      missing_json = response.parsed_body

      expect(matched_json["success"]).to eq(true)
      expect(missing_json["success"]).to eq(true)
      expect(matched_json["message"].gsub("dummy001@rjcollege.edu.in", "EMAIL")).to eq(
        missing_json["message"].gsub("unknown@rjcollege.edu.in", "EMAIL"),
      )
      expect(matched_json.keys).to eq(missing_json.keys)
      expect(matched_json.to_json).not_to include("MSCIT001")
      expect(matched_json.to_json).not_to include("matched")
    end

    it "never reveals whether an email is already registered via /u/check_email" do
      Fabricate(:user, email: "dummy001@rjcollege.edu.in")

      get "/u/check_email.json", params: { email: "dummy001@rjcollege.edu.in" }
      taken_response = response.parsed_body

      get "/u/check_email.json", params: { email: "fresh999@rjcollege.edu.in" }
      fresh_response = response.parsed_body

      expect(taken_response).to eq(fresh_response)
    end
  end

  describe "matching, uniqueness, rate limiting, and admin-only visibility" do
    before do
      RjCollege::RosterEntry.create!(
        roll_number: "MSCIT001",
        course: "M.Sc. IT",
        email: "dummy001@rjcollege.edu.in",
      )
    end

    it "never auto-approves a matching student and allows only one account per roll number" do
      signup_user(
        email: "dummy001@rjcollege.edu.in",
        username: "studentone",
        roll_number: "MSCIT001",
      )
      first_user = User.find_by(username: "studentone")
      expect(first_user).to be_present
      expect(first_user.approved?).to eq(false)

      first_verification = RjCollege::Verification.find_by(user_id: first_user.id)
      expect(first_verification.status).to eq("matched")
      expect(first_verification.matched_course).to eq("M.Sc. IT")

      # Second user tries to reuse MSCIT001
      signup_user(
        email: "other002@rjcollege.edu.in",
        username: "studenttwo",
        roll_number: "MSCIT001",
      )
      second_user = User.find_by(username: "studenttwo")
      expect(second_user).to be_present
      expect(second_user.approved?).to eq(false)

      second_verification = RjCollege::Verification.find_by(user_id: second_user.id)
      expect(second_verification.status).to eq("already_claimed")

      # Only the first user owns the roster entry
      entry = RjCollege::RosterEntry.find_by(roll_number: "MSCIT001")
      expect(entry.user_id).to eq(first_user.id)
    end

    it "releases a claimed roll number when a rejected/pending user is destroyed" do
      signup_user(
        email: "dummy001@rjcollege.edu.in",
        username: "studenttemp",
        roll_number: "MSCIT001",
      )
      temp_user = User.find_by(username: "studenttemp")
      expect(RjCollege::RosterEntry.find_by(roll_number: "MSCIT001").user_id).to eq(temp_user.id)

      UserDestroyer.new(admin).destroy(temp_user)

      expect(RjCollege::RosterEntry.find_by(roll_number: "MSCIT001").user_id).to be_nil
    end

    it "rate limits repeated wrong roll number attempts" do
      3.times do |i|
        signup_user(
          email: "wrong#{i}@rjcollege.edu.in",
          username: "wronguser#{i}",
          roll_number: "BADROLL#{i}",
        )
        expect(response.status).to eq(200)
      end

      # 4th attempt should be blocked with HTTP 429
      signup_user(
        email: "wrong99@rjcollege.edu.in",
        username: "wronguser99",
        roll_number: "BADROLL99",
      )
      expect(response.status).to eq(429)
    end

    it "exposes roll number and CSV match status only to admins in ReviewableUserSerializer" do
      signup_user(
        email: "dummy001@rjcollege.edu.in",
        username: "pendingstudent",
        roll_number: "MSCIT001",
      )
      pending_user = User.find_by(username: "pendingstudent")
      reviewable = ReviewableUser.find_by(target: pending_user) || ReviewableUser.create_for(pending_user)

      admin_json =
        ReviewableUserSerializer.new(reviewable, scope: Guardian.new(admin), root: false).as_json
      expect(admin_json[:rj_college_verification]).to be_present
      expect(admin_json[:rj_college_verification][:roll_number]).to eq("MSCIT001")
      expect(admin_json[:rj_college_verification][:college_email]).to eq("dummy001@rjcollege.edu.in")
      expect(admin_json[:rj_college_verification][:status]).to eq("matched")

      mod_json =
        ReviewableUserSerializer.new(reviewable, scope: Guardian.new(moderator), root: false).as_json
      expect(mod_json[:rj_college_verification]).to be_nil

      user_json =
        ReviewableUserSerializer.new(
          reviewable,
          scope: Guardian.new(regular_user),
          root: false,
        ).as_json
      expect(user_json[:rj_college_verification]).to be_nil
    end
  end

  describe "full flow: signup -> admin review -> approval -> first login" do
    it "completes the full student onboarding lifecycle" do
      RjCollege::RosterEntry.create!(
        roll_number: "MSCIT002",
        course: "M.Sc. IT",
        email: "dummy002@rjcollege.edu.in",
      )

      # 1. Student signs up with college email + roll number
      signup_user(
        email: "dummy002@rjcollege.edu.in",
        username: "fullflowstudent",
        roll_number: "MSCIT002",
        password: "StrongDummyPassword#123",
      )
      expect(response.status).to eq(200)
      expect(response.parsed_body["success"]).to eq(true)

      student = User.find_by(username: "fullflowstudent")
      expect(student).to be_present
      expect(student.approved?).to eq(false)

      # 2. Confirm the activation email link (same endpoint clicked from a real email)
      expect(student.active?).to eq(false)
      signup_token =
        EmailToken.create!(
          user_id: student.id,
          email: student.email,
          scope: EmailToken.scopes[:signup],
        )
      get "/session/hp.json"
      hp = response.parsed_body
      put "/u/activate-account/#{signup_token.token}.json",
          params: {
            password_confirmation: hp["value"],
            challenge: hp["challenge"].reverse,
          }
      expect(response.status).to eq(200)
      student.reload
      expect(student.active?).to eq(true)
      expect(student.approved?).to eq(false)

      # Unapproved student cannot log in yet
      post "/session.json",
           params: {
             login: "dummy002@rjcollege.edu.in",
             password: "StrongDummyPassword#123",
           }
      expect(response.parsed_body["error"]).to be_present

      # 3. Admin reviews the pending user and sees email + roll number + CSV match
      reviewable = ReviewableUser.find_by(target_id: student.id) || ReviewableUser.create_for(student)
      expect(reviewable).to be_present

      sign_in(admin)
      review_json =
        ReviewableUserSerializer.new(reviewable, scope: Guardian.new(admin), root: false).as_json
      expect(review_json[:rj_college_verification][:status]).to eq("matched")
      expect(review_json[:rj_college_verification][:college_email]).to eq("dummy002@rjcollege.edu.in")
      expect(review_json[:rj_college_verification][:roll_number]).to eq("MSCIT002")

      # 4. Admin approves the user
      reviewable.perform(admin, :approve_user)
      student.reload
      expect(student.approved?).to eq(true)

      # 5. Student signs out admin session and logs in for the first time
      delete "/session/#{admin.username}.json"
      post "/session.json",
           params: {
             login: "dummy002@rjcollege.edu.in",
             password: "StrongDummyPassword#123",
           }
      expect(response.status).to eq(200)
      expect(response.parsed_body["user"]["username"]).to eq("fullflowstudent")
    end
  end

  describe "restricting login links, codes, and password resets to @rjcollege.edu.in, admins, and approved/invited alumni" do
    let!(:outsider) { Fabricate(:user, email: "outsider@gmail.com", approved: false) }
    let!(:college_student) { Fabricate(:user, email: "college_student@rjcollege.edu.in") }
    let!(:gmail_admin) { Fabricate(:admin, email: "admin_owner@gmail.com") }
    let!(:approved_alumni) do
      Fabricate(:user, email: "alumni_grad@gmail.com", active: true, approved: true)
    end

    before do
      SiteSetting.enable_local_logins_via_email = true
    end

    it "blocks login codes for unapproved non-college emails and unknown strangers" do
      expect do
        post "/session/login-code.json", params: { email: "outsider@gmail.com" }
      end.not_to change { Jobs::CriticalUserEmail.jobs.size }
      expect(response.status).to eq(200)
      expect(response.parsed_body["error"]).to include("@rjcollege.edu.in")

      expect do
        post "/session/login-code.json", params: { email: "stranger@gmail.com" }
      end.not_to change { Jobs::CriticalUserEmail.jobs.size }
      expect(response.status).to eq(200)
      expect(response.parsed_body["error"]).to include("@rjcollege.edu.in")
    end

    it "allows login codes for @rjcollege.edu.in, admins, and approved alumni on Gmail" do
      [college_student.email, gmail_admin.email, approved_alumni.email].each do |email|
        post "/session/login-code.json", params: { email: email }
        expect(response.status).to eq(200)
        expect(response.parsed_body["error"]).to be_nil
      end
    end

    it "allows valid admin invites for alumni Gmail addresses and blocks invalid invite keys" do
      invite =
        Invite.create!(
          invited_by: admin,
          email: "invited_alumni@gmail.com",
          max_redemptions_allowed: 1,
          expires_at: 7.days.from_now,
        )

      post "/session/login-code.json",
           params: {
             email: "invited_alumni@gmail.com",
             invite_key: invite.invite_key,
           }
      expect(response.status).to eq(200)
      expect(response.parsed_body["error"]).to be_nil

      post "/session/login-code.json",
           params: {
             email: "invited_alumni@gmail.com",
             invite_key: "invalid-key-123",
           }
      expect(response.status).to eq(200)
      expect(response.parsed_body["error"]).to include("@rjcollege.edu.in")
    end

    it "does not send email login links to unapproved non-college accounts, but allows approved alumni" do
      expect do
        post "/u/email-login.json", params: { login: outsider.email }
      end.not_to change { Jobs::CriticalUserEmail.jobs.size }
      expect(response.status).to eq(200)
      expect(response.parsed_body["success"]).to eq("OK")

      expect do
        post "/u/email-login.json", params: { login: college_student.email }
      end.to change { Jobs::CriticalUserEmail.jobs.size }.by(1)

      expect do
        post "/u/email-login.json", params: { login: gmail_admin.email }
      end.to change { Jobs::CriticalUserEmail.jobs.size }.by(1)

      expect do
        post "/u/email-login.json", params: { login: approved_alumni.email }
      end.to change { Jobs::CriticalUserEmail.jobs.size }.by(1)
    end

    it "does not send password reset emails to unapproved non-college accounts, but allows admins and approved alumni" do
      total_email_jobs = -> do
        Jobs::CriticalUserEmail.jobs.size + Jobs::SendEmailLoginCode.jobs.size
      end

      expect do
        post "/session/forgot_password.json", params: { login: outsider.email }
      end.not_to change(&total_email_jobs)
      expect(response.status).to eq(200)
      expect(response.parsed_body["success"]).to eq("OK")

      expect do
        post "/session/forgot_password.json", params: { login: gmail_admin.email }
      end.to change(&total_email_jobs).by(1)

      expect do
        post "/session/forgot_password.json", params: { login: approved_alumni.email }
      end.to change(&total_email_jobs).by(1)
    end
  end
end
