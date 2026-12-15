# frozen_string_literal: true

require "test_helper"

module Admin
  module Forms
    class ResponsesControllerTest < ActionDispatch::IntegrationTest
      include Devise::Test::IntegrationHelpers
      include FormsFlag

      setup do
        @form = forms(:skills)
        @jane = respond("Jane", "2015", form_options(:hurdles), form_options(:hurdles_jan9))
        respond("Tom", "2016", form_options(:long_jump))
      end

      def respond(name, year, *options)
        answers = options.group_by(&:question).transform_keys { it.id.to_s }.transform_values { it.map(&:id) }
        @form.responses.build(email: "#{name.downcase}@example.com")
             .fill_in(athlete: { firstname: name, surname: "Murphy", birth_year: year }, answers:)
             .tap(&:save!)
      end

      test "staff see the responses and how many ticked each option" do
        sign_in users(:coach)

        get admin_form_responses_path(@form)

        assert_response :success
        assert_select "p", "2 responses"
        assert_select ".form-totals tr", /60m hurdles\s+1/
        assert_select ".form-totals tr", /Long jump\s+1/
        assert_select ".form-responses tbody tr", 2
        assert_select ".form-responses td", "60m hurdles"
        assert_select ".form-responses td", /U13/
      end

      test "the responses download as a spreadsheet" do
        sign_in users(:coach)

        get admin_form_responses_path(@form, format: :csv)

        rows = CSV.parse(response.body)
        assert_equal ["Sent", "Athlete", "Year of birth", "Age group", "Email", "Which sessions are you interested in?",
                      "Which Saturdays for hurdles?", "Phone number"], rows.first
        assert_equal ["Jane Murphy", "2015", "U13", "jane@example.com", "60m hurdles", "Saturday 9 January", ""],
                     rows.second.drop(1)
      end

      test "staff can delete a response" do
        sign_in users(:coach)

        delete admin_form_response_path(@form, @jane)

        assert_redirected_to admin_form_responses_path(@form)
        assert_not FormResponse.exists?(@jane.id)
        assert_not FormAnswer.exists?(form_response_id: @jane.id)
      end

      test "people who aren't staff can't see responses" do
        sign_in users(:bugs)

        get admin_form_responses_path(@form)
        assert_response :not_found

        delete admin_form_response_path(@form, @jane)
        assert_response :not_found
        assert FormResponse.exists?(@jane.id)
      end
    end
  end
end
