# frozen_string_literal: true

module Backup
  # One night's backup: build it, upload it to daily/ (and weekly/ on
  # Sundays, monthly/ on the 1st), remove the oldest, and say how it went
  class Nightly
    def initialize(config:, app:, time: Time.now.getlocal, notifier: Notifier.new(config.webhook_url))
      @config = config
      @app = app
      @time = time
      @notifier = notifier
    end

    def folders
      ["daily", ("weekly" if @time.sunday?), ("monthly" if @time.day == 1)].compact
    end

    # True if it worked
    def call
      @step = "starting"
      storage = @config.storage
      Dir.mktmpdir("backup-", work_root) do |work|
        file = step("building it") { Archive.new(app: @app, recipient: @config.age_recipient, work:).build(@time) }
        name = File.basename(file)
        step("uploading it") { folders.each { storage.upload(file, "#{it}/#{name}") } }
        # Only once the upload worked, so a failing backup never removes good ones
        step("removing old backups") { folders.each { storage.prune(it, keep: KEEP.fetch(it)) } }
        @notifier.say("💾 Backup done: #{name}, #{megabytes(file)} MB, in #{folders.join(' and ')}")
      end
      true
    rescue StandardError => e
      @notifier.say("❌ Backup failed while #{@step}: #{e.message}")
      false
    end

    private

    def step(name)
      @step = name
      yield
    end

    # Next to the storage folder, so the unencrypted copy never leaves the
    # app's own disk
    def work_root
      root = File.join(File.dirname(File.realpath(File.join(@app, "storage"))), "tmp")
      FileUtils.mkdir_p(root, mode: 0o700)
      root
    end

    def megabytes(file) = (File.size(file) / 1_000_000.0).round(1)
  end
end
