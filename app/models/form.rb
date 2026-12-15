# frozen_string_literal: true

# A form that staff build and anyone can fill in, e.g. a registration of
# interest for a block of training sessions
class Form < ApplicationRecord
  extend FriendlyId
  include AgeLimits

  friendly_id :title, use: :slugged

  # Responses hold children's names and parents' contact details, so they
  # go this long after the form closes
  RESPONSES_KEPT_FOR = 3.months

  enum :status, { draft: "draft", open: "open", closed: "closed" }, prefix: :responses, default: "draft"

  belongs_to :created_by, class_name: "User", optional: true
  # Before the questions, whose answers would otherwise stop them going.
  # The database deletes the answers with them.
  has_many :responses, class_name: "FormResponse", dependent: :delete_all, inverse_of: :form
  has_many :questions, -> { order(:position, :id) },
           class_name: "FormQuestion",
           dependent: :destroy,
           inverse_of: :form

  has_rich_text :description

  # Open, and the closing date (if there is one) still to come
  scope :accepting_responses, lambda {
    responses_open.where(closes_at: nil).or(responses_open.where(arel_table[:closes_at].gt(Time.current)))
  }

  # Closed long enough ago that the responses should go
  scope :with_expired_responses, lambda {
    where("COALESCE(forms.closed_at, forms.closes_at) < ?", RESPONSES_KEPT_FOR.ago)
  }

  validates :title, presence: true
  validates :age_year, numericality: { only_integer: true, in: 2000..2100 }

  with_options if: -> { will_save_change_to_status?(to: "open") } do
    validate { errors.add(:base, :no_questions) if questions.none? }
    validate { errors.add(:closes_at, :in_the_past) if closes_at&.past? }
  end

  before_validation { self.age_year ||= Date.current.year }

  def should_generate_new_friendly_id?
    title_changed? || super
  end

  def accepting_responses?(at = Time.current)
    responses_open? && (closes_at.nil? || at < closes_at)
  end

  # A new draft with the same settings and questions, e.g. for next year's
  # version of a form
  def copy(created_by:)
    transaction do
      copy = Form.create!(
        attributes.slice(*%w[confirmation_message sign_in_required age_year min_age max_age on_home_page])
                  .merge(title: "#{title} (copy)", description: description&.body, created_by:)
      )
      copy_questions_to(copy)
      copy
    end
  end

  # When it stopped taking responses, if it has
  def ended_at
    closed_at || (closes_at if closes_at&.past?)
  end

  def responses_deleted_on
    (ended_at + RESPONSES_KEPT_FOR).to_date if ended_at
  end

  # Returns how many there were. The database deletes their answers.
  def delete_responses
    responses.delete_all
  end

  # How many times each option was ticked, by option ID
  def option_counts
    FormAnswer.where(response: responses).where.not(form_option_id: nil).group(:form_option_id).count
  end

  # The athlete's age on 31 December of the form's year, which decides
  # their age group
  def age_for(birth_year)
    age_year - birth_year if birth_year
  end

  # e.g. "U12"
  def age_group_for(birth_year)
    AgeLimits.age_group_name(age_for(birth_year)) if birth_year
  end

  def confirmation_text
    confirmation_message.presence || "Thanks, your answers have been sent."
  end

  def athlete_question
    questions.find(&:athlete?)
  end

  def open_responses
    update(status: :open, closed_at: nil)
  end

  def close_responses
    update!(status: :closed, closed_at: Time.current)
  end

  # Moves a question up (-1) or down (1) a place. False if that would ask a
  # question before the one it depends on.
  def move_question(question, offset)
    order = questions.includes(:options).to_a
    from = order.index(question)
    order.insert((from + offset).clamp(0, order.size - 1), order.delete_at(from))
    return false unless FormQuestion.in_a_working_order?(order)

    transaction do
      order.each_with_index { |moved, position| moved.update!(position:) if moved.position != position }
    end
  end

  private

  def copy_questions_to(copy)
    copied_options = {}
    # Not find_each, which would lose the order
    questions.includes(:options).each do |question| # rubocop:disable Rails/FindEach
      new_question = copy.questions.build(question.attributes.slice(*%w[kind label help_text required]))
      new_question.shown_if_option = copied_options[question.shown_if_option_id]
      question.options.each do |option|
        copied_options[option.id] = new_question.options.build(option.attributes.slice(*%w[label min_age max_age]))
      end
      new_question.save!
    end
  end
end
