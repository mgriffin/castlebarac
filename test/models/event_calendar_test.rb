# frozen_string_literal: true

require "test_helper"

class EventCalendarTest < ActiveSupport::TestCase
  def ics(*events)
    EventCalendar.new(events, host: "castlebarac.ie") { "https://castlebarac.ie/events/#{it.url}" }.to_ics
  end

  test "lists each event with its start time as entered" do
    event = Event.create!(title: "Club championships", start_time: Time.zone.local(2026, 7, 4, 10, 30),
                          updated_at: Time.utc(2026, 6, 1, 9, 15, 2))

    assert_equal <<~ICS.gsub("\n", "\r\n"), ics(event)
      BEGIN:VCALENDAR
      VERSION:2.0
      PRODID:-//Castlebar A.C.//Events//EN
      CALSCALE:GREGORIAN
      X-WR-CALNAME:Castlebar A.C. events
      X-WR-TIMEZONE:Europe/Dublin
      BEGIN:VEVENT
      UID:event-#{event.id}@castlebarac.ie
      DTSTAMP:20260601T091502Z
      DTSTART:20260704T103000
      SUMMARY:Club championships
      URL:https://castlebarac.ie/events/2026-07-04-club-championships
      END:VEVENT
      END:VCALENDAR
    ICS
  end

  test "shows events at midnight as all-day events" do
    event = Event.new(id: 1, title: "Cross country", start_time: Time.zone.local(2026, 11, 22),
                      updated_at: Time.current)

    assert_includes ics(event), "\r\nDTSTART;VALUE=DATE:20261122\r\n"
  end

  test "escapes commas, semicolons, backslashes and new lines" do
    event = Event.new(id: 1, title: "Mayo, Sligo; Roscommon\\Galway\nfinal", start_time: Time.current,
                      updated_at: Time.current)

    assert_includes ics(event), "\r\nSUMMARY:Mayo\\, Sligo\\; Roscommon\\\\Galway\\nfinal\r\n"
  end

  test "folds lines longer than 75 bytes without splitting characters" do
    event = Event.new(id: 1, title: "Rás #{'é' * 100}", start_time: Time.current, updated_at: Time.current)
    calendar = ics(event)

    assert(calendar.split("\r\n").all? { it.bytesize <= 75 })
    assert_includes calendar.gsub("\r\n ", ""), "SUMMARY:Rás #{'é' * 100}\r\n"
  end
end
