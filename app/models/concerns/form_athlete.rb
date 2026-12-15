# frozen_string_literal: true

# Who a form response is for: one of the signed-in user's own people, or a
# name and year of birth typed in
module FormAthlete
  extend ActiveSupport::Concern

  def athlete_age
    form.age_for(athlete_birth_year)
  end

  def athlete_age_group
    form.age_group_for(athlete_birth_year)
  end

  # e.g. "Jane Murphy (U12)"
  def athlete_label
    athlete_age_group ? "#{athlete_name} (#{athlete_age_group})" : athlete_name
  end

  # The athlete's name and year of birth as they were typed in, to show
  # them again
  def typed_athlete
    @typed_athlete || {}
  end

  private

  def take_athlete(athlete, people)
    question = form.athlete_question
    @typed_athlete = athlete.slice(:firstname, :surname, :birth_year)
    person = people.find { it.id.to_s == athlete[:person_id].to_s } if athlete[:person_id].present?

    if person
      self.person = person
      self.athlete_name = person.fullname
      self.athlete_birth_year = person.birth_year
    else
      self.athlete_name = [athlete[:firstname], athlete[:surname]].map { it.to_s.strip }.join(" ")
      self.athlete_birth_year = athlete[:birth_year].to_s.strip.then { it.match?(Competitor::BIRTH_YEAR) ? it.to_i : nil }
      check_typed_athlete(question, athlete)
    end

    return if form.age_allowed?(athlete_age)

    @problems[question.id] = "This form is for #{form.age_limits_label} in #{form.age_year}"
  end

  def check_typed_athlete(question, athlete)
    return unless question.required? || athlete.values_at(:firstname, :surname, :birth_year).any?(&:present?)

    if athlete[:firstname].blank? || athlete[:surname].blank?
      @problems[question.id] = "Give the athlete's first name and surname"
    elsif athlete_birth_year.nil?
      @problems[question.id] = "Give the athlete's year of birth, e.g. 2015"
    end
  end
end
