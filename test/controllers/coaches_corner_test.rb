# frozen_string_literal: true

require "test_helper"

class CoachesCornerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    sign_in users(:coach)
  end

  test "each page has the section's tabs with its own tab marked" do
    { coaches_path => "Notes", time_trials_path => "Time trials", coaches_athletes_path => "Athletes' ages" }
      .each do |path, tab|
        get path

        assert_select "h1", "Coaches Corner"
        assert_select ".section-tabs a", 3
        assert_select ".section-tabs a[aria-current=page]", tab
      end
  end

  test "lists notes with their date, title and author" do
    post = coach_posts(:one)

    get coaches_path

    assert_select ".page-header a.btn", "Add a post"
    assert_select "a.dated-item[href=?]", coaches_post_path(post) do
      assert_select ".date-tile", /Jan\s*1/
      assert_select ".dated-item__title", post.title
      assert_select ".dated-item__text", /#{post.user.name}/
    end
  end

  test "a note links back to Coaches Corner" do
    post = coach_posts(:one)

    get coaches_post_path(post)

    assert_select ".page-nav a[href=?]", coaches_path
    assert_select "h1.post__title", post.title
  end

  test "lists every time trial, even two on one day, with its distance and runners" do
    morning = TimeTrial.create!(recorded_at: Date.new(2026, 11, 28), distance: 5000, surface: "Grass")
    morning.tt_times.create!(person: people(:bugsbunny), seconds: 720)
    evening = TimeTrial.create!(recorded_at: Date.new(2026, 11, 28), distance: 800)

    get time_trials_path

    assert_select ".page-header a.btn", "Add a time trial"
    assert_select "a.dated-item[href=?]", time_trial_path(morning) do
      assert_select ".dated-item__title", "Saturday 28 November 2026"
      assert_select ".dated-item__text", "5km · Grass · 1 runner"
    end
    assert_select "a.dated-item[href=?] .dated-item__text", time_trial_path(evening), "800m · 0 runners"
  end
end
