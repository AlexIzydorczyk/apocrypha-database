# Email is sent through the Gmail API as contact@apocrypharius.com (see lib/gmail_api_delivery.rb).
# The service account key lives on the server in shared/config/google-service-account.json
# (linked into each release by Capistrano) and is never committed.
require Rails.root.join("lib/gmail_api_delivery").to_s

ActionMailer::Base.add_delivery_method :gmail_api, GmailApiDelivery,
  key_file: ENV.fetch("GOOGLE_SERVICE_ACCOUNT_FILE") { Rails.root.join("config/google-service-account.json").to_s },
  user: "contact@apocrypharius.com"
