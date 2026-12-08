# frozen_string_literal: true

require "test_helper"

module Admin
  module People
    class MergesControllerTest < ActionDispatch::IntegrationTest
      include Devise::Test::IntegrationHelpers

      setup do
        @keep = Person.create!(firstname: "Lucy", surname: "O'Keeffe", year: "2014")
        @duplicate = Person.create!(firstname: "Lucy", surname: "O'Keeffe")
        @result = events(:first).races.create!(name: "U12 Girls")
                                .results.create!(name: "Lucy O'Keeffe", position: 1, person: @duplicate)
      end

      test "only admins can merge people" do
        sign_in users(:coach)

        post admin_person_merge_path(@duplicate, into_id: @keep.id)

        assert_response :not_found
        assert Person.exists?(@duplicate.id)
      end

      test "the edit page offers others with the same name" do
        sign_in users(:admin)

        get edit_admin_person_path(@duplicate)

        assert_select "#merge-heading"
        assert_select "a[href=?]", new_admin_person_merge_path(@duplicate, into_id: @keep.id), /lucy-o-keeffe\b/
      end

      test "shows the two side by side before merging" do
        sign_in users(:admin)

        get new_admin_person_merge_path(@duplicate, into_id: @keep.id)

        assert_response :success
        assert_select "h1", "Merge Lucy O'Keeffe into Lucy O'Keeffe"
        assert_select "tr", text: /Results\s+1\s+0/
        assert_select "form[action=?]", admin_person_merge_path(@duplicate, into_id: @keep.id)
      end

      test "merges them and goes to the person kept" do
        sign_in users(:admin)

        post admin_person_merge_path(@duplicate, into_id: @keep.id)

        assert_redirected_to edit_admin_person_path(@keep)
        assert_equal "Merged Lucy O'Keeffe into Lucy O'Keeffe", flash[:notice]
        assert_equal @keep, @result.reload.person
        assert_not Person.exists?(@duplicate.id)
      end

      test "says why when they can't be merged" do
        people(:bugsbunny).update!(user: nil)
        @keep.update!(user: users(:bugs))
        @duplicate.update!(user: users(:gabby))
        sign_in users(:admin)

        post admin_person_merge_path(@duplicate, into_id: @keep.id)

        assert_redirected_to new_admin_person_merge_path(@duplicate, into_id: @keep.id)
        assert_match(/Both have an account/, flash[:alert])
        assert Person.exists?(@duplicate.id)
      end

      test "asks for someone else if no one or the same person was chosen" do
        sign_in users(:admin)

        [nil, @duplicate.id].each do |into_id|
          get new_admin_person_merge_path(@duplicate, into_id:)

          assert_redirected_to edit_admin_person_path(@duplicate)
          assert_equal "Choose someone else from the list to merge them into", flash[:alert]
        end
      end
    end
  end
end
