# frozen_string_literal: true

# Turns the forms flag on for every test in the class
module FormsFlag
  extend ActiveSupport::Concern

  included do
    setup { Flipper.enable("forms") }
  end
end
