# frozen_string_literal: true

require "csv"

module Admin
  module Forms
    # What people sent, with counts for each option, and as a spreadsheet
    class ResponsesController < BaseController
      def index
        authorize [:admin, @form], :responses?

        @responses = @form.responses.includes(:answers, :person).order(:created_at).load
        @athlete_question, @questions = @form.questions.includes(:options).partition(&:athlete?)
        @athlete_question = @athlete_question.first

        respond_to do |format|
          format.html { @option_counts = @form.option_counts }
          format.csv do
            send_data to_csv, filename: "#{@form.slug}-responses.csv", type: "text/csv"
          end
        end
      end

      def destroy
        authorize [:admin, @form], :destroy_response?

        response = @form.responses.find(params.expect(:id))
        response.destroy!
        redirect_to admin_form_responses_path(@form), notice: t(".notice", email: response.email)
      end

      private

      def to_csv
        CSV.generate do |csv|
          athlete = @athlete_question ? ["Athlete", "Year of birth", "Age group"] : []
          csv << ["Sent", *athlete, "Email", *@questions.map(&:label)]
          @responses.each do |response|
            if athlete.any?
              athlete_cells = [response.athlete_name, response.athlete_birth_year, response.athlete_age_group]
            end
            csv << [l(response.created_at, format: :short), *athlete_cells, response.email,
                    *@questions.map { response.answer_text(it) }]
          end
        end
      end
    end
  end
end
