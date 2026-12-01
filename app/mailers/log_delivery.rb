# Action Mailer delivery method that only writes the email to the log.
# The library does not send real email; the payload must just be inspectable.
# Titles and names are user input, so newlines and control characters are neutralized
# to keep one email from forging extra log lines.
class LogDelivery
  def initialize(_settings = {}); end

  def deliver!(mail)
    Rails.logger.info(
      "Email to: #{clean(Array(mail.to).join(', '))}\n" \
      "From: #{clean(mail[:from]&.decoded)}\n" \
      "Subject: #{clean(mail.subject)}\n" \
      "Body:\n#{indent(mail.body.decoded)}"
    )
  end

  private

  def clean(text)
    text.to_s.gsub(/[[:cntrl:]]+/, " ").squish
  end

  def indent(text)
    text.to_s.gsub(/[^[:print:]\n]/, " ").lines.map { |line| "    #{line.chomp}" }.join("\n")
  end
end
