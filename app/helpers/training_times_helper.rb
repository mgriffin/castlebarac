# frozen_string_literal: true

module TrainingTimesHelper
  # Age groups go by age on 31 December, so U12s are 11 this year
  def birth_year(under, on: Date.current)
    on.year - (under - 1)
  end
end
