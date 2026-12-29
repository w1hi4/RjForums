# frozen_string_literal: true

module ::RjCollege
  module SessionControllerExtension
    def create_login_code
      if rj_college_enforce_domain_policy?
        email = params[:email].to_s.strip
        invite_ok =
          params[:invite_key].present? &&
            VerificationService.valid_invite_key?(params[:invite_key], email: email)

        unless invite_ok || VerificationService.allowed_for_login_link?(email)
          return render json: {
                          error:
                            I18n.t(
                              "rj_college.errors.invalid_email_domain",
                              domain: VerificationService.allowed_domain,
                            ),
                        }
        end
      end

      super
    end

    def forgot_password
      if rj_college_enforce_domain_policy?
        unless VerificationService.allowed_for_login_link?(params[:login])
          # Do not send reset emails to non-college non-admin addresses,
          # and keep response identical so attackers cannot probe accounts.
          return render json: success_json
        end
      end

      super
    end

    private

    def rj_college_enforce_domain_policy?
      return false unless SiteSetting.rj_college_enabled
      return false unless User.where(admin: true).where("id > 0").exists?
      true
    end
  end
end
