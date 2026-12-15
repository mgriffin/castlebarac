# frozen_string_literal: true

require "test_helper"

module Admin
  class FormsControllerTest < ActionDispatch::IntegrationTest
    include Devise::Test::IntegrationHelpers
    include FormsFlag

    setup do
      @form = forms(:skills)
    end

    test "coaches can build a form" do
      sign_in users(:coach)

      post admin_forms_path, params: { form: { title: "Club trip", age_year: 2027, min_age: 9 } }
      form = Form.find_by!(title: "Club trip")
      assert_redirected_to admin_form_path(form)
      assert_equal users(:coach), form.created_by

      post admin_form_questions_path(form), params: { form_question: {
        label: "Which day?", kind: "single_choice", required: "1",
        options_attributes: { "0" => { label: "Saturday" }, "1" => { label: "Sunday", min_age: 11 } }
      } }
      assert_redirected_to admin_form_path(form)

      question = form.questions.sole
      assert question.required?
      assert_equal [nil, 11], question.options.map(&:min_age)

      post admin_form_opening_path(form)
      assert form.reload.responses_open?
    end

    test "committee members see the list of forms and a form's questions" do
      sign_in users(:secretary)
      make_committee_member(users(:secretary))

      get admin_forms_path
      assert_response :success
      assert_select "td a", "January skills training"

      get admin_form_path(@form)
      assert_response :success
      assert_select ".list-group-item", 4
      assert_select ".list-group-item", /only if “60m hurdles” was ticked/
      assert_select ".badge", "U12 and up"
    end

    test "a question can depend on an option of an earlier question" do
      sign_in users(:coach)

      post admin_form_questions_path(@form), params: { form_question: {
        label: "Which hurdles height?", kind: "short_text", shown_if_option_id: form_options(:hurdles).id
      } }

      assert_equal form_options(:hurdles), @form.questions.reload.last.shown_if_option
    end

    test "a bad question is shown again with what's wrong" do
      sign_in users(:coach)

      post admin_form_questions_path(@form), params: { form_question: { label: "Size?", kind: "single_choice" } }

      assert_response :unprocessable_content
      assert_select ".alert-danger", /Options need at least one choice/
    end

    test "questions can be edited, moved and removed" do
      sign_in users(:coach)
      phone = form_questions(:skills_phone)

      patch admin_form_question_path(@form, phone), params: { form_question: { label: "Parent's phone" } }
      assert_equal "Parent's phone", phone.reload.label

      patch move_admin_form_question_path(@form, form_questions(:skills_sessions), direction: "down")
      assert_equal "That would ask a question before the one it depends on", flash[:alert]

      patch move_admin_form_question_path(@form, phone, direction: "up")
      assert_equal 2, phone.reload.position

      delete admin_form_question_path(@form, phone)
      assert_not FormQuestion.exists?(phone.id)
    end

    test "staff can copy a form to start a new one" do
      sign_in users(:coach)

      assert_difference -> { Form.count } do
        post admin_form_copy_path(@form)
      end

      copy = Form.order(:id).last
      assert_redirected_to edit_admin_form_path(copy)
      assert_equal 4, copy.questions.count
    end

    test "forms can be closed and deleted" do
      sign_in users(:coach)

      delete admin_form_opening_path(@form)
      assert @form.reload.responses_closed?

      delete admin_form_path(@form)
      assert_redirected_to admin_forms_path
      assert_not Form.exists?(@form.id)
    end

    test "people who aren't staff can't see forms" do
      sign_in users(:bugs)

      get admin_forms_path
      assert_response :not_found

      post admin_forms_path, params: { form: { title: "Sneaky" } }
      assert_response :not_found
      assert_not Form.exists?(title: "Sneaky")
    end

    test "there are no form pages without the flag" do
      Flipper.disable("forms")
      sign_in users(:coach)

      get admin_forms_path
      assert_response :not_found
    end
  end
end
