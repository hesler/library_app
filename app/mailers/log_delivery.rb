# Action Mailer delivery method that only writes the email to the log.
# The library does not send real email; the payload must just be inspectable.
class LogDelivery
  def initialize(_settings = {}); end

  def deliver!(mail)
    Rails.logger.info(
      "Email to: #{Array(mail.to).join(', ')}\nSubject: #{mail.subject}\n\n#{mail.body.decoded}"
    )
  end
end
