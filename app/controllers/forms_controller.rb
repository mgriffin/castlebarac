# frozen_string_literal: true

class FormsController < ApplicationController
  before_action :set_form

  def show
    authorize @form
    @response = @form.responses.build(email: current_user&.email)
    @people = current_user&.self_and_children || []
  end

  def thanks
    authorize @form
  end

  private

  def set_form
    @form = Form.includes(questions: :options).friendly.find(params.expect(:id))
  end
end
