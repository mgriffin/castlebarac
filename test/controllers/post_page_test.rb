# frozen_string_literal: true

require "test_helper"

class PostPageTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test "shows a post with its date, a link back to the news and no comments for visitors" do
    posts(:one).update!(content: "Great day out in Westport", created_at: Time.zone.local(2026, 11, 28, 10))
    posts(:one).comments.create!(user: users(:gabby), body: "Well done all")

    get post_url(posts(:one))

    assert_select "title", "Castlebar A.C. - #{posts(:one).title}"
    assert_select ".post__nav a[href=?]", posts_path, "← All news"
    assert_select ".post__date[datetime=?]", "2026-11-28", "Saturday, 28 November 2026"
    assert_select "h1.post__title", posts(:one).title
    assert_select ".post__body", /Great day out in Westport/
    assert_select ".post__comments", count: 0
    assert_select "a[href=?]", edit_post_path(posts(:one)), count: 0
  end

  test "signed-in people see the comments, oldest first, with who wrote them" do
    posts(:one).comments.create!(user: users(:bugs), body: "Second", created_at: 1.hour.ago)
    posts(:one).comments.create!(user: users(:gabby), body: "First", created_at: 2.hours.ago)

    sign_in users(:gabby)
    get post_url(posts(:one))

    assert_select ".comments__heading", "2 comments"
    assert_equal(%w[First Second], css_select(".comment__body").map { it.text.strip })
    assert_select ".comment__meta", /\ABugs Bunny · about 1 hour ago\z/
    assert_select ".post__comments form textarea[name=?]", "comment[body]"
  end
end
