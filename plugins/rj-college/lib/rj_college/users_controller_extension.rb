# frozen_string_literal: true

module ::RjCollege
  module UsersControllerExtension
    def create
      if rj_college_enforce_signup_checks?
        domain = VerificationService.allowed_domain

        if VerificationService.rate_limited?(request.remote_ip)
          return render json: {
                          success: false,
                          message: I18n.t("rj_college.errors.too_many_attempts"),
                        },
                        status: :too_many_requests
        end

        unless VerificationService.valid_college_email?(params[:email])
          return render json: {
                          success: false,
                          message: I18n.t("rj_college.errors.invalid_email_domain", domain: domain),
                        }
        end

        roll_number = RosterEntry.normalize_roll_number(params[:rj_college_roll_number])
        if SiteSetting.rj_college_require_roll_number && roll_number.blank?
          return render json: {
                          success: false,
                          message: I18n.t("rj_college.errors.roll_number_required"),
                        }
        end

        @rj_college_pending_roll_number = roll_number
      end

      super
    end

    def email_login
      if rj_college_enforce_signup_checks?
        unless VerificationService.allowed_for_login_link?(params[:login])
          # Return the same success payload without enqueueing any email
          # so outsiders neither receive login links nor learn whether an account exists.
          return render json: success_json
        end
      end

      super
    end

    def finish_registration(user, authentication, activation, associations)
      if rj_college_enforce_signup_checks?
        # Record verification against the CSV (by roll number + email, or email-only).
        # NEVER approves the user automatically; admin review is always required.
        VerificationService.record_signup!(
          user: user,
          roll_number: @rj_college_pending_roll_number,
          ip: request.remote_ip,
        )
      end

      super
    end

    private

    def rj_college_enforce_signup_checks?
      return false unless SiteSetting.rj_college_enabled
      return false if current_user&.admin? && is_api?
      # Allow first-time Discourse setup wizard to create the initial admin account
      return false unless User.where(admin: true).where("id > 0").exists?
      true
    end
  end
end
