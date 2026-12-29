# frozen_string_literal: true

require "test_helper"

# Restoring a real backup is tested in archive_test.rb
class BackupRestoreTest < ActiveSupport::TestCase
  include BackupTestHelper

  test "won't restore over a folder that has things in it" do
    Dir.mktmpdir do |into|
      File.write(File.join(into, "production.sqlite3"), "live")

      error = assert_raises(Backup::Error) { Backup::Restore.new(config: backup_config, identity: "backup.key", into:).call }
      assert_equal "#{into} isn't empty", error.message
    end
  end
end
