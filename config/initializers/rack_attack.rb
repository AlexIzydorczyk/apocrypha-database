# Block suspicious requests for '/etc/password' or wordpress specific paths.
# After 3 blocked requests in 10 minutes, block all requests from that IP for 5 minutes.
#
# Claude looks for sign-in settings under /.well-known/ when it connects to /mcp, and all its users
# share a few addresses, so those paths don't count and a ban doesn't apply to /mcp.
mcp_discovery = %r{\A/\.well-known/(oauth-|openid-configuration|mcp)}

Rack::Attack.blocklist('fail2ban pentesters') do |req|
  next if req.path == "/mcp" || req.path.match?(mcp_discovery)

  # `filter` returns truthy value if request fails, or if it's from a previously banned IP
  # so the request is blocked
  Rack::Attack::Fail2Ban.filter("pentesters-#{req.ip}", maxretry: 3, findtime: 10.minutes, bantime: 20.minutes) do
    # The count for the IP is incremented if the return value is truthy
    CGI.unescape(req.query_string) =~ %r{/etc/passwd} ||
    req.path.include?('/etc/passwd') ||
    req.path.include?('wp-admin') ||
    req.path.include?('wp-login') ||
    req.path.include?('wp-content') ||
    req.path.include?('wp-includes') ||
    req.path.include?('_ignition') ||
    req.path.include?('.well-known') ||
    req.path.include?('phpunit') ||
    req.path.include?('dns-query') ||
    req.path.include?('api/v1/device/check') ||
    req.path.include?('wordpress') ||
    req.path.include?('/backup/') ||
    req.path.include?('503.php') ||
    req.path.include?('magento') ||
    req.path.include?('/.env') ||
    req.path.include?('/stream/') ||
    req.path.include?('phpinfo') ||
    req.path.include?('/_profiler/') ||
    req.path.include?('actuator') ||
    req.path.include?('wordpress') ||
    req.path.include?('/sitemap.xml') ||
    req.path.include?('/owa/auth/') ||
    req.path.include?('/webfig/')
  end
end

# The contact form sends an email to contact@apocrypharius.com; stop one visitor (IP) from
# sending more than 5 messages an hour.
Rack::Attack.throttle("contact form per IP", limit: 5, period: 1.hour) do |req|
  req.ip if req.post? && req.path == "/mailers/send_feedback"
end

# Database queries from Claude (/mcp). Generous, because everyone using claude.ai shares a few addresses;
# ResearchDatabase limits how much work the queries can do.
Rack::Attack.throttle("mcp per IP", limit: 300, period: 1.minute) do |req|
  req.ip if req.path == "/mcp"
end

# The email address typed into a Devise form (sign in, password reset, confirmation), or nil.
form_email = lambda do |req|
  user = req.params["user"]
  user["email"].to_s.downcase.strip.presence if user.is_a?(Hash)
end

# Sign-in: slow down password guessing. One visitor (IP) gets 10 tries per 5 minutes, and one
# account 10 tries an hour from anywhere. Successful sign-ins count too; nobody signs in that often.
Rack::Attack.throttle("sign-in per IP", limit: 10, period: 5.minutes) do |req|
  req.ip if req.post? && req.path == "/users/sign_in"
end

Rack::Attack.throttle("sign-in per account", limit: 10, period: 1.hour) do |req|
  form_email.call(req) if req.post? && req.path == "/users/sign_in"
end

# Password reset and confirmation emails: limited so the forms can't flood an inbox or our
# sending account. (Choosing the new password is a PUT and isn't limited.)
account_email_paths = %w[/users/password /users/confirmation]

Rack::Attack.throttle("account emails per IP", limit: 5, period: 1.hour) do |req|
  req.ip if req.post? && account_email_paths.include?(req.path)
end

Rack::Attack.throttle("account emails per address", limit: 3, period: 1.hour) do |req|
  form_email.call(req) if req.post? && account_email_paths.include?(req.path)
end

# A throttled request gets a plain "Too many attempts" page (public/429.html) instead of
# Rack::Attack's bare "Retry later".
throttled_page = File.read(Rails.root.join("public/429.html")).freeze

Rack::Attack.throttled_responder = lambda do |req|
  match = req.env["rack.attack.match_data"] || {}
  period = match[:period].to_i
  retry_after = period > 0 ? period - (match[:epoch_time].to_i % period) : 60
  [429, { "Content-Type" => "text/html; charset=utf-8", "Retry-After" => retry_after.to_s }, [throttled_page]]
end
