class MailersController < ApplicationController
  skip_before_action :authenticate_user!, only: [:send_feedback]
  skip_around_action :mark_data_changed # changes nothing the grids show

  # Messages sent sooner than this after the form was shown are treated as automated.
  MIN_SECONDS_TO_FILL = 3

  # The contact form. (Rack::Attack limits how often one visitor can send it.)
  def send_feedback
    description = params[:description].to_s
    email = params[:email].to_s.strip

    # Basic spam filter: likely bots get the normal "sent" message, but nothing is emailed.
    if (reason = spam_reason)
      Rails.logger.info("Contact form: dropped likely spam (#{reason}) from #{email.inspect}")
      flash[:notice] = "Email sent. You will hear from us soon." unless params[:no_flash]
      return redirect_back(fallback_location: root_path)
    end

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

  private

  def spam_reason
    return "hidden field filled in" if params[:referral_code].present?

    shown_at = Rails.application.message_verifier(:contact_form).verified(params[:form_shown_at].to_s)
    return "form not loaded from the site" unless shown_at.is_a?(Integer)
    return "sent #{Time.now.to_i - shown_at}s after the form was shown" if Time.now.to_i - shown_at < MIN_SECONDS_TO_FILL

    nil
  end
end
