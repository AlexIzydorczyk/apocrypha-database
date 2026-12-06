class MailersController < ApplicationController
  skip_before_action :authenticate_user!, only: [:send_feedback]

  # The contact form. (Rack::Attack limits how often one visitor can send it.)
  def send_feedback
    description = params[:description].to_s
    email = params[:email].to_s.strip

    if description.blank? || email.blank?
      flash[:alert] = "Please enter your email address and a message."
      return redirect_back(fallback_location: contact_path)
    end

    begin
      FeedbackMailer.with(description: description, email: email).feedback_email.deliver_now
    rescue StandardError => e
      Rails.logger.error("Contact form email failed: #{e.class}: #{e.message}")
      flash[:alert] = "Sorry, your message could not be sent. Please email contact@apocrypharius.com directly."
      return redirect_back(fallback_location: contact_path)
    end

    unless params[:no_flash]
      flash[:notice] = "Email sent. You will hear from us soon."
      redirect_back(fallback_location: root_path)
    end
  end
end
