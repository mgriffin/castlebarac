# frozen_string_literal: true

require "test_helper"

class FormQuestionTest < ActiveSupport::TestCase
  test "goes to the end of the form" do
    question = forms(:skills).questions.create!(kind: "long_text", label: "Anything else?")

    assert_equal 4, question.position
    assert_equal question, forms(:skills).questions.reload.last
  end

  test "a form has only one athlete question" do
    question = forms(:skills).questions.build(kind: "athlete", label: "Who else?")

    assert_not question.valid?
    assert_includes question.errors[:kind], "can only be Athlete for one question on a form"
    assert form_questions(:skills_athlete).valid?
  end

  test "choice questions need options" do
    question = forms(:draft).questions.build(kind: "single_choice", label: "Size?")
    assert_not question.valid?
    assert_includes question.errors[:options], "need at least one choice"

    question.options.build(label: "Small")
    assert question.valid?
  end

  test "can only depend on an option of an earlier question" do
    question = form_questions(:skills_sessions)

    question.shown_if_option = form_options(:hurdles_jan9)
    assert_not question.valid?
    assert_includes question.errors[:shown_if_option], "must be an option of an earlier question"

    other_form = forms(:draft).questions.build(kind: "short_text", label: "Why?",
                                               shown_if_option: form_options(:hurdles))
    assert_not other_form.valid?

    new_question = forms(:skills).questions.build(kind: "short_text", label: "Which club?",
                                                  shown_if_option: form_options(:hurdles_jan9))
    assert new_question.valid?
  end

  test "options keep their order and their age limits" do
    question = forms(:draft).questions.create!(
      kind: "multiple_choice", label: "Events",
      options_attributes: [{ label: "Hurdles", min_age: 11 }, { label: "" }, { label: "Sprints" }]
    )

    assert_equal %w[Hurdles Sprints], question.options.map(&:label)
    assert_equal [0, 1], question.options.map(&:position)
    assert_equal "U12 and up", question.options.first.age_limits_label
  end

  test "removing an option stops questions depending on it" do
    form_options(:hurdles).destroy!

    assert_nil form_questions(:skills_hurdles_dates).reload.shown_if_option
  end
end
