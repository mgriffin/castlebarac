# frozen_string_literal: true

require Rails.root.join("lib/backup/backup").to_s

# A storage zone and the settings to reach it, for the backup tests
module BackupTestHelper
  HOST = "se.storage.example.com"
  ZONE = "test-zone"
  WEBHOOK_URL = "https://chat.example.com/hook"

  def backup_config
    Backup::Config.new(
      "BUNNY_HOST" => HOST, "BUNNY_ZONE" => ZONE, "BUNNY_PASSWORD" => "zone-password",
      "AGE_RECIPIENT" => "age1test", "BACKUP_WEBHOOK_URL" => WEBHOOK_URL
    )
  end

  def zone_url(path) = "https://#{HOST}/#{ZONE}/#{path}"

  def stub_listing(folder, names)
    stub_request(:get, zone_url("#{folder}/"))
      .to_return(body: names.map { { ObjectName: it, IsDirectory: false } }.to_json)
  end

  def backup_name(day) = "castlebarac-202612#{format('%02d', day)}T0315.tar.gz.age"
end
