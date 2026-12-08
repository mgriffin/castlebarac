# frozen_string_literal: true

class TimeTrialsController < ApplicationController
  def index
    @time_trials = TimeTrial
                   .left_joins(:tt_times)
                   .group(:id)
                   .select("time_trials.*, COUNT(tt_times.id) AS runners")
                   .order(recorded_at: :desc, id: :desc)
    authorize @time_trials
  end

  def show
    @time_trial = TimeTrial.includes(tt_times: [:person]).order("tt_times.seconds").find(params.expect(:id))
    authorize @time_trial
  end

  def new
    @time_trial = TimeTrial.new
    authorize @time_trial

    @time_trial.tt_times.build
  end

  def create
    @time_trial = TimeTrial.new(time_trial_params)
    authorize @time_trial

    if @time_trial.save
      redirect_to time_trial_path(@time_trial), notice: t(".notice")
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    @time_trial = TimeTrial.find(params.expect(:id))
    authorize @time_trial

    if @time_trial.update(time_trial_params)
      redirect_to time_trial_path(@time_trial), notice: t(".notice")
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def time_trial_params
    params.expect(
      time_trial: [
        :recorded_at,
        :distance,
        :surface,
        { tt_times_attributes: [%i[
          person_id
          seconds
        ]] }
      ]
    )
  end
end
