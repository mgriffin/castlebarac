# frozen_string_literal: true

require "test_helper"

class FormMailerTest < ActionMailer::TestCase
  test "confirmation" do
    response = forms(:skills).responses.build(email: "jane@example.com")
    response.fill_in(athlete: { firstname: "Jane", surname: "Murphy", birth_year: "2015" },
                     answers: { form_questions(:skills_sessions).id.to_s => [form_options(:long_jump).id] })
    response.save!

    email = FormMailer.with(response:).confirmation

    assert_equal ["jane@example.com"], email.to
    assert_equal "Your answers to January skills training", email.subject
    assert_match "Thanks! We'll be in touch.", email.text_part.body.to_s
    assert_match "Athlete: Jane Murphy (U13)", email.text_part.body.to_s
    assert_match "Which sessions are you interested in?\nLong jump", email.text_part.body.to_s
    assert_no_match "hurdles", email.text_part.body.to_s
    assert_match "<dd>Long jump</dd>", email.html_part.body.to_s
  end
end
