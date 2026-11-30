require "rails_helper"

RSpec.describe LogDelivery do
  it "writes recipient, subject and body to the log" do
    io = StringIO.new
    allow(Rails).to receive(:logger).and_return(ActiveSupport::Logger.new(io))
    borrowing = build(:borrowing, reader: build(:reader, email: "anna@example.com"),
                                  book: build(:book, title: "Dune"), due_on: Date.new(2026, 3, 13))
    mail = ReminderMailer.before_due(borrowing)

    described_class.new({}).deliver!(mail)

    expect(io.string).to include("anna@example.com", mail.subject, "Dune", "2026-03-13")
  end

  it "is the delivery method in development and production, and no SMTP is configured" do
    %w[development production].each do |env|
      config = File.read(Rails.root.join("config/environments/#{env}.rb"))
      expect(config).to match(/^\s*config\.action_mailer\.delivery_method = :log/)
      expect(config).not_to match(/^\s*config\.action_mailer\.smtp_settings/)
    end
    expect(ActionMailer::Base.delivery_methods).to include(log: LogDelivery)
    expect(Rails.application.config.action_mailer.delivery_method).to eq(:test)
  end
end
