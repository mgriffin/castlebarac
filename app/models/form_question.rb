# frozen_string_literal: true

class FormQuestion < ApplicationRecord
  KINDS = %w[short_text long_text phone single_choice multiple_choice athlete].freeze
  CHOICE_KINDS = %w[single_choice multiple_choice].freeze

  belongs_to :form
  # Only asked when this option of an earlier question was ticked
  belongs_to :shown_if_option, class_name: "FormOption", optional: true, inverse_of: :dependent_questions
  has_many :options, -> { order(:position, :id) },
           class_name: "FormOption",
           dependent: :destroy,
           inverse_of: :question
  has_many :answers, class_name: "FormAnswer", dependent: :restrict_with_error, inverse_of: :question

  # Moving questions about isn't worth posting
  self.site_activity_ignored_fields += %w[position]

  accepts_nested_attributes_for :options,
                                allow_destroy: true,
                                reject_if: ->(attributes) { attributes[:label].blank? }

  validates :label, presence: true
  validates :kind, inclusion: { in: KINDS }
  validate :one_athlete_question
  validate :choices_have_options
  validate :shown_if_an_earlier_question

  before_create { self.position = (form.questions.maximum(:position) || -1) + 1 }

  # Whether each question with a "show if" comes after the question it
  # depends on. Give them with their options loaded.
  def self.in_a_working_order?(questions)
    place = questions.each_with_index.to_h { |question, index| [question.id, index] }
    asked_in = questions.flat_map(&:options).to_h { [it.id, it.form_question_id] }
    questions.each_with_index.all? do |question, index|
      question.shown_if_option_id.nil? || place.fetch(asked_in[question.shown_if_option_id], -1) < index
    end
  end

  def choice? = CHOICE_KINDS.include?(kind)
  def multiple_choice? = kind == "multiple_choice"
  def athlete? = kind == "athlete"

  # The options of the questions before this one, which it can depend on
  def earlier_options
    form.questions.includes(:options).select { it.choice? && it != self && (new_record? || it.position < position) }
        .flat_map(&:options)
  end

  private

  def one_athlete_question
    return unless athlete? && form.questions.any? { it.athlete? && it != self }

    errors.add(:kind, :one_athlete)
  end

  def choices_have_options
    return unless choice? && options.reject(&:marked_for_destruction?).empty?

    errors.add(:options, :blank)
  end

  def shown_if_an_earlier_question
    return if shown_if_option.nil? || earlier_options.include?(shown_if_option)

    errors.add(:shown_if_option, :not_earlier)
  end
end
