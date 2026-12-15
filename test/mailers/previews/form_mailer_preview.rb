# frozen_string_literal: true

# Preview all emails at http://localhost:3000/rails/mailers/form_mailer
class FormMailerPreview < ActionMailer::Preview
  def confirmation
    FormMailer.with(response: FormResponse.last).confirmation
  end
end
