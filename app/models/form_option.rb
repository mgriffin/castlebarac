# frozen_string_literal: true

# A choice in a single or multiple choice question, which can be limited to
# some age groups
class FormOption < ApplicationRecord
  include AgeLimits

  belongs_to :question, class_name: "FormQuestion", foreign_key: :form_question_id, inverse_of: :options
  # Questions only asked when this option is ticked
  has_many :dependent_questions, class_name: "FormQuestion",
                                 foreign_key: :shown_if_option_id,
                                 dependent: :nullify,
                                 inverse_of: :shown_if_option
  has_many :answers, class_name: "FormAnswer", dependent: :restrict_with_error, inverse_of: :option

  validates :label, presence: true

  before_create { self.position = (question.options.maximum(:position) || -1) + 1 if position.zero? }
end
