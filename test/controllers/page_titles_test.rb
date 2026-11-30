# frozen_string_literal: true

require "test_helper"

# Shared links show the page title, so the pages people share should have their own
class PageTitlesTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test "public pages are titled after what they show" do
    event = Event.create!(title: "Connacht Juvenile Cross Country", start_time: Time.zone.local(2026, 11, 23, 11))

    {
      event_path(event) => "Connacht Juvenile Cross Country",
      training_times_path => "Training times",
      training_little_athletics_path => "Little Athletics"
    }.each do |path, title|
      get path

      assert_select "title", "Castlebar A.C. - #{title}", "for #{path}"
    end
  end

  test "a person's page is titled with their name" do
    sign_in users(:gabby)

    get person_path(people(:bugsbunny))

    assert_select "title", "Castlebar A.C. - Bugs Bunny"
  end
end
