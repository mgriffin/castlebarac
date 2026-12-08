# frozen_string_literal: true

require "test_helper"

# Errors are shown the way production shows them: with the site's own pages,
# not the detailed ones from development.
class ErrorsTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @env_config = Rails.application.env_config.slice("action_dispatch.show_exceptions",
                                                     "action_dispatch.show_detailed_exceptions")
    Rails.application.env_config["action_dispatch.show_exceptions"] = :all
    Rails.application.env_config["action_dispatch.show_detailed_exceptions"] = false
  end

  teardown do
    Rails.application.env_config.merge!(@env_config)
  end

  test "a missing page says so in the site's layout" do
    get "/no-such-page"

    assert_response :not_found
    assert_select "title", "Castlebar A.C. - Page not found"
    assert_select "h1", "Page not found"
    assert_select ".error-page__links a[href=?]", root_path
  end

  test "a page someone isn't allowed to see is not found" do
    get time_trials_path

    assert_response :not_found
    assert_select "h1", "Page not found"
  end

  test "a bad request gets the error page" do
    EventsController.any_instance.stubs(:index).raises(ActionController::BadRequest)

    get events_path

    assert_response :bad_request
    assert_select "h1", "Something went wrong"
    assert_select ".error-page__code", "400"
  end

  test "a server error shows admins what broke and no one else" do
    EventsController.any_instance.stubs(:index).raises(StandardError, "the track is flooded")

    get events_path

    assert_response :internal_server_error
    assert_select "h1", "Something went wrong"
    assert_no_match(/the track is flooded/, response.body)

    sign_in users(:admin)
    get events_path

    assert_select "h2", "the track is flooded"
  end

  test "falls back to the static page if the layout breaks too" do
    FlashComponent.stubs(:new).raises(StandardError, "database is down")

    get "/no-such-page"

    assert_response :not_found
    assert_match(/We're sorry, but something went wrong/, response.body)
  end

  test "anything but a web page gets just the status" do
    get "/no-such-page.json"

    assert_response :not_found
    assert_empty response.body
  end
end
