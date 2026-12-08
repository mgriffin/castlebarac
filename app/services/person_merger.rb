# frozen_string_literal: true

# Merges a duplicate person into the one to keep, for admins tidying up
# people who were added twice, e.g. by two results uploads. Run it from the
# console:
#
#   keep = Person.find_by!(slug: "lucy-o-keeffe")
#   duplicate = Person.find_by!(slug: "lucy-o-keeffe-2")
#   PersonMerger.merge!(keep:, duplicate:)
#
# Everything that hangs off the duplicate moves to the person kept: results,
# time trial times, teams, club membership years, parents and children,
# claims, competition entries and the account. Blank details on the person
# kept (year of birth, gender, AAI number) are filled in from the duplicate,
# then the duplicate is deleted. Nothing changes if it raises.
#
# Records are moved with update_all, so a merge posts one message to the
# site activity room rather than one for every result. Anything that would
# break a unique index is checked or left out first.
# rubocop:disable-next Rails/SkipsModelValidations
module PersonMerger
  class Error < StandardError; end

  def self.merge!(keep:, duplicate:, by: "console")
    raise Error, "Those are the same person" if keep == duplicate

    SiteActivity.collect(actor: -> { by }) do
      keep.transaction do
        keep.reload
        duplicate.reload
        check!(keep, duplicate)

        move_records(keep, duplicate)
        move_relationships(keep, duplicate)
        move_details(keep, duplicate)
      end
    end
    keep
  end

  def self.check!(keep, duplicate)
    if keep.user_id && duplicate.user_id
      raise Error, "Both have an account, so an account would be lost. Unlink one first."
    end

    clashes = duplicate.entry_lines.where(competition_event_id: keep.entry_lines.select(:competition_event_id))
    raise Error, "Both are entered in the same competition event" if clashes.exists?
  end

  def self.move_records(keep, duplicate)
    duplicate.results.update_all(person_id: keep.id)
    duplicate.tt_times.update_all(person_id: keep.id)
    duplicate.entry_lines.update_all(person_id: keep.id)
    duplicate.person_claims.update_all(person_id: keep.id)

    move_unless_kept(duplicate.memberships, :team_id, keep.memberships, person_id: keep.id)
    move_unless_kept(duplicate.club_memberships, :year, keep.club_memberships, person_id: keep.id)
    move_unless_kept(duplicate.child_claims.pending, :user_id,
                     keep.child_claims.pending, child_id: keep.id)
    duplicate.child_claims.not_pending.update_all(child_id: keep.id)
  end

  # Moves the records unless the person kept already has one for the same
  # thing, e.g. the same team. Those are left to be deleted with the duplicate.
  def self.move_unless_kept(records, column, kept, change)
    records.where.not(column => kept.select(column)).update_all(change)
  end

  # Parents and children, leaving out links the person kept already has and
  # any link between the two of them
  def self.move_relationships(keep, duplicate)
    ids = [keep.id, duplicate.id]
    duplicate.parent_child_relationships
             .where.not(parent_id: ids)
             .where.not(parent_id: keep.parent_child_relationships.select(:parent_id))
             .update_all(child_id: keep.id)
    duplicate.child_parent_relationships
             .where.not(child_id: ids)
             .where.not(child_id: keep.child_parent_relationships.select(:child_id))
             .update_all(parent_id: keep.id)
  end

  def self.move_details(keep, duplicate)
    details = %i[year gender aai_number user_id].index_with { duplicate[it] }
                                                .select { |field, value| keep[field].blank? && value.present? }

    # Whatever's left (records the person kept already had) goes with it
    duplicate.reload.destroy!
    keep.update!(details) if details.any?
  end
end
