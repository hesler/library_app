require "rails_helper"
require "fugit"

RSpec.describe "config/recurring.yml" do
  let(:entry) { YAML.load_file(Rails.root.join("config/recurring.yml")).dig("production", "due_reminders") }

  it "schedules DueRemindersJob daily at 8am in production" do
    expect(entry).to include("class" => "DueRemindersJob", "schedule" => "every day at 8am")
  end

  it "runs at 08:00 UTC" do
    cron = Fugit.parse(entry["schedule"])

    expect(cron.hours).to eq([ 8 ])
    expect(cron.minutes).to eq([ 0 ])
    expect(Rails.application.config.time_zone).to eq("UTC")
  end
end
