# frozen_string_literal: true

require "test_helper"

class FormResponseTest < ActiveSupport::TestCase
  include SiteActivityHelpers

  setup do
    @form = forms(:skills)
    @sessions = form_questions(:skills_sessions)
    @dates = form_questions(:skills_hurdles_dates)
    @phone = form_questions(:skills_phone)
  end

  def respond(athlete: { firstname: "Jane", surname: "Murphy", birth_year: "2015" }, answers: {}, people: [])
    @form.responses.build(email: " Jane@Example.com ")
         .fill_in(athlete:, answers: answers.transform_keys { it.id.to_s }, people:)
  end

  test "takes a guest's athlete and answers" do
    response = respond(answers: { @sessions => [form_options(:hurdles).id.to_s],
                                  @dates => [form_options(:hurdles_jan9).id], @phone => " 087 123 4567 " })

    assert response.save
    assert_equal "jane@example.com", response.email
    assert_equal "Jane Murphy (U13)", response.athlete_label
    expected = [["60m hurdles", form_options(:hurdles)], ["Saturday 9 January", form_options(:hurdles_jan9)],
                ["087 123 4567", nil]]
    assert_equal(expected, response.answers.map { [it.value, it.option] })
  end

  test "drops answers to questions that weren't asked" do
    response = respond(answers: { @sessions => [form_options(:long_jump).id],
                                  @dates => [form_options(:hurdles_jan9).id] })

    assert response.save
    assert_equal ["Long jump"], response.answers.map(&:value)
  end

  test "a question that was asked needs an answer if it's required" do
    response = respond(answers: { @sessions => [form_options(:hurdles).id] })

    assert_not response.save
    assert_equal({ @dates.id => "Pick at least one" }, response.problems)
  end

  test "options the athlete is too young for aren't taken" do
    response = respond(athlete: { firstname: "Tom", surname: "Murphy", birth_year: "2017" },
                       answers: { @sessions => [form_options(:hurdles).id, form_options(:long_jump).id] })

    assert response.save
    assert_equal ["Long jump"], response.answers.map(&:value)
    assert_equal [form_options(:long_jump)], response.options_for(@sessions)
  end

  test "athletes outside the form's age groups are turned away" do
    response = respond(athlete: { firstname: "Tiny", surname: "Murphy", birth_year: "2018" },
                       answers: { @sessions => [form_options(:long_jump).id] })

    assert_not response.save
    assert_equal "This form is for U11 and up in 2027", response.problems[form_questions(:skills_athlete).id]
  end

  test "a typed athlete needs a name and a year of birth" do
    assert_equal "Give the athlete's first name and surname",
                 respond(athlete: { firstname: "Jane" }).problems[form_questions(:skills_athlete).id]
    no_year = respond(athlete: { firstname: "Jane", surname: "M", birth_year: "15" })
    assert_equal "Give the athlete's year of birth, e.g. 2015", no_year.problems[form_questions(:skills_athlete).id]
  end

  test "a signed-in parent can pick one of their children" do
    ciara = people(:ciara)
    ciara.update!(year: "2016")

    response = respond(athlete: { person_id: ciara.id.to_s }, people: users(:bugs).self_and_children,
                       answers: { @sessions => [form_options(:long_jump).id] })

    assert response.save
    assert_equal ciara, response.person
    assert_equal "Ciara Walsh (U12)", response.athlete_label
  end

  test "can't pick someone who isn't theirs" do
    response = respond(athlete: { person_id: people(:snori).id.to_s }, people: users(:bugs).self_and_children,
                       answers: { @sessions => [form_options(:long_jump).id] })

    assert_not response.save
    assert_nil response.person
  end

  test "a pick one question takes only one option, and phone numbers have to look like one" do
    question = @form.questions.create!(kind: "single_choice", label: "Size?",
                                       options_attributes: [{ label: "S" }, { label: "M" }])

    response = respond(answers: { @sessions => [form_options(:long_jump).id], question => question.options.map(&:id),
                                  @phone => "call me" })

    assert_equal ["S"], response.answers_to(question).map(&:value)
    assert_equal "Give a phone number, e.g. 087 123 4567", response.problems[@phone.id]
  end

  test "needs a good email address" do
    response = respond(answers: { @sessions => [form_options(:long_jump).id] })
    response.email = "jane"

    assert_not response.save
    assert response.errors[:email].any?
  end

  test "new responses are posted to the chat as one line" do
    enable_site_activity

    respond(answers: { @sessions => [form_options(:long_jump).id] }).save!

    assert_equal ["📝 New response to “January skills training”: Jane Murphy (U13)"], site_activity_messages
  end

  test "questions and options with answers can't be removed" do
    respond(answers: { @sessions => [form_options(:long_jump).id] }).save!

    assert_not form_options(:long_jump).destroy
    assert_not @sessions.destroy
    # Reloaded, as filling it in left the new answers on its questions
    assert @form.reload.destroy
  end

  test "self_and_children is a user's own person and their children" do
    assert_equal people(:bugsbunny, :aoife, :ciara).sort_by(&:id), users(:bugs).self_and_children.sort_by(&:id)
    assert_empty User.new.self_and_children
  end
end
