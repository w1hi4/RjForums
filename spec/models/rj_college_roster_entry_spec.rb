# frozen_string_literal: true

require "rails_helper"

RSpec.describe RjCollege::RosterEntry do
  it "normalizes roll_number and email before validation" do
    entry =
      described_class.create!(
        roll_number: "  mscit 001 ",
        course: " M.Sc. IT ",
        email: " Dummy001@RJCollege.EDU.IN ",
      )

    expect(entry.roll_number).to eq("MSCIT001")
    expect(entry.course).to eq("M.Sc. IT")
    expect(entry.email).to eq("dummy001@rjcollege.edu.in")
  end

  it "prevents duplicate roll numbers" do
    described_class.create!(
      roll_number: "MSCIT001",
      course: "M.Sc. IT",
      email: "dummy001@rjcollege.edu.in",
    )

    duplicate =
      described_class.new(
        roll_number: "mscit001",
        course: "M.Sc. IT",
        email: "dummy002@rjcollege.edu.in",
      )

    expect(duplicate).not_to be_valid
  end

  it "prevents one user from claiming more than one roll number" do
    user = Fabricate(:user)
    described_class.create!(
      roll_number: "MSCIT001",
      course: "M.Sc. IT",
      email: "dummy001@rjcollege.edu.in",
      user_id: user.id,
    )

    second =
      described_class.new(
        roll_number: "MSCIT002",
        course: "M.Sc. IT",
        email: "dummy002@rjcollege.edu.in",
        user_id: user.id,
      )

    expect(second).not_to be_valid
  end
end
