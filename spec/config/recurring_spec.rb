require "rails_helper"

RSpec.describe "config/recurring.yml" do
  it "schedules DueRemindersJob daily at 8am in production" do
    config = YAML.load_file(Rails.root.join("config/recurring.yml"))
    entry = config.dig("production", "due_reminders")
    expect(entry).to include("class" => "DueRemindersJob", "schedule" => "every day at 8am")
  end
end
