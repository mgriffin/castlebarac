# frozen_string_literal: true

# Deletes the responses to forms that closed more than three months ago
# (Form::RESPONSES_KEPT_FOR). Runs every day.
class DeleteOldFormResponsesJob < ApplicationJob
  def perform
    Form.with_expired_responses.where(id: FormResponse.select(:form_id)).find_each do |form|
      count = form.delete_responses
      SiteActivity.note("🗑️ Deleted #{count} #{'response'.pluralize(count)} to “#{form.title}”, " \
                        "three months after it closed")
    end
  end
end
