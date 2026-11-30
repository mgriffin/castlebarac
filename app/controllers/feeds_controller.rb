# frozen_string_literal: true

class FeedsController < ApplicationController
  # Public pages
  skip_after_action :verify_authorized

  def rss
    @posts = Post.order(created_at: :desc).limit(20)

    render template: "feeds/rss", content_type: "application/rss"
  end

  # Events from the last year on, for calendar apps to subscribe to
  def calendar
    events = Event.where(start_time: 1.year.ago..).order(:start_time)
    calendar = EventCalendar.new(events, host: request.host) { event_url(it) }

    render plain: calendar.to_ics, content_type: "text/calendar"
  end
end
