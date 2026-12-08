# frozen_string_literal: true

require "test_helper"

class PersonMergerTest < ActiveSupport::TestCase
  setup do
    @keep = Person.create!(firstname: "Lucy", surname: "O'Keeffe")
    @duplicate = Person.create!(firstname: "Lucy", surname: "O'Keeffe", year: "2014", gender: "F")
    @race = events(:first).races.create!(name: "U12 Girls")
  end

  test "moves results and time trial times and deletes the duplicate" do
    kept_result = @race.results.create!(name: "Lucy O'Keeffe", position: 2, person: @keep)
    result = @race.results.create!(name: "Lucy O'KEEFFE", position: 1, person: @duplicate)
    trial = TimeTrial.create!(recorded_at: Date.current, distance: 1000)
    time = trial.tt_times.create!(person: @duplicate, seconds: 300)

    PersonMerger.merge!(keep: @keep, duplicate: @duplicate)

    assert_equal [kept_result, result].sort, @keep.results.sort
    assert_equal [time], @keep.tt_times
    assert_not Person.exists?(@duplicate.id)
  end

  test "fills in the blank details from the duplicate" do
    @keep.update!(gender: "M")

    PersonMerger.merge!(keep: @keep, duplicate: @duplicate)

    assert_equal "2014", @keep.reload.year
    assert_equal "M", @keep.gender
  end

  test "moves the account and the AAI number" do
    @duplicate.update!(user: users(:bugs).tap { it.person&.update!(user: nil) }, aai_number: "12345")

    PersonMerger.merge!(keep: @keep, duplicate: @duplicate)

    assert_equal users(:bugs), @keep.reload.user
    assert_equal "12345", @keep.aai_number
  end

  test "keeps one of each team and club membership year" do
    team = teams(:admins)
    @keep.memberships.create!(team:)
    @duplicate.memberships.create!(team:)
    @keep.club_memberships.create!(year: 2025)
    @duplicate.club_memberships.create!(year: 2025)
    @duplicate.club_memberships.create!(year: 2026)

    PersonMerger.merge!(keep: @keep, duplicate: @duplicate)

    assert_equal [team], @keep.teams
    assert_equal [2025, 2026], @keep.member_years
  end

  test "moves parents and children without doubling them up or linking the two" do
    parent = people(:bugsbunny)
    child = people(:ciara)
    PersonRelationship.create!(parent:, child: @keep)
    PersonRelationship.create!(parent:, child: @duplicate)
    PersonRelationship.create!(parent: @duplicate, child:)
    PersonRelationship.create!(parent: @duplicate, child: @keep)

    PersonMerger.merge!(keep: @keep, duplicate: @duplicate)

    assert_equal [parent], @keep.parents.reload
    assert_equal [child], @keep.children.reload
  end

  test "won't merge two people who both have an account" do
    @keep.update!(user: users(:admin).tap { it.person&.update!(user: nil) })
    @duplicate.update!(user: users(:bugs).tap { it.person&.update!(user: nil) })

    error = assert_raises(PersonMerger::Error) { PersonMerger.merge!(keep: @keep, duplicate: @duplicate) }

    assert_match(/Both have an account/, error.message)
    assert Person.exists?(@duplicate.id)
  end

  test "won't merge a person into themselves" do
    assert_raises(PersonMerger::Error) { PersonMerger.merge!(keep: @keep, duplicate: @keep) }
  end
end
