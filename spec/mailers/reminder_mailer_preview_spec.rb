require "rails_helper"

RSpec.describe ReminderMailerPreview do
  it "is registered with Action Mailer previews" do
    expect(ActionMailer::Preview.all).to include(described_class)
  end

  it "previews the before-due reminder" do
    mail = described_class.new.before_due

    expect(mail.to).to eq([ "anna@example.com" ])
    expect(mail.subject).to include("Dune", "is due on")
    expect(mail.body.decoded).to include("Dune")
  end

  it "previews the due-today reminder" do
    mail = described_class.new.due

    expect(mail.to).to eq([ "anna@example.com" ])
    expect(mail.subject).to eq("\"Dune\" is due today")
    expect(mail.body.decoded).to include("Dune")
  end
end
