# frozen_string_literal: true

module Forms
  class ResponsesController < ApplicationController
    # Guests can send forms, so keep anyone from sending lots
    rate_limit to: 10, within: 10.minutes, only: :create

    def create
      @form = Form.includes(questions: :options).friendly.find(params.expect(:form_id))
      authorize @form, :respond?

      # Only bots fill in the hidden field. Let them think it worked.
      return redirect_to thanks_form_path(@form) if params[:website].present?

      @people = current_user&.self_and_children || []
      @response = @form.responses.build(user: current_user, email: response_params[:email])
      @response.fill_in(answers: response_params[:answers] || {}, athlete: response_params[:athlete] || {},
                        people: @people)

      if @response.save
        FormMailer.with(response: @response).confirmation.deliver_later
        redirect_to thanks_form_path(@form)
      else
        render "forms/show", status: :unprocessable_content
      end
    end

    private

    def response_params
      @response_params ||= params.fetch(:form_response, {}).permit(
        :email, athlete: %i[person_id firstname surname birth_year], answers: {}
      )
    end
  end
end
