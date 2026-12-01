# Register the log-only delivery method (see LogDelivery); selected in development and production.
Rails.application.config.to_prepare do
  ActionMailer::Base.add_delivery_method :log, LogDelivery
end
