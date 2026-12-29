# frozen_string_literal: true

require_relative "boot"

require "rails"
# The frameworks the site uses. Action Cable and Action Mailbox are left out.
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "active_storage/engine"
require "action_controller/railtie"
require "action_mailer/railtie"
require "action_text/engine"
require "action_view/railtie"
require "rails/test_unit/railtie"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Castlebarac
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Lexxy would otherwise take over every rich text field. It's only used
    # when the lexxy flag is on, see RichTextEditorHelper.
    config.lexxy.override_action_text_defaults = false

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    # `backup` is plain Ruby for bin/backup, which runs without Rails.
    config.autoload_lib(ignore: %w[assets backup tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")
    # config.action_mailer.delivery_method = :smtp

    ### For Pundit
    config.action_dispatch.rescue_responses["Pundit::NotAuthorizedError"] = :not_found

    # Show errors in the site's own pages, not the static ones in public/
    config.exceptions_app = ->(env) { ErrorsController.action(:show).call(env) }
  end

  # Competition entries and payments. Turn on for individual users in
  # Flipper to try them out before opening them to everyone.
  def self.competition_entries?(user = nil)
    Flipper.enabled?("comp-entries", user)
  end

  # Forms that staff build and anyone can fill in. Turn on for individual
  # users in Flipper to try them out before opening them to everyone.
  def self.forms?(user = nil)
    Flipper.enabled?("forms", user)
  end

  # The Lexxy rich text editor, being tried out in place of rhino-editor.
  # Turn on for individual users in Flipper.
  def self.lexxy?(user = nil)
    Flipper.enabled?("lexxy", user)
  end

  # The events list with what's coming up in a green panel and past events
  # greyed out, being tried out. Turn on for individual users in Flipper.
  def self.events_panel?(user = nil)
    Flipper.enabled?("events-panel", user)
  end
end
