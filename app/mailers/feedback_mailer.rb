class FeedbackMailer < ActionMailer::Base
  CONTACT_ADDRESS = "contact@apocrypharius.com"
  default from: "Apocrypharius <#{CONTACT_ADDRESS}>"

  # A message from the site's contact form, sent to the project's own mailbox.
  def feedback_email
    # The visitor's text is escaped (it used to be inserted into the email as raw HTML).
    @description = ERB::Util.html_escape(params[:description].to_s).gsub(/\r?\n/, "<br>").html_safe
    @email = params[:email].to_s.strip
    sent_at = Time.current.in_time_zone("America/New_York").strftime("%-d-%b-%Y %H:%M %Z")
    @subject = "Contact Form - #{@email} - #{sent_at}"
    # Replying in Gmail goes to the visitor rather than back to the project's own address.
    reply_to = @email if @email.match?(URI::MailTo::EMAIL_REGEXP)
    mail(to: CONTACT_ADDRESS, reply_to: reply_to, subject: @subject, template_path: 'mailers/templates', template_name: 'feedback')
  end
end
