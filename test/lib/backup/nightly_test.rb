# frozen_string_literal: true

require "test_helper"

class BackupNightlyTest < ActiveSupport::TestCase
  include BackupTestHelper

  # Records what it was asked to do
  class FakeStorage
    attr_reader :uploads, :pruned

    def initialize(fail_upload: false)
      @fail_upload = fail_upload
      @uploads = []
      @pruned = []
    end

    def upload(_file, path)
      raise Backup::Error, "bunny.net said 401 to PUT #{path}" if @fail_upload

      @uploads << path
    end

    def prune(folder, keep:) = @pruned << [folder, keep]
  end

  setup do
    @app = Dir.mktmpdir
    FileUtils.mkdir_p(File.join(@app, "storage"))
    @messages = []
    @notifier = Struct.new(:messages) { def say(text) = messages << text }.new(@messages)
    Backup::Archive.any_instance.stubs(:build).returns(fake_backup)
  end

  teardown { FileUtils.rm_rf(@app) }

  test "uploads to daily on an ordinary night, then prunes" do
    storage = FakeStorage.new

    assert nightly(Time.zone.local(2026, 12, 29, 3, 15), storage:).call
    assert_equal ["daily/#{backup_name(29)}"], storage.uploads
    assert_equal [["daily", 14]], storage.pruned
    assert_equal ["💾 Backup done: #{backup_name(29)}, 0.0 MB, in daily"], @messages
  end

  test "also keeps Sunday's as a weekly and the 1st's as a monthly" do
    assert_equal %w[daily weekly], nightly(Time.zone.local(2026, 12, 27)).folders
    assert_equal %w[daily monthly], nightly(Time.zone.local(2026, 12, 1)).folders
    assert_equal %w[daily weekly monthly], nightly(Time.zone.local(2026, 11, 1)).folders
  end

  test "says what failed, and removes nothing when the upload fails" do
    storage = FakeStorage.new(fail_upload: true)

    assert_not nightly(Time.zone.local(2026, 12, 29), storage:).call
    assert_empty storage.pruned
    assert_equal ["❌ Backup failed while uploading it: bunny.net said 401 to PUT daily/#{backup_name(29)}"], @messages
  end

  test "says when a setting is missing" do
    assert_not Backup::Nightly.new(config: Backup::Config.new({}), app: @app, notifier: @notifier).call
    assert_equal ["❌ Backup failed while starting: BUNNY_HOST isn't set"], @messages
  end

  private

  def fake_backup
    path = File.join(Dir.mktmpdir, backup_name(29))
    File.write(path, "encrypted")
    path
  end

  def nightly(time, storage: FakeStorage.new)
    config = backup_config
    config.stubs(:storage).returns(storage)
    Backup::Nightly.new(config:, app: @app, time:, notifier: @notifier)
  end
end
