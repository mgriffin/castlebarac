# frozen_string_literal: true

class EventsController < ApplicationController
  def index
    authorize Event
    @future_events = Event.order(start_time: :asc).where(start_time: Time.zone.now...).group_by do |event|
      event.start_time.beginning_of_month
    end
    @past_events = Event.order(start_time: :desc).where(start_time: ...Time.zone.now).group_by do |event|
      event.start_time.beginning_of_month
    end
    @panel = Castlebarac.events_panel?(current_user)
    @with_results = Event.with_results.ids.to_set if @panel
  end

  def show
    @event = Event.includes(races: { results: [:person] }).find_by!(url: params.expect(:id))
    authorize @event
  end

  def new
    @event = Event.new
    authorize @event
  end

  def edit
    @event = Event.find_by!(url: params.expect(:id))
    authorize @event
  end

  def create
    @event = Event.new(event_params)
    authorize @event

    if @event.save
      redirect_to event_path(@event), notice: "Added #{@event.title}"
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    @event = Event.find_by!(url: params.expect(:id))
    authorize @event

    if @event.update(event_params)
      redirect_to event_path(@event), notice: "Updated #{@event.title}"
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def event_params
    params.expect(event: %i[title start_time content])
  end
end
