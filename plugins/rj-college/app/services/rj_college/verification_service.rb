# frozen_string_literal: true

module ::RjCollege
  class VerificationService
    RATE_LIMIT_KEY_PREFIX = "rj-college-failed-roll-"

    def self.allowed_domain
      SiteSetting.rj_college_email_domain.to_s.strip.downcase.sub(/\A@/, "")
    end

    def self.valid_college_email?(email)
      domain = allowed_domain
      return false if domain.blank?

      normalized = email.to_s.strip.downcase
      return false unless normalized.match?(/\A[^@\s]+@#{Regexp.escape(domain)}\z/)

      true
    end

    def self.developer_emails
      GlobalSetting.developer_emails.to_s.split(",").map { |e| e.strip.downcase }.reject(&:blank?)
    end

    def self.admin_email_allowed?(identifier)
      raw = identifier.to_s.strip
      return false if raw.blank?

      normalized = raw.downcase
      return true if developer_emails.include?(normalized)

      user = User.real.where(staged: false).find_by_username_or_email(raw)
      user.present? && user.admin?
    end

    def self.valid_invite_key?(invite_key, email: nil)
      key = invite_key.to_s.strip
      return false if key.blank?

      invite = Invite.find_by(invite_key: key)
      return false unless invite && !invite.expired? && invite.redeemable?

      if invite.email.present? && email.present?
        return false unless invite.email.strip.downcase == email.to_s.strip.downcase
      end

      true
    end

    # Allow login links / 6-digit codes / password resets for:
    # 1. Valid @rjcollege.edu.in college emails
    # 2. Admin / developer accounts
    # 3. Existing active + approved users (e.g., invited alumni or graduates who updated email to Gmail)
    # Strangers and unapproved non-college emails remain blocked.
    def self.allowed_for_login_link?(identifier)
      return true if valid_college_email?(identifier)
      return true if admin_email_allowed?(identifier)

      raw = identifier.to_s.strip
      return false if raw.blank?

      user = User.real.where(staged: false).find_by_username_or_email(raw)
      user.present? && user.active? && user.approved?
    end

    def self.rate_limiter_for(ip)
      RateLimiter.new(
        nil,
        "#{RATE_LIMIT_KEY_PREFIX}#{ip}",
        SiteSetting.rj_college_max_failed_attempts,
        SiteSetting.rj_college_attempt_window_minutes.minutes,
      )
    end

    def self.rate_limited?(ip)
      return false if ip.blank?
      !rate_limiter_for(ip).can_perform?
    end

    def self.record_failed_attempt!(ip)
      return if ip.blank?
      limiter = rate_limiter_for(ip)
      limiter.performed!(raise_error: false)
    end

    # Records the signup email (and optional roll number) & checks the CSV inside a transaction.
    # IMPORTANT:
    # - NEVER approves the user automatically (admin review is always required).
    # - Uses a row lock so one CSV record can only ever be claimed by ONE account.
    def self.record_signup!(user:, roll_number: nil, ip: nil)
      normalized_roll = RosterEntry.normalize_roll_number(roll_number)
      normalized_email = RosterEntry.normalize_email(user.email) || ""
      return nil if normalized_email.blank? && normalized_roll.blank?

      verification = nil
      failed_attempt = false

      ActiveRecord::Base.transaction do
        entry =
          if normalized_roll.present?
            RosterEntry.lock("FOR UPDATE").find_by(roll_number: normalized_roll)
          else
            RosterEntry.lock("FOR UPDATE").find_by(email: normalized_email)
          end

        if entry.nil?
          failed_attempt = true
          verification =
            Verification.create!(
              user_id: user.id,
              entered_roll_number: normalized_roll,
              entered_email: normalized_email,
              status: "not_found",
            )
        elsif entry.user_id.present? && entry.user_id != user.id
          failed_attempt = true
          verification =
            Verification.create!(
              user_id: user.id,
              entered_roll_number: normalized_roll,
              entered_email: normalized_email,
              status: "already_claimed",
              matched_course: entry.course,
              expected_email: entry.email,
              roster_entry_id: entry.id,
            )
        elsif normalized_roll.present? && entry.email.present? && entry.email != normalized_email
          failed_attempt = true
          verification =
            Verification.create!(
              user_id: user.id,
              entered_roll_number: normalized_roll,
              entered_email: normalized_email,
              status: "email_mismatch",
              matched_course: entry.course,
              expected_email: entry.email,
              roster_entry_id: entry.id,
            )
        else
          # Claim atomically so no second account can ever use this record
          entry.update!(user_id: user.id, claimed_at: Time.current)
          status =
            if normalized_roll.blank?
              "matched_email"
            elsif entry.email.present?
              "matched"
            else
              "matched_roll_only"
            end
          verification =
            Verification.create!(
              user_id: user.id,
              entered_roll_number: normalized_roll,
              entered_email: normalized_email,
              status: status,
              matched_course: entry.course,
              expected_email: entry.email,
              roster_entry_id: entry.id,
            )
        end
      end

      record_failed_attempt!(ip) if failed_attempt
      verification
    end

    # When a user is rejected/deleted by an admin, free their roll number
    # so the real student can register again later.
    def self.release_for_user!(user)
      return unless user

      ActiveRecord::Base.transaction do
        RosterEntry.where(user_id: user.id).update_all(user_id: nil, claimed_at: nil)
        Verification.where(user_id: user.id).destroy_all
      end
    end

    # Payload serialized ONLY for admins in the Review Queue
    def self.admin_summary_for(user, verification)
      return nil unless user

      email = user.email.to_s.strip.downcase
      {
        college_email: email,
        email_domain_valid: valid_college_email?(email),
        roll_number: verification&.entered_roll_number.presence,
        csv_roll_number: verification&.roster_entry&.roll_number,
        status: verification&.status || "not_provided",
        course: verification&.matched_course,
        expected_email: verification&.expected_email,
        user_approved: user.approved?,
      }
    end
  end
end
