# frozen_string_literal: true

require "test_helper"

class SiteControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test "should get index" do
    get root_url
    assert_response :success
  end

  test "links to the club's icons, and they're there" do
    get root_url

    assert_select "link[rel=icon][href='/favicon.ico']"
    assert_select "link[rel=icon][href='/icon.svg'][type='image/svg+xml']"
    assert_select "link[rel=apple-touch-icon][href='/apple-touch-icon.png']"
    %w[favicon.ico icon.svg icon.png apple-touch-icon.png].each do |file|
      assert_predicate Rails.public_path.join(file).size, :positive?, "#{file} is empty"
    end
  end

  test "shows competitions that are taking entries" do
    Flipper.enable("comp-entries")

    get root_url

    assert_equal([competitions(:connacht).name], css_select(".competition-card h2").map { it.text.strip })
    assert_select ".competition-card a[href=?]", competition_entry_path(competitions(:connacht)), "Enter athletes"
  end

  test "doesn't show a competition once its entries close" do
    Flipper.enable("comp-entries")
    competitions(:connacht).update!(entries_close_at: 1.minute.ago)

    get root_url

    assert_select ".competition-card", count: 0
  end

  test "lists upcoming events with their dates" do
    event = Event.create!(title: "Connacht Juvenile Cross Country", start_time: Time.zone.local(2099, 11, 23, 11))

    get root_url

    assert_select ".upcoming-events a.upcoming-event[href=?]", event_path(event) do
      assert_select ".date-tile__month", "Nov"
      assert_select ".date-tile__day", "23"
      assert_select ".upcoming-event__title", "Connacht Juvenile Cross Country"
      assert_select ".upcoming-event__when", "Monday, 11:00am"
    end
  end

  test "says when there are no upcoming events" do
    get root_url

    assert_select ".upcoming-events", count: 0
    assert_select "p", "There are no events coming up"
  end

  test "shows news posts with their date and a link to read more" do
    post = posts(:one)
    post.update!(content: "Great day out in Westport", created_at: Time.zone.local(2026, 11, 28, 10))

    get root_url

    assert_select ".news-card" do
      assert_select ".news-card__date[datetime=?]", "2026-11-28", "28 Nov 2026"
      assert_select ".news-card__title a[href=?]", post_path(post), post.title
      assert_select ".news-card__text", "Great day out in Westport"
      assert_select "a.news-card__more[href=?]", post_path(post)
    end
  end

  test "shows a post's first image beside its text" do
    photo = ActiveStorage::Blob.create_and_upload!(io: Rails.public_path.join("icon.png").open, filename: "race.png",
                                                   content_type: "image/png")
    attachment = %(<action-text-attachment sgid="#{photo.attachable_sgid}"></action-text-attachment>)
    posts(:one).update!(content: "<p>Great day out</p>#{attachment}")

    get root_url

    thumbnail = css_select(".news-card__image[href='#{post_path(posts(:one))}'][tabindex='-1'] img[alt='']").sole

    get thumbnail["src"]
    assert_response :success
    assert_equal "image/webp", response.media_type
    image = Vips::Image.new_from_buffer(response.body, "")
    assert_equal [216, 216], [image.width, image.height]
  end

  test "has no image for a post without one" do
    get root_url

    assert_select ".news-card__image", count: 0
  end

  test "only counts a post's comments for people who can see them" do
    posts(:one).comments.create!(user: users(:gabby), body: "Well done all")

    get root_url
    assert_select ".news-card__comments", ""

    sign_in users(:gabby)
    get root_url
    assert_select ".news-card__comments", "1 comment"
  end
end
