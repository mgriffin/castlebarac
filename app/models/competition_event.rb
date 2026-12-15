# frozen_string_literal: true

class CompetitionEvent < ApplicationRecord
  include AgeLimits

  GENDERS = Competitor::GENDERS

  # Hurdles, throws and jumps that need a club coach's OK, going by the name
  CONFIRMATION_EVENTS = /hurdle|\d\s*mH\b|shot|discus|javelin|hammer|high\s*jump|\bHJ\b|pole\s*vault/i

  belongs_to :competition
  has_many :entry_lines, dependent: :restrict_with_error

  validates :name, presence: true
  validates :gender, inclusion: { in: GENDERS }, allow_blank: true

  before_validation :ages_from_age_group
  before_validation { self.gender = gender.presence }
  # Admins can untick it afterwards if it doesn't apply
  before_validation(on: :create) { self.requires_confirmation ||= confirmation_expected? }

  def eligible?(person)
    ineligibility_reason(person).nil?
  end

  # Why the person can't enter, or nil if they can
  def ineligibility_reason(person)
    return :missing_details unless person.entry_details_complete?
    return :gender if gender.present? && person.gender != gender

    age_reason(person.age_on(competition.age_reference_date))
  end

  def confirmation_expected?
    name.to_s.match?(CONFIRMATION_EVENTS)
  end

  def earliest_birth_year
    competition.age_reference_date.year - max_age if max_age
  end

  def latest_birth_year
    competition.age_reference_date.year - min_age if min_age
  end

  private

  def age_reason(age)
    return :too_young if min_age && age < min_age

    :too_old if max_age && age > max_age
  end

  # "U12" means the athlete is 11 on 31 December, unless the ages are given
  def ages_from_age_group
    return if min_age.present? || max_age.present?

    under = age_group.to_s[/\AU(\d+)\z/i, 1]
    return unless under

    self.min_age = self.max_age = under.to_i - 1
  end
end
