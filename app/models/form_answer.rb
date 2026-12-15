# frozen_string_literal: true

# An answer to one question. A ticked option is an answer of its own, with
# the option's label as it was when it was ticked.
class FormAnswer < ApplicationRecord
  # Posted as part of the response
  self.site_activity_actions = []

  belongs_to :response, class_name: "FormResponse", foreign_key: :form_response_id, inverse_of: :answers
  belongs_to :question, class_name: "FormQuestion", foreign_key: :form_question_id, inverse_of: :answers
  belongs_to :option, class_name: "FormOption", foreign_key: :form_option_id, optional: true, inverse_of: :answers
end
