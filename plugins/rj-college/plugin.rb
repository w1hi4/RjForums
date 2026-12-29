# frozen_string_literal: true

# name: rj-college
# about: College student verification plugin (CSV roll-number & @rjcollege.edu.in check) for Ashnora
# version: 0.1.0
# authors: M.Sc. IT Final Project
# url: https://github.com/w1hi4/RjForums
# required_version: 2.7.0

enabled_site_setting :rj_college_enabled

register_asset "stylesheets/rj-college.scss"
register_asset "stylesheets/rj-college-theme.scss"

register_svg_icon "id-card"
register_svg_icon "upload"
register_svg_icon "trash-can"
register_svg_icon "check"
register_svg_icon "triangle-exclamation"
register_svg_icon "circle-xmark"

add_admin_route "rj_college.admin.title", "rj-college", use_new_show_route: true

module ::RjCollege
  PLUGIN_NAME = "rj-college"
end

require_relative "lib/rj_college/engine"

after_initialize do
  require_relative "lib/rj_college/users_controller_extension"
  require_relative "lib/rj_college/session_controller_extension"

  # Extend controllers and override setup view without editing Discourse core files
  reloadable_patch do
    ::UsersController.prepend(::RjCollege::UsersControllerExtension)
    ::SessionController.prepend(::RjCollege::SessionControllerExtension)
    ::FinishInstallationController.prepend_view_path(
      File.expand_path("app/views", __dir__),
    )
  end

  # Expose roll number & CSV match details to ADMINS ONLY in the Review Queue
  add_to_serializer(
    :reviewable_user,
    :rj_college_verification,
    include_condition: -> { scope.is_admin? && object.target.present? },
  ) do
    verification = ::RjCollege::Verification.find_by(user_id: object.target.id)
    ::RjCollege::VerificationService.admin_summary_for(object.target, verification)
  end

  # When a pending/rejected/deleted user is destroyed, release their claimed roll number
  DiscourseEvent.on(:user_destroyed) do |user|
    ::RjCollege::VerificationService.release_for_user!(user)
  end

  # Ensure Discourse hides whether an email is already registered on signup
  # (only applied when the plugin is enabled)
  if SiteSetting.rj_college_enabled && !SiteSetting.hide_email_address_taken
    SiteSetting.hide_email_address_taken = true
  end
end
