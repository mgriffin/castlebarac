# frozen_string_literal: true

require "fileutils"
require "open3"
require "tmpdir"

# Nightly encrypted backups of the database and uploads, kept in a bunny.net
# storage zone. It's plain Ruby, so bin/backup runs without booting Rails and
# still works when the app doesn't. See docs/backups.md.
module Backup
  # e.g. castlebarac-20261229T0315.tar.gz.age
  NAME = /\Acastlebarac-\d{8}T\d{4}\.tar\.gz\.age\z/

  # The database that's backed up, in storage/. The others hold nothing
  # that needs keeping.
  DATABASE = "production.sqlite3"

  # How many backups each folder keeps
  KEEP = { "daily" => 14, "weekly" => 8, "monthly" => 12 }.freeze

  class Error < StandardError; end

  # Runs a command, and raises with what it said if it fails
  def self.run!(*command)
    output, status = Open3.capture2e(*command)
    raise Error, "#{command.first} failed: #{output.strip}" unless status.success?

    output
  end

  def self.check_database!(path)
    raise Error, "there's no database at #{path}" unless File.file?(path)

    result = run!("sqlite3", path, "PRAGMA integrity_check").strip
    raise Error, "the database at #{path} isn't sound: #{result}" unless result == "ok"
  end
end

require_relative "config"
require_relative "storage"
require_relative "archive"
require_relative "notifier"
require_relative "nightly"
require_relative "restore"
