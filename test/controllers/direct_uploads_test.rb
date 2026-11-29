# frozen_string_literal: true

require "test_helper"

# Only staff write rich text, so only they can upload files for it
class DirectUploadsTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test "staff can upload files" do
    sign_in users(:coach)

    assert_difference -> { ActiveStorage::Blob.count } do
      request_upload
    end
    assert_response :success
    assert response.parsed_body["direct_upload"]["url"]
  end

  test "people who aren't staff can't upload files" do
    assert_not users(:bugs).staff?
    sign_in users(:bugs)

    assert_no_difference -> { ActiveStorage::Blob.count } do
      request_upload
    end
    assert_response :forbidden
  end

  test "logged out visitors can't upload files" do
    assert_no_difference -> { ActiveStorage::Blob.count } do
      request_upload
    end
    assert_response :forbidden
  end

  private

  def request_upload
    body = "a photo"
    post rails_direct_uploads_url, as: :json, params: {
      blob: { filename: "photo.jpg", byte_size: body.bytesize, checksum: Digest::MD5.base64digest(body),
              content_type: "image/jpeg" }
    }
  end
end
