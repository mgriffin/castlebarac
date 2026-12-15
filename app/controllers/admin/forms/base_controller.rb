# frozen_string_literal: true

module Admin
  module Forms
    # The pages under one form. Not Admin::BaseController, which only lets
    # admins in, so each action authorizes for itself.
    class BaseController < ApplicationController
      before_action :set_form

      private

      def set_form
        @form = Form.friendly.find(params.expect(:form_id))
      end
    end
  end
end
