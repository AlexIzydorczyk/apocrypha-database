require "base64"
require "json"
require "net/http"
require "openssl"

# ActionMailer delivery method that sends through the Gmail API over HTTPS, as a Google
# Workspace user (contact@apocrypharius.com), using a Google service account with
# domain-wide delegation for the gmail.send scope.
#
# Why not SMTP: DigitalOcean blocks outgoing mail ports (25/465/587) on droplets, so
# smtp.gmail.com is unreachable from the server. HTTPS is not blocked.
#
# Settings (see config/initializers/gmail_api_delivery.rb):
#   key_file: path to the service account's JSON key
#   user:     the Workspace mailbox to send as
#
# Note: like SMTP via Gmail, the From address must be that user (or one of its aliases).
# Bcc recipients are not supported (Mail leaves the Bcc header out of the encoded message).
class GmailApiDelivery
  class Error < StandardError; end

  SCOPE = "https://www.googleapis.com/auth/gmail.send".freeze
  TOKEN_URL = URI("https://oauth2.googleapis.com/token").freeze
  SEND_URL = URI("https://gmail.googleapis.com/upload/gmail/v1/users/me/messages/send?uploadType=media").freeze

  # Access tokens last an hour; each app process reuses one until shortly before it expires.
  @token_cache = {}
  @token_lock = Mutex.new
  class << self
    attr_reader :token_cache, :token_lock
  end

  attr_accessor :settings

  def initialize(settings)
    @settings = settings
  end

  def deliver!(mail)
    response = https_post(SEND_URL, mail.encoded,
                          "Content-Type" => "message/rfc822",
                          "Authorization" => "Bearer #{access_token}")
    unless response.is_a?(Net::HTTPSuccess)
      raise Error, "Gmail API send failed (HTTP #{response.code}): #{response.body.to_s[0, 500]}"
    end
    response
  end

  private

  def access_token
    cache_key = [key_file, user]
    self.class.token_lock.synchronize do
      token, expires_at = self.class.token_cache[cache_key]
      if token.nil? || Time.now >= expires_at
        token, lifetime = fetch_access_token
        expires_at = Time.now + lifetime - 300
        self.class.token_cache[cache_key] = [token, expires_at]
      end
      token
    end
  end

  # OAuth 2.0 for service accounts: a JWT signed with the account's key, asking for a token
  # that acts as `user` (https://developers.google.com/identity/protocols/oauth2/service-account).
  def fetch_access_token
    key = JSON.parse(File.read(key_file))
    now = Time.now.to_i
    header = { alg: "RS256", typ: "JWT" }
    claims = { iss: key.fetch("client_email"), sub: user, scope: SCOPE,
               aud: TOKEN_URL.to_s, iat: now, exp: now + 3600 }
    signing_input = [header, claims].map { |part| base64url(part.to_json) }.join(".")
    signature = OpenSSL::PKey::RSA.new(key.fetch("private_key")).sign(OpenSSL::Digest::SHA256.new, signing_input)
    assertion = "#{signing_input}.#{base64url(signature)}"

    response = https_post(TOKEN_URL,
                          URI.encode_www_form(grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer", assertion: assertion),
                          "Content-Type" => "application/x-www-form-urlencoded")
    unless response.is_a?(Net::HTTPSuccess)
      raise Error, "Google token request failed (HTTP #{response.code}): #{response.body.to_s[0, 500]}"
    end
    body = JSON.parse(response.body)
    [body.fetch("access_token"), body.fetch("expires_in", 3600).to_i]
  end

  def https_post(uri, body, headers)
    Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 10, read_timeout: 30) do |http|
      request = Net::HTTP::Post.new(uri)
      headers.each { |name, value| request[name] = value }
      request.body = body
      http.request(request)
    end
  end

  def base64url(data)
    Base64.urlsafe_encode64(data, padding: false)
  end

  def key_file
    settings.fetch(:key_file).to_s
  end

  def user
    settings.fetch(:user)
  end
end
