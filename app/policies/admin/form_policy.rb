# frozen_string_literal: true

module Admin
  # Every member of staff can build forms and see what people sent
  class FormPolicy < ApplicationPolicy
    def index? = staff?
    def show? = staff?
    def create? = staff?
    def update? = staff?
    def destroy? = staff?
    def open_responses? = staff?
    def close_responses? = staff?
    def responses? = staff?
    def destroy_response? = staff?
    def copy? = staff?
  end
end
