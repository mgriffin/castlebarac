# frozen_string_literal: true

require "test_helper"

class EventsPagesTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test "lists events coming up and past events by month, each with a date tile" do
    coming = Event.create!(title: "Connacht Juvenile Cross Country", start_time: 1.month.from_now.change(hour: 11))
    past = Event.create!(title: "Mayo Cross Country", start_time: 2.months.ago.change(hour: 0))

    get events_path

    sections = css_select(".events-section").map { it.text.strip }
    assert_equal ["Coming up", "Past events"], sections
    assert_select "a.dated-item[href=?]", event_path(coming) do
      assert_select ".date-tile__day", coming.start_time.day.to_s
      assert_select ".dated-item__title", coming.title
      assert_select ".dated-item__text", coming.start_time.strftime("%A, 11:00am")
    end
    assert_select "a.dated-item[href=?] .dated-item__text", event_path(past), past.start_time.strftime("%A")
    assert_select ".month-group__count", /1 event/
  end

  test "without the events-panel flag, events coming up have no panel or countdown" do
    Event.create!(title: "Club handicap", start_time: 3.days.from_now)

    get events_path

    assert_select ".events-upcoming", count: 0
    assert_select ".events-past", count: 0
    assert_select ".event-tag--countdown", count: 0
  end

  test "with the events-panel flag, events coming up are in a panel with a countdown and past results are tagged" do
    Flipper.enable_actor("events-panel", users(:admin))
    coming = Event.create!(title: "Club handicap", start_time: 3.days.from_now.change(hour: 11))
    raced = Event.create!(title: "Mayo Cross Country", start_time: 2.weeks.ago)
    raced.races.create!(name: "U11 girls").results.create!(name: "Aoife Walsh", position: 1)
    Event.create!(title: "Coaching workshop", start_time: 3.weeks.ago)

    sign_in users(:admin)
    get events_path

    assert_select ".events-upcoming a.dated-item[href=?] .event-tag--countdown", event_path(coming), "in 3 days"
    assert_select ".events-past .event-tag--countdown", count: 0
    assert_select ".events-past .event-tag", count: 1
    assert_select ".events-past a.dated-item[href=?] .event-tag", event_path(raced), "Results"
  end

  test "only people who can add events see the button" do
    get events_path
    assert_select "a[href=?]", new_event_path, count: 0

    sign_in users(:admin)
    get events_path
    assert_select ".page-header a.btn[href=?]", new_event_path, "Add an event"
  end

  test "an event page links back to the events, with its full date and an edit button for admins" do
    event = Event.create!(title: "Club handicap", start_time: Time.zone.local(2026, 12, 5), content: "Bring a torch")

    get event_path(event)

    assert_select ".page-nav a[href=?]", events_path, "← All events"
    assert_select ".page-nav a[href=?]", edit_event_path(event), count: 0
    assert_select ".event-header p", /Saturday 5 December 2026/
    assert_select ".event-description", /Bring a torch/
    assert_select "p .event-description", count: 0

    sign_in users(:admin)
    get event_path(event)
    assert_select ".page-nav a.btn[href=?]", edit_event_path(event), "Edit event"
  end
end
