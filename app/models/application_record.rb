# frozen_string_literal: true

class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class

  # Every change is posted to the site activity room (see SiteActivity),
  # except to these fields. Models add any of theirs that aren't worth it.
  class_attribute :site_activity_ignored_fields, default: %w[created_at updated_at]

  # Models leave out any changes they post their own way, or not at all
  class_attribute :site_activity_actions, default: %i[create update destroy]

  after_create_commit(if: -> { site_activity_actions.include?(:create) }) { SiteActivity.record(self, :create) }
  after_update_commit(if: -> { site_activity_actions.include?(:update) }) { SiteActivity.record(self, :update) }
  after_destroy_commit(if: -> { site_activity_actions.include?(:destroy) }) { SiteActivity.record(self, :destroy) }
end
