# frozen_string_literal: true

# What someone sent when they filled in a form
class FormResponse < ApplicationRecord
  include FormAthlete

  # New responses get a line of their own in the site activity room
  self.site_activity_actions = %i[destroy]

  belongs_to :form
  belongs_to :user, optional: true
  belongs_to :person, optional: true
  has_many :answers, -> { order(:id) },
           class_name: "FormAnswer",
           dependent: :delete_all,
           inverse_of: :response

  normalizes :email, with: -> { it.strip.downcase }
  normalizes :athlete_name, with: -> { it.squish.presence }

  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }
  validate :problems_with_answers

  after_create_commit { SiteActivity.note("📝 New response to “#{form.title}”#{": #{athlete_label}" if athlete_name}") }

  PHONE = /\A\+?[\d\s().-]{6,20}\z/

  def site_activity_name = athlete_name

  # Takes the athlete and the answers from what was sent. Answers to
  # questions that weren't shown, and options the athlete's age rules out,
  # are dropped. people are who the athlete can be picked from.
  def fill_in(answers: {}, athlete: {}, people: [])
    @problems = {}
    take_athlete(athlete.to_h.symbolize_keys, people) if form.athlete_question
    ticked = []

    form.questions.each do |question|
      next if question.athlete?
      next if question.shown_if_option_id && ticked.exclude?(question.shown_if_option_id)

      ticked.concat(take_answer(question, answers[question.id.to_s]).map(&:id))
    end
    self
  end

  # What went wrong with each question, by question ID
  def problems
    @problems || {}
  end

  # The answers given to a question, as text or ticked options
  def answers_to(question)
    answers.select { it.form_question_id == question.id }
  end

  def answer_text(question)
    answers_to(question).map(&:value).join(", ")
  end

  def options_for(question)
    question.options.select { it.age_allowed?(athlete_age) }
  end

  private

  # Builds the answers to a question, and returns the options ticked
  def take_answer(question, given)
    return take_choices(question, given) if question.choice?

    text = given.to_s.strip
    if text.present?
      if question.kind == "phone" && !text.match?(PHONE)
        @problems[question.id] = "Give a phone number, e.g. 087 123 4567"
      end
      answers.build(question:, value: text)
    elsif question.required?
      @problems[question.id] = "This needs an answer"
    end
    []
  end

  def take_choices(question, given)
    ids = Array(given).map(&:to_s)
    chosen = options_for(question).select { ids.include?(it.id.to_s) }
    chosen = chosen.first(1) unless question.multiple_choice?
    if chosen.empty? && question.required?
      @problems[question.id] = question.multiple_choice? ? "Pick at least one" : "Pick one"
    end
    chosen.each { answers.build(question:, option: it, value: it.label) }
    chosen
  end

  def problems_with_answers
    errors.add(:base, :answers) if problems.any?
  end
end
