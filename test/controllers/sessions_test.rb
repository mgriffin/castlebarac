# frozen_string_literal: true

require "test_helper"

class SessionsTest < ActionDispatch::IntegrationTest
  test "the log in page also invites people to register" do
    get new_user_session_path

    assert_response :success
    assert_select "title", "Castlebar A.C. - Log in"
    assert_select "form[action='#{user_session_path}'] input[type=submit][value='Log in']"
    assert_select "a[href='#{new_user_password_path}']", "Forgot your password?"
    assert_select "a[href='#{new_user_registration_path}']", "Create an account"
    assert_select ".auth-note", /doesn't make you a member of the club/
  end

  test "the register page asks for a name and links back to log in" do
    get new_user_registration_path

    assert_response :success
    assert_select "title", "Castlebar A.C. - Register"
    assert_select "label[for=user_username]", "Your name"
    assert_select "input[type=submit][value='Create account']"
    assert_select "a[href='#{new_user_session_path}']", "Log in"
    assert_select ".auth-note", /doesn't make you a member of the club/
  end

  test "a failed sign up shows the errors on the register page" do
    post user_registration_path, params: { user: {
      email: "newcomer@acme.fake", username: "", password: "carrots123", password_confirmation: "nope"
    } }

    assert_response :unprocessable_content
    assert_select "label[for=user_username].text-danger", "Username can't be blank"
    assert_select "label[for=user_password_confirmation].text-danger", /doesn't match/
  end
end
