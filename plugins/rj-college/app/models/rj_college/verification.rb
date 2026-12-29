# frozen_string_literal: true

module ::RjCollege
  class Verification < ::ActiveRecord::Base
    self.table_name = "rj_college_verifications"

    STATUSES = %w[
      matched
      matched_email
      matched_roll_only
      email_mismatch
      already_claimed
      not_found
    ].freeze

    belongs_to :user, class_name: "::User"
    belongs_to :roster_entry, class_name: "::RjCollege::RosterEntry", optional: true

    validates :user_id, presence: true, uniqueness: true
    validates :entered_email, presence: true
    validates :status, presence: true, inclusion: { in: STATUSES }

    def matched?
      %w[matched matched_email matched_roll_only].include?(status)
    end
  end
end
