# frozen_string_literal: true

module ::RjCollege
  class RosterEntry < ::ActiveRecord::Base
    self.table_name = "rj_college_roster_entries"

    belongs_to :user, class_name: "::User", optional: true
    has_many :verifications,
             class_name: "::RjCollege::Verification",
             foreign_key: :roster_entry_id,
             dependent: :nullify

    before_validation :normalize_fields

    validates :roll_number, presence: true, uniqueness: { case_sensitive: false }
    validates :course, presence: true
    validates :user_id, uniqueness: true, allow_nil: true

    def self.normalize_roll_number(value)
      value.to_s.strip.upcase.gsub(/\s+/, "")
    end

    def self.normalize_email(value)
      cleaned = value.to_s.strip.downcase
      cleaned.empty? ? nil : cleaned
    end

    def claimed?
      user_id.present?
    end

    private

    def normalize_fields
      self.roll_number = self.class.normalize_roll_number(roll_number)
      self.course = course.to_s.strip
      self.email = self.class.normalize_email(email)
    end
  end
end
