# frozen_string_literal: true

require "test_helper"

class DeleteOldFormResponsesJobTest < ActiveJob::TestCase
  include SiteActivityHelpers

  setup do
    @form = forms(:skills)
    @form.responses.build(email: "jane@example.com")
         .fill_in(athlete: { firstname: "Jane", surname: "Murphy", birth_year: "2015" },
                  answers: { form_questions(:skills_sessions).id.to_s => [form_options(:long_jump).id] })
         .save!
  end

  test "deletes responses three months after a form closed" do
    @form.update!(status: :closed, closed_at: 3.months.ago - 1.day)
    enable_site_activity

    perform_enqueued_jobs(only: DeleteOldFormResponsesJob) { DeleteOldFormResponsesJob.perform_later }

    assert_empty @form.responses.reload
    assert_empty FormAnswer.where(question: form_questions(:skills_sessions))
    assert_equal ["🗑️ Deleted 1 response to “January skills training”, three months after it closed"],
                 site_activity_messages
  end

  test "counts a closing date that has passed as closing" do
    @form.update!(closes_at: 3.months.ago - 1.day)

    DeleteOldFormResponsesJob.perform_now

    assert_empty @form.responses.reload
  end

  test "keeps responses to open forms and forms that closed recently" do
    DeleteOldFormResponsesJob.perform_now
    @form.update!(status: :closed, closed_at: 2.months.ago)
    DeleteOldFormResponsesJob.perform_now

    assert_equal 1, @form.responses.count
    assert_equal (@form.closed_at + 3.months).to_date, @form.responses_deleted_on
  end
end
