# frozen_string_literal: true

class FormMailer < ApplicationMailer
  # A copy of what someone sent
  def confirmation
    @response = params[:response]
    @form = @response.form
    @questions = @form.questions.reject(&:athlete?)

    mail(to: @response.email, subject: t(".subject", title: @form.title))
  end
end
