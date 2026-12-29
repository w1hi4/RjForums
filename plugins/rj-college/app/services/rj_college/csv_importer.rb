# frozen_string_literal: true

require "csv"

module ::RjCollege
  class CsvImporter
    Result = Struct.new(:imported, :updated, :skipped, :errors, keyword_init: true)

    def initialize(csv_content)
      @csv_content = csv_content.to_s.sub(/\A\xEF\xBB\xBF/, "")
    end

    def call
      imported = 0
      updated = 0
      skipped = 0
      errors = []

      rows = CSV.parse(@csv_content, headers: true)
      normalized_headers = rows.headers.compact.map { |h| h.strip.downcase }

      unless normalized_headers.include?("roll_number") && normalized_headers.include?("course")
        return Result.new(
          imported: 0,
          updated: 0,
          skipped: 0,
          errors: [I18n.t("rj_college.errors.csv_invalid_headers")],
        )
      end

      seen_in_file = {}

      ActiveRecord::Base.transaction do
        rows.each_with_index do |raw_row, idx|
          line_no = idx + 2
          row = {}
          raw_row.each do |k, v|
            next if k.nil?
            row[k.strip.downcase] = v.to_s.strip
          end

          roll_number = RosterEntry.normalize_roll_number(row["roll_number"])
          course = row["course"].to_s.strip
          email = RosterEntry.normalize_email(row["email"])

          if roll_number.blank? || course.blank?
            skipped += 1
            errors << "Line #{line_no}: missing roll_number or course."
            next
          end

          if email.present? && !email.match?(URI::MailTo::EMAIL_REGEXP)
            skipped += 1
            errors << "Line #{line_no}: invalid email format for #{roll_number}."
            next
          end

          if seen_in_file[roll_number]
            skipped += 1
            errors << "Line #{line_no}: duplicate roll_number #{roll_number} in CSV."
            next
          end
          seen_in_file[roll_number] = true

          entry = RosterEntry.find_or_initialize_by(roll_number: roll_number)
          is_new = entry.new_record?
          entry.course = course
          entry.email = email if normalized_headers.include?("email")

          if entry.save
            is_new ? imported += 1 : updated += 1
          else
            skipped += 1
            errors << "Line #{line_no}: #{entry.errors.full_messages.join(', ')}"
          end
        end
      end

      Result.new(imported: imported, updated: updated, skipped: skipped, errors: errors)
    rescue CSV::MalformedCSVError
      Result.new(
        imported: 0,
        updated: 0,
        skipped: 0,
        errors: [I18n.t("rj_college.errors.csv_parse_error")],
      )
    end
  end
end
