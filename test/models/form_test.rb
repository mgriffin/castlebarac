# frozen_string_literal: true

require "test_helper"

class FormTest < ActiveSupport::TestCase
  test "is open to responses until the closing date" do
    form = forms(:skills)
    assert form.accepting_responses?

    form.closes_at = 1.day.from_now
    assert form.accepting_responses?
    assert_not form.accepting_responses?(2.days.from_now)

    form.status = :closed
    assert_not form.accepting_responses?
  end

  test "lists only forms taking responses" do
    # Skipping the checks for opening a form
    forms(:draft).update_columns(status: "open", closes_at: 1.day.ago) # rubocop:disable Rails/SkipsModelValidations

    assert_equal [forms(:skills)], Form.accepting_responses.to_a
  end

  test "can't be opened without questions or with a closing date that's passed" do
    form = forms(:draft)
    assert_not form.open_responses
    assert_includes form.errors[:base], "Add at least one question before opening the form"

    form.questions.create!(kind: "short_text", label: "Size?")
    form.closes_at = 1.hour.ago
    assert_not form.open_responses
    assert_includes form.errors[:closes_at], "must be in the future to open the form"

    form.closes_at = 1.week.from_now
    assert form.open_responses
    assert form.reload.responses_open?
  end

  test "notes when it was closed" do
    form = forms(:skills)

    form.close_responses

    assert form.responses_closed?
    assert_in_delta Time.current, form.closed_at, 1.second
  end

  test "works out ages for its year" do
    form = forms(:skills)

    assert_equal 11, form.age_for(2016)
    assert_nil form.age_for(nil)
  end

  test "age limits allow anyone whose age isn't known" do
    form = forms(:skills)

    assert form.age_allowed?(nil)
    assert_not form.age_allowed?(9)
    assert form.age_allowed?(10)
    assert_equal "U11 and up", form.age_limits_label
  end

  test "labels age limits as age groups" do
    assert_equal "U12 to U14", Form.new(min_age: 11, max_age: 13).age_limits_label
    assert_equal "U12", Form.new(min_age: 11, max_age: 11).age_limits_label
    assert_equal "Up to U10", Form.new(max_age: 9).age_limits_label
    assert_nil Form.new.age_limits_label
  end

  test "needs the age limits in order" do
    form = Form.new(title: "Trip", min_age: 12, max_age: 10)

    assert_not form.valid?
    assert_includes form.errors[:max_age], "must be the same as or older than the youngest age group"
  end

  test "defaults to this year's age groups and gets a slug from its title" do
    form = Form.create!(title: "Club trip")

    assert_equal Date.current.year, form.age_year
    assert_equal "club-trip", form.slug
  end

  test "copies a form as a new draft, with its questions and their show ifs" do
    form = forms(:skills)
    form.update!(description: "<p>Four Saturdays in January</p>", on_home_page: true)

    copy = form.copy(created_by: users(:secretary))

    assert_equal "January skills training (copy)", copy.title
    assert copy.responses_draft?
    assert_equal [users(:secretary), 2027, 10, true],
                 [copy.created_by, copy.age_year, copy.min_age, copy.on_home_page]
    assert_match "Four Saturdays in January", copy.description.to_plain_text
    assert_equal form.questions.map(&:label), copy.questions.map(&:label)
    assert_equal [11, nil], copy.questions.second.options.map(&:min_age)
    assert_equal copy.questions.second.options.first, copy.questions.third.shown_if_option
    assert_equal 4, form.questions.reload.size
  end

  test "moves questions" do
    form = forms(:skills)

    assert form.move_question(form_questions(:skills_phone), -1)

    assert_equal form_questions(:skills_athlete, :skills_sessions, :skills_phone, :skills_hurdles_dates),
                 form.questions.reload.to_a
  end

  test "won't move a question before the one it depends on" do
    form = forms(:skills)
    order = form.questions.to_a

    assert FormQuestion.in_a_working_order?(form.questions.includes(:options).to_a)
    assert_not form.move_question(form_questions(:skills_hurdles_dates), -1)
    assert_not form.move_question(form_questions(:skills_sessions), 1)
    assert_equal order, form.questions.reload.to_a
  end
end
