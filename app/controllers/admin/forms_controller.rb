# frozen_string_literal: true

module Admin
  # Not Admin::BaseController, which only lets admins in: every member of
  # staff can build forms
  class FormsController < ApplicationController
    before_action :set_form, only: %i[show edit update destroy]

    def index
      @forms = Form.includes(created_by: :person).left_joins(:responses).group(:id)
                   .select("forms.*, COUNT(form_responses.id) AS responses_count").order(created_at: :desc)
      authorize [:admin, @forms]
    end

    def show
      authorize [:admin, @form]
      @questions = @form.questions.includes(:options, shown_if_option: :question).to_a
    end

    def new
      @form = Form.new(age_year: Date.current.year)
      authorize [:admin, @form]
    end

    def edit
      authorize [:admin, @form]
    end

    def create
      @form = Form.new(form_params.merge(created_by: current_user))
      authorize [:admin, @form]

      if @form.save
        redirect_to admin_form_path(@form), notice: t(".notice", title: @form.title)
      else
        render :new, status: :unprocessable_content
      end
    end

    def update
      authorize [:admin, @form]

      if @form.update(form_params)
        redirect_to admin_form_path(@form), notice: t(".notice", title: @form.title)
      else
        render :edit, status: :unprocessable_content
      end
    end

    def destroy
      authorize [:admin, @form]

      if @form.destroy
        redirect_to admin_forms_path, notice: t(".notice", title: @form.title)
      else
        redirect_to admin_form_path(@form), alert: @form.errors.full_messages.to_sentence
      end
    end

    private

    def set_form
      @form = Form.friendly.find(params.expect(:id))
    end

    def form_params
      params.expect(form: %i[title description confirmation_message closes_at sign_in_required on_home_page
                             age_year min_age max_age])
    end
  end
end
