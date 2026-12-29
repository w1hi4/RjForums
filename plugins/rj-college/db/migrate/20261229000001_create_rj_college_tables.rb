# frozen_string_literal: true

class CreateRjCollegeTables < ActiveRecord::Migration[7.0]
  def change
    create_table :rj_college_roster_entries do |t|
      t.string :roll_number, null: false
      t.string :course, null: false
      t.string :email
      t.integer :user_id
      t.datetime :claimed_at
      t.timestamps
    end

    # Each roll number can only appear once in the roster
    add_index :rj_college_roster_entries, :roll_number, unique: true

    # One Discourse account can claim at most one roll number
    add_index :rj_college_roster_entries,
              :user_id,
              unique: true,
              where: "user_id IS NOT NULL",
              name: "index_rj_college_roster_entries_on_unique_user_id"

    create_table :rj_college_verifications do |t|
      t.integer :user_id, null: false
      t.string :entered_roll_number, null: false
      t.string :entered_email, null: false
      t.string :status, null: false
      t.string :matched_course
      t.string :expected_email
      t.references :roster_entry,
                   foreign_key: { to_table: :rj_college_roster_entries, on_delete: :nullify }
      t.timestamps
    end

    add_index :rj_college_verifications, :user_id, unique: true
    add_index :rj_college_verifications, :status
  end
end
