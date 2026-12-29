# frozen_string_literal: true

module ::RjCollege
  class AdminController < ::Admin::AdminController
    requires_plugin RjCollege::PLUGIN_NAME

    before_action :ensure_admin

    def index
      respond_to do |format|
        format.html { render "admin/plugins/index" }
        format.json { render_json_dump(roster: serialize_roster, verifications: serialize_verifications) }
      end
    end

    def roster
      render_json_dump(roster: serialize_roster)
    end

    def verifications
      render_json_dump(verifications: serialize_verifications)
    end

    def import
      file = params[:file]
      if file.blank?
        return render_json_error(I18n.t("rj_college.errors.csv_missing"), status: 400)
      end

      csv_content = file.respond_to?(:read) ? file.read : file.to_s
      result = CsvImporter.new(csv_content).call

      render_json_dump(
        imported: result.imported,
        updated: result.updated,
        skipped: result.skipped,
        errors: result.errors,
        roster: serialize_roster,
      )
    end

    def destroy_roster_entry
      entry = RosterEntry.find_by(id: params[:id])
      return render_json_error("Not found", status: 404) unless entry

      if entry.claimed?
        return render_json_error(I18n.t("rj_college.errors.entry_claimed"), status: 422)
      end

      entry.destroy!
      render json: success_json
    end

    private

    def serialize_roster
      RosterEntry
        .includes(:user)
        .order(:roll_number)
        .map do |entry|
          {
            id: entry.id,
            roll_number: entry.roll_number,
            course: entry.course,
            email: entry.email,
            claimed: entry.claimed?,
            claimed_at: entry.claimed_at,
            username: entry.user&.username,
            user_email: entry.user&.email,
            user_approved: entry.user&.approved?,
          }
        end
    end

    def serialize_verifications
      Verification
        .includes(:user)
        .order(created_at: :desc)
        .map do |v|
          {
            id: v.id,
            user_id: v.user_id,
            username: v.user&.username,
            entered_email: v.entered_email,
            entered_roll_number: v.entered_roll_number,
            status: v.status,
            matched_course: v.matched_course,
            expected_email: v.expected_email,
            user_approved: v.user&.approved?,
            created_at: v.created_at,
          }
        end
    end
  end
end
