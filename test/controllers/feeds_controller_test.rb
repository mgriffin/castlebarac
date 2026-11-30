# frozen_string_literal: true

require "test_helper"

class FeedsControllerTest < ActionDispatch::IntegrationTest
  test "the calendar lists events from the last year on" do
    soon = Event.create!(title: "Summer league", start_time: 1.week.from_now)
    recent = Event.create!(title: "Last month's race", start_time: 1.month.ago)
    Event.create!(title: "Long ago", start_time: 2.years.ago)

    get calendar_path

    assert_response :success
    assert_equal "text/calendar", response.media_type
    assert_equal [recent.title, soon.title], response.body.scan(/^SUMMARY:(.*)\r$/).flatten
    assert_includes response.body, "URL:#{event_url(soon)}\r\n"
  end

  test "the events page links to the calendar" do
    get events_path

    assert_select "a[href=?]", calendar_url(protocol: "webcal")
  end
end
