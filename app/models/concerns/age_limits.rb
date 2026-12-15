# frozen_string_literal: true

# A minimum and maximum age, as an athlete's age on 31 December like
# Athletics Ireland age groups. Staff see them as age groups: an age of 11
# is U12.
module AgeLimits
  extend ActiveSupport::Concern

  # e.g. "U12" for an age of 11, or "Senior"
  def self.age_group_name(age)
    age >= Competitor::SENIOR_AGE ? "Senior" : "U#{age + 1}"
  end

  # U7 to U20, as [label, age]
  AGE_GROUPS = (6..19).map { [age_group_name(it), it] }.freeze

  included do
    validates :min_age, :max_age, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true
    validate :age_limits_in_order
  end

  # Anyone whose age isn't known is allowed
  def age_allowed?(age)
    return true if age.nil?
    return false if min_age && age < min_age

    !(max_age && age > max_age)
  end

  def age_limited?
    min_age.present? || max_age.present?
  end

  # e.g. "U12 and up", "U11 to U14", "Up to U10"
  def age_limits_label
    return unless age_limited?
    return "Up to #{age_group_name(max_age)}" if min_age.nil?
    return "#{age_group_name(min_age)} and up" if max_age.nil?
    return age_group_name(min_age) if min_age == max_age

    "#{age_group_name(min_age)} to #{age_group_name(max_age)}"
  end

  private

  def age_group_name(age) = AgeLimits.age_group_name(age)

  def age_limits_in_order
    return if min_age.blank? || max_age.blank? || min_age <= max_age

    errors.add(:max_age, :less_than_min_age)
  end
end
