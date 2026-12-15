# frozen_string_literal: true

# Open forms are for everyone. Staff can also see forms that aren't open,
# to try them out.
class FormPolicy < ApplicationPolicy
  def show?
    record.accepting_responses? || staff?
  end

  def thanks? = true

  def respond?
    record.accepting_responses? && (user.present? || !record.sign_in_required?)
  end
end
