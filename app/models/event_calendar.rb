# frozen_string_literal: true

# The club's events as an iCalendar feed (RFC 5545) that calendar apps can
# subscribe to. Start times are entered as Irish local time, so they're
# written without a time zone ("floating"), which calendar apps show as
# entered. Events have no end time, and ones at midnight are taken to have no
# known time, so they're shown as all-day events.
class EventCalendar
  # Lines longer than this many bytes are folded onto the next line
  LINE_LENGTH = 75

  def initialize(events, host:, &url)
    @events = events
    @host = host
    @url = url
  end

  def to_ics
    lines = [
      "BEGIN:VCALENDAR",
      "VERSION:2.0",
      "PRODID:-//Castlebar A.C.//Events//EN",
      "CALSCALE:GREGORIAN",
      "X-WR-CALNAME:Castlebar A.C. events",
      "X-WR-TIMEZONE:Europe/Dublin",
      *@events.flat_map { event_lines(it) },
      "END:VCALENDAR"
    ]
    lines.map { "#{fold(it)}\r\n" }.join
  end

  private

  def event_lines(event)
    [
      "BEGIN:VEVENT",
      "UID:event-#{event.id}@#{@host}",
      "DTSTAMP:#{event.updated_at.utc.strftime('%Y%m%dT%H%M%SZ')}",
      start(event.start_time),
      "SUMMARY:#{escape(event.title)}",
      "URL:#{@url.call(event)}",
      "END:VEVENT"
    ]
  end

  def start(time)
    if time == time.beginning_of_day
      "DTSTART;VALUE=DATE:#{time.strftime('%Y%m%d')}"
    else
      "DTSTART:#{time.strftime('%Y%m%dT%H%M%S')}"
    end
  end

  def escape(text)
    text.gsub(/[\\;,]/) { "\\#{it}" }.gsub(/\r?\n/, "\\n")
  end

  # Splits a line into pieces of at most LINE_LENGTH bytes, without breaking
  # up a character, and starts each continuation with a space
  def fold(line)
    pieces = [+""]
    line.each_char do |char|
      limit = pieces.one? ? LINE_LENGTH : LINE_LENGTH - 1
      pieces << +"" if pieces.last.bytesize + char.bytesize > limit
      pieces.last << char
    end
    pieces.join("\r\n ")
  end
end
