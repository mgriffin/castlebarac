# frozen_string_literal: true

module Admin
  module Forms
    # Starting a new form from an old one
    class CopiesController < BaseController
      def create
        authorize [:admin, @form], :copy?

        copy = @form.copy(created_by: current_user)
        redirect_to edit_admin_form_path(copy), notice: t(".notice", title: @form.title)
      end
    end
  end
end
