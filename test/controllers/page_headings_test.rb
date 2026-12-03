# frozen_string_literal: true

require "test_helper"

# Every page has one h1, its main heading, in sentence case
class PageHeadingsTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test "public pages have one main heading" do
    event = Event.create!(title: "Connacht Juvenile Cross Country", start_time: Time.zone.local(2026, 11, 23, 11))

    {
      events_path => "Events",
      event_path(event) => "Connacht Juvenile Cross Country",
      posts_path => "News",
      training_times_path => "Training times",
      training_little_athletics_path => "Little Athletics",
      new_user_session_path => "Log in",
      new_user_registration_path => "Create an account",
      new_user_password_path => "Forgot your password?"
    }.each do |path, heading|
      get path

      assert_select "h1", { count: 1, text: heading }, "for #{path}"
    end
  end

  test "people's pages have their name as the main heading" do
    sign_in users(:bugs)

    get person_path(people(:bugsbunny))
    assert_select "h1", { count: 1, text: "Bugs Bunny" }

    get profile_path
    assert_select "h1", count: 1
  end
end
