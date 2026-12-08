# frozen_string_literal: true

module Admin
  module People
    # Merges a duplicate person into another, from the duplicate's edit page.
    # The new page shows the two side by side before anything changes.
    class MergesController < BaseController
      before_action :set_people

      def new
        return if @keep && @keep != @duplicate

        redirect_to edit_admin_person_path(@duplicate), alert: t(".choose_someone")
      end

      def create
        PersonMerger.merge!(keep: @keep, duplicate: @duplicate)
        redirect_to edit_admin_person_path(@keep), status: :see_other,
                                                   notice: t(".merged", duplicate: @duplicate.fullname,
                                                                        keep: @keep.fullname)
      rescue PersonMerger::Error, ActiveRecord::RecordInvalid, ActiveRecord::RecordNotDestroyed => e
        redirect_to new_admin_person_merge_path(@duplicate, into_id: @keep.id), status: :see_other,
                                                                                alert: e.message
      end

      private

      def set_people
        @duplicate = Person.find_by!(slug: params.expect(:person_id))
        @keep = Person.find_by(id: params[:into_id].presence)
        head :not_found if @keep.nil? && action_name == "create"
      end
    end
  end
end
