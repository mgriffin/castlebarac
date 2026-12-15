# frozen_string_literal: true

module Admin
  module Forms
    class QuestionsController < BaseController
      before_action :set_question, only: %i[edit update destroy move]

      def new
        authorize [:admin, @form], :update?
        @question = @form.questions.build(kind: "single_choice")
        2.times { @question.options.build }
      end

      def edit
        authorize [:admin, @form], :update?
      end

      def create
        authorize [:admin, @form], :update?
        @question = @form.questions.build(question_params)

        if @question.save
          redirect_to admin_form_path(@form), notice: t(".notice")
        else
          render :new, status: :unprocessable_content
        end
      end

      def update
        authorize [:admin, @form], :update?

        if @question.update(question_params)
          redirect_to admin_form_path(@form), notice: t(".notice")
        else
          render :edit, status: :unprocessable_content
        end
      end

      def destroy
        authorize [:admin, @form], :update?

        if @question.destroy
          redirect_to admin_form_path(@form), notice: t(".notice")
        else
          redirect_to admin_form_path(@form), alert: @question.errors.full_messages.to_sentence
        end
      end

      # Up or down one place
      def move
        authorize [:admin, @form], :update?

        if @form.move_question(@question, params[:direction] == "up" ? -1 : 1)
          redirect_to admin_form_path(@form)
        else
          redirect_to admin_form_path(@form), alert: t(".not_moved")
        end
      end

      private

      def set_question
        @question = @form.questions.find(params.expect(:id))
      end

      def question_params
        params.expect(
          form_question: [
            :label, :kind, :help_text, :required, :shown_if_option_id,
            { options_attributes: [%i[id label min_age max_age _destroy]] }
          ]
        )
      end
    end
  end
end
