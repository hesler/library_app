require "rails_helper"
require "fugit"

RSpec.describe "config/recurring.yml" do
  let(:entry) { YAML.load_file(Rails.root.join("config/recurring.yml")).dig("production", "due_reminders") }
  let(:cron) { Fugit.parse(entry["schedule"]) }

  it "defines the due_reminders entry for production" do
    expect(entry).to be_a(Hash)
  end

  it "names a job class that exists" do
    expect(entry["class"].safe_constantize).to eq(DueRemindersJob)
  end

  it "is a cron with an explicit UTC zone" do
    expect(cron).to be_a(Fugit::Cron)
    expect(cron.zone).to eq("UTC")
  end

  it "runs at 08:00 UTC the same day when checked before 08:00" do
    from = Time.utc(2026, 3, 13, 7, 59)

    expect(cron.next_time(from).to_utc_time).to eq(Time.utc(2026, 3, 13, 8, 0))
  end

  it "runs at 08:00 UTC the next day when checked just after 08:00" do
    from = Time.utc(2026, 3, 13, 8, 0, 1)

    expect(cron.next_time(from).to_utc_time).to eq(Time.utc(2026, 3, 14, 8, 0))
  end
end
