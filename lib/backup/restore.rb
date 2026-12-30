# frozen_string_literal: true

module Backup
  # Downloads a backup, decrypts it with the private key and unpacks it into
  # an empty folder, then checks the database. Putting it in place is left to
  # whoever runs it: see docs/backups.md.
  class Restore
    def initialize(config:, identity:, into:)
      @storage = config.storage
      @identity = identity
      @into = into
    end

    # Every backup, as folder/name, oldest first in each folder
    def available
      KEEP.keys.flat_map { |folder| @storage.list(folder).map { "#{folder}/#{it}" } }
    end

    # Takes folder/name, a name from any folder, or nil for the newest daily
    # backup. Returns the folder it unpacked into.
    def call(name = nil)
      raise Error, "#{@into} isn't empty" if Dir.exist?(@into) && !Dir.empty?(@into)
      raise Error, "there's no private key at #{@identity}" unless File.file?(@identity)

      path = find(name)
      Dir.mktmpdir("restore-") do |work|
        encrypted = File.join(work, File.basename(path))
        @storage.download(path, encrypted)
        tarball = File.join(work, "backup.tar.gz")
        Backup.run!("age", "-d", "-i", @identity, "-o", tarball, encrypted)
        FileUtils.mkdir_p(@into)
        Backup.run!("tar", "-xzf", tarball, "-C", @into)
      end
      Backup.check_database!(File.join(@into, "storage", DATABASE))
      @into
    end

    private

    def find(name)
      return name if name&.include?("/")

      backups = available
      found = name ? backups.find { File.basename(it) == name } : backups.grep(%r{\Adaily/}).last
      found || raise(Error, name ? "there's no backup called #{name}" : "there are no daily backups")
    end
  end
end
