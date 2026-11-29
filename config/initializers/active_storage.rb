# frozen_string_literal: true

# Only staff write rich text, so only they need to upload files for it
Rails.application.config.to_prepare do
  ActiveStorage::DirectUploadsController.before_action do
    head :forbidden unless current_user&.staff?
  end
end
