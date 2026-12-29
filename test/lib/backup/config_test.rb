# frozen_string_literal: true

require "test_helper"

class BackupConfigTest < ActiveSupport::TestCase
  test "reads KEY=value lines, skipping comments" do
    values = Backup::Config.parse(<<~ENV)
      # The zone
      BUNNY_HOST=se.storage.bunnycdn.com # Stockholm
      BUNNY_ZONE="backups"

      BACKUP_WEBHOOK_URL=https://chat.example.com/hook#room
    ENV

    assert_equal({ "BUNNY_HOST" => "se.storage.bunnycdn.com", "BUNNY_ZONE" => "backups",
                   "BACKUP_WEBHOOK_URL" => "https://chat.example.com/hook#room" }, values)
  end

  test "environment variables win over the file" do
    Tempfile.create("backup.env") do |file|
      file.write("BUNNY_ZONE=from-file\nBUNNY_HOST=host\n")
      file.flush

      config = Backup::Config.load(file.path, env: { "BUNNY_ZONE" => "from-env", "BUNNY_HOST" => "" })

      assert_equal "from-env", config.bunny_zone
      assert_equal "host", config.bunny_host
    end
  end

  test "says which setting is missing" do
    error = assert_raises(Backup::Error) { Backup::Config.new({}).bunny_password }
    assert_equal "BUNNY_PASSWORD isn't set", error.message
  end

  test "has no webhook until it's set" do
    assert_nil Backup::Config.new({}).webhook_url
    assert_nil Backup::Config.new({ "BACKUP_WEBHOOK_URL" => "" }).webhook_url
    assert_equal "https://chat.example.com/hook",
                 Backup::Config.new({ "BACKUP_WEBHOOK_URL" => "https://chat.example.com/hook" }).webhook_url
  end
end
