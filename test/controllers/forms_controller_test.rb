# frozen_string_literal: true

require "test_helper"

class FormsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  include FormsFlag

  setup do
    @form = forms(:skills)
  end

  def answers
    { form_questions(:skills_sessions).id.to_s => [form_options(:hurdles).id.to_s],
      form_questions(:skills_hurdles_dates).id.to_s => [form_options(:hurdles_jan16).id.to_s] }
  end

  test "guests can fill in an open form" do
    get form_path(@form)
    assert_response :success
    assert_select "h1", "January skills training"
    assert_select "form[data-controller=form-logic]"
    assert_select "fieldset[data-shown-if='#{form_options(:hurdles).id}']", 1
    assert_select "[data-min-age='11']", 1
    assert_select "#athlete_firstname"

    to_the_parent = ->(params) { params[:response].email == "parent@example.com" }
    assert_difference -> { @form.responses.count } do
      assert_enqueued_email_with FormMailer, :confirmation, params: to_the_parent do
        post form_responses_path(@form), params: { form_response: {
          email: "parent@example.com", athlete: { firstname: "Jane", surname: "Murphy", birth_year: "2015" }, answers:
        } }
      end
    end
    assert_redirected_to thanks_form_path(@form)

    follow_redirect!
    assert_select ".auth-note", /Thanks! We'll be in touch./
    assert_equal ["60m hurdles", "Saturday 16 January"], @form.responses.last.answers.map(&:value)
  end

  test "problems are shown with the answers kept" do
    post form_responses_path(@form), params: { form_response: {
      email: "parent@example.com", athlete: { firstname: "Jane", surname: "", birth_year: "2015" },
      answers: answers.except(form_questions(:skills_hurdles_dates).id.to_s)
    } }

    assert_response :unprocessable_content
    assert_select ".club-form__question--problem", 2
    assert_select ".club-form__problem", "Give the athlete's first name and surname"
    assert_select "#athlete_firstname[value=Jane]"
    assert_select "#option_#{form_options(:hurdles).id}[checked]"
  end

  test "signed-in parents pick their children" do
    sign_in users(:bugs)

    get form_path(@form)

    assert_select "#athlete_#{people(:ciara).id}"
    assert_select "#athlete_someone_else"
    assert_select "#form_response_email[value='bugs@acme.fake']"
  end

  test "forms that need a sign-in ask guests to log in" do
    @form.update!(sign_in_required: true)

    get form_path(@form)
    assert_select "a", "Log in"
    assert_select "form[data-controller=form-logic]", 0

    post form_responses_path(@form), params: { form_response: { email: "parent@example.com" } }
    assert_response :not_found
  end

  test "bots that fill in the hidden field are sent away without saving" do
    assert_no_difference -> { FormResponse.count } do
      post form_responses_path(@form), params: { website: "spam.example", form_response: { email: "bot@example.com" } }
    end
    assert_redirected_to thanks_form_path(@form)
  end

  test "only staff can see a form that isn't open, and nobody can send it" do
    get form_path(forms(:draft))
    assert_response :not_found

    sign_in users(:coach)
    get form_path(forms(:draft))
    assert_response :success
    assert_select ".alert-warning", /isn't open/

    post form_responses_path(forms(:draft)), params: { form_response: { email: "coach@acme.fake" } }
    assert_response :not_found
  end

  test "open forms can be shown on the home page" do
    get root_path
    assert_select ".card-title", { text: "January skills training", count: 0 }

    closes_at = 1.week.from_now.change(hour: 23, min: 59)
    @form.update!(on_home_page: true, closes_at:)
    get root_path
    assert_select ".card-title a[href='#{form_path(@form)}']", "January skills training"
    assert_select ".card-text", "Open until #{I18n.l(closes_at, format: :long)}."

    @form.close_responses
    get root_path
    assert_select ".card-title", { text: "January skills training", count: 0 }
  end

  test "there are no forms without the flag" do
    Flipper.disable("forms")

    get form_path(@form)
    assert_response :not_found
  end
end
