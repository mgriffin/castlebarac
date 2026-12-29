# frozen_string_literal: true

require "test_helper"

# Builds a real backup and restores it, so it needs sqlite3, age and
# age-keygen installed
class BackupArchiveTest < ActiveSupport::TestCase
  include BackupTestHelper

  setup do
    tools = %w[sqlite3 age age-keygen]
    skip "needs #{tools.join(', ')}" unless tools.all? { system("which #{it} > /dev/null") }

    @dir = Dir.mktmpdir
    @app = File.join(@dir, "app")
    storage = File.join(@app, "storage")
    FileUtils.mkdir_p(File.join(storage, "ab/cd"))
    Backup.run!("sqlite3", File.join(storage, "production.sqlite3"),
                "PRAGMA journal_mode=WAL; CREATE TABLE people (name TEXT); INSERT INTO people VALUES ('Jane');")
    File.write(File.join(storage, "production_queue.sqlite3"), "jobs")
    File.write(File.join(storage, "ab/cd/abcdkey"), "a photo")
    File.write(File.join(@app, "REVISION"), "c308911\n")

    @key = File.join(@dir, "backup.key")
    Backup.run!("age-keygen", "-o", @key)
    @recipient = Backup.run!("age-keygen", "-y", @key).strip
  end

  teardown { FileUtils.rm_rf(@dir) if @dir }

  test "builds an encrypted backup that restores" do
    work = File.join(@dir, "work")
    FileUtils.mkdir_p(work)
    backup = Backup::Archive.new(app: @app, recipient: @recipient, work:).build(Time.zone.local(2026, 12, 29, 3, 15))

    assert_equal backup_name(29), File.basename(backup)
    assert_equal "age-encryption.org", File.binread(backup, 18)
    assert_equal [backup_name(29)], Dir.children(work)

    stub_listing("daily", [backup_name(29)])
    %w[weekly monthly].each { stub_listing(it, []) }
    stub_request(:get, zone_url("daily/#{backup_name(29)}")).to_return(body: File.binread(backup))
    into = File.join(@dir, "restored")

    Backup::Restore.new(config: backup_config, identity: @key, into:).call

    assert_equal "Jane", Backup.run!("sqlite3", File.join(into, "storage/production.sqlite3"),
                                     "SELECT name FROM people").strip
    assert_equal "a photo", File.read(File.join(into, "storage/ab/cd/abcdkey"))
    assert_not File.exist?(File.join(into, "storage/production_queue.sqlite3"))
    assert_equal "c308911\n", File.read(File.join(into, "REVISION"))
  end
end
