# frozen_string_literal: true

require "test_helper"

# The other backup tests run inside Rails, so they'd miss code in lib/backup
# that only works with ActiveSupport loaded. This runs bin/backup as cron
# does, in a plain Ruby with nothing set.
class BinBackupTest < ActiveSupport::TestCase
  test "runs without Rails" do
    output, status = Open3.capture2e({ "BACKUP_ENV_FILE" => "/nonexistent/backup.env" },
                                     RbConfig.ruby, Rails.root.join("bin/backup").to_s, unsetenv_others: true)

    assert_equal 1, status.exitstatus
    assert_equal "❌ Backup failed while starting: BUNNY_HOST isn't set\n", output
  end
end
