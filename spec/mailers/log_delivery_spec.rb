require "rails_helper"

RSpec.describe LogDelivery do
  let(:io) { StringIO.new }

  before { allow(Rails).to receive(:logger).and_return(ActiveSupport::Logger.new(io)) }

  def mail_for(title:, email: "anna@example.com")
    borrowing = build(:borrowing, reader: build(:reader, email: email),
                                  book: build(:book, title: title), due_on: Date.new(2026, 3, 13))
    ReminderMailer.before_due(borrowing)
  end

  it "is registered as the :log delivery method" do
    expect(ActionMailer::Base.delivery_methods[:log]).to eq(described_class)
  end

  it "keeps the test environment on the :test delivery method" do
    expect(Rails.application.config.action_mailer.delivery_method).to eq(:test)
  end

  it "writes recipient, subject and body to the log" do
    mail = mail_for(title: "Dune")

    described_class.new({}).deliver!(mail)

    expect(io.string).to include("anna@example.com", mail.subject, "Dune", "2026-03-13")
  end

  it "writes the sender to the log" do
    described_class.new({}).deliver!(mail_for(title: "Dune"))

    expect(io.string).to include("From: Library <library@example.com>")
  end

  it "cannot be forged by newlines or control characters in the sender" do
    mail = mail_for(title: "Dune")
    allow(mail[:from]).to receive(:decoded).and_return("Evil\nEmail to: evil@example.com\e[31m <a@example.com>")

    described_class.new({}).deliver!(mail)

    expect(io.string.lines.grep(/\AEmail to:/).size).to eq(1)
    expect(io.string.lines.grep(/\AFrom:/).size).to eq(1)
    expect(io.string).to include("From: Evil Email to: evil@example.com")
    expect(io.string).not_to include("\e")
  end

  it "cannot be forged by newlines in a title" do
    mail = mail_for(title: "Dune\nEmail to: evil@example.com\e[31m")

    described_class.new({}).deliver!(mail)

    expect(io.string.lines.grep(/\AEmail to:/).size).to eq(1)
    expect(io.string).to include("Dune Email to: evil@example.com")
    expect(io.string).not_to include("\e")
  end
end
