# frozen_string_literal: true

require "test_helper"

class TrainingTimesTest < ActionDispatch::IntegrationTest
  test "shows a card for each group with its sessions" do
    get training_times_path

    assert_select ".training-group", 4
    assert_select ".training-group", text: /U12 and older/ do
      assert_select ".training-group__sessions div", 2
      assert_select "dt", "Wednesday"
      assert_select "dd", "7–8pm"
    end
    assert_select ".training-group__name a[href=?]", training_little_athletics_path
    assert_select ".training-venue", /St Mary's track/
  end

  test "works out the birth years from this year" do
    travel_to Date.new(2027, 3, 1) do
      get training_times_path
    end

    assert_select ".training-group__ages", "Under 9 · born 2019 or later"
    assert_select ".training-group__ages", "Born 2017–2018"
    assert_select ".training-group__ages", "Born 2016 or earlier"
  end
end
