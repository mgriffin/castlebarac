# frozen_string_literal: true

require "test_helper"

class BackupStorageTest < ActiveSupport::TestCase
  include BackupTestHelper

  setup { @storage = backup_config.storage }

  test "uploads with the password and a checksum" do
    Tempfile.create("backup") do |file|
      file.write("encrypted")
      file.flush
      upload = stub_request(:put, zone_url("daily/#{backup_name(29)}"))
               .with(body: "encrypted", headers: { "AccessKey" => "zone-password",
                                                   "Checksum" => Digest::SHA256.hexdigest("encrypted").upcase })
               .to_return(status: 201)

      @storage.upload(file.path, "daily/#{backup_name(29)}")

      assert_requested upload
    end
  end

  test "lists only backups, oldest first" do
    stub_request(:get, zone_url("daily/")).to_return(body: [
      { ObjectName: backup_name(29), IsDirectory: false },
      { ObjectName: "notes.txt", IsDirectory: false },
      { ObjectName: "old", IsDirectory: true },
      { ObjectName: backup_name(3), IsDirectory: false }
    ].to_json)

    assert_equal [backup_name(3), backup_name(29)], @storage.list("daily")
  end

  test "a folder that isn't there yet is empty" do
    stub_request(:get, zone_url("monthly/")).to_return(status: 404)

    assert_empty @storage.list("monthly")
  end

  test "removes all but the newest backups" do
    stub_listing("daily", (1..16).map { backup_name(it) }.shuffle)
    deletes = [1, 2].map { stub_request(:delete, zone_url("daily/#{backup_name(it)}")) }

    assert_equal [backup_name(2), backup_name(1)], @storage.prune("daily", keep: 14)
    deletes.each { assert_requested it }
  end

  test "keeps everything when there aren't too many" do
    stub_listing("weekly", [backup_name(1)])

    assert_empty @storage.prune("weekly", keep: 8)
  end

  test "raises when bunny.net says no" do
    stub_request(:get, zone_url("daily/")).to_return(status: 401)

    error = assert_raises(Backup::Error) { @storage.list("daily") }
    assert_equal "bunny.net said 401 to GET /#{ZONE}/daily/", error.message
  end

  test "downloads to a file" do
    stub_request(:get, zone_url("daily/#{backup_name(29)}")).to_return(body: "encrypted")

    Dir.mktmpdir do |dir|
      @storage.download("daily/#{backup_name(29)}", File.join(dir, "backup"))

      assert_equal "encrypted", File.read(File.join(dir, "backup"))
    end
  end
end
