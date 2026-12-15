# frozen_string_literal: true

module Admin
  module Forms
    # Opening and closing a form to responses
    class OpeningsController < BaseController
      def create
        authorize [:admin, @form], :open_responses?

        if @form.open_responses
          redirect_to admin_form_path(@form), notice: t(".notice")
        else
          redirect_to admin_form_path(@form), alert: @form.errors.full_messages.to_sentence
        end
      end

      def destroy
        authorize [:admin, @form], :close_responses?

        @form.close_responses
        redirect_to admin_form_path(@form), notice: t(".notice")
      end
    end
  end
end
