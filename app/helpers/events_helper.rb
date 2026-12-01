# frozen_string_literal: true

module EventsHelper
  # e.g. "Monday, 11:00am", or just "Monday" for an event without a time,
  # which is stored as midnight
  def event_when(event)
    time = event.start_time
    return time.strftime("%A") if time.seconds_since_midnight.zero?

    time.strftime("%A, %-l:%M%P")
  end

  # How long until an event, e.g. "Today", "in 4 days" or "in 3 weeks"
  def event_countdown(event)
    days = (event.start_time.to_date - Time.zone.today).to_i
    return "Today" if days.zero?
    return "Tomorrow" if days == 1
    return "in #{days} days" if days < 14
    return "in #{days / 7} weeks" if days < 63

    "in #{days / 30} months"
  end

  # e.g. "Monday 23 November 2026 at 11:00am", or just the day for an event
  # without a time
  def event_date(event)
    time = event.start_time
    return time.strftime("%A %-d %B %Y") if time.seconds_since_midnight.zero?

    time.strftime("%A %-d %B %Y at %-l:%M%P")
  end

  # A small calendar page showing the month and day
  def date_tile(time, large: false)
    tag.time(class: class_names("date-tile", "date-tile--large": large), datetime: time.to_date.iso8601) do
      tag.span(time.strftime("%b"), class: "date-tile__month") +
        tag.span(time.day, class: "date-tile__day")
    end
  end
end
