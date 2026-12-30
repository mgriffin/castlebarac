# frozen_string_literal: true

module Backup
  # Builds one encrypted backup: a tarball holding the database, the uploads
  # under storage/, and the app's REVISION, encrypted with age
  class Archive
    def initialize(app:, recipient:, work:)
      @app = app
      @recipient = recipient
      @work = work
    end

    # Returns the path of the encrypted backup
    def build(time)
      stage = File.join(@work, "castlebarac")
      FileUtils.mkdir_p(File.join(stage, "storage"))
      copy_database(File.join(stage, "storage", DATABASE))
      link_uploads(File.join(stage, "storage"))
      File.write(File.join(stage, "REVISION"), "#{revision}\n")

      tarball = File.join(@work, "backup.tar.gz")
      Backup.run!("tar", "-czf", tarball, "-C", stage, ".")
      encrypted = File.join(@work, "castlebarac-#{time.strftime('%Y%m%dT%H%M')}.tar.gz.age")
      Backup.run!("age", "-r", @recipient, "-o", encrypted, tarball)
      encrypted
    ensure
      FileUtils.rm_rf([stage, tarball].compact)
    end

    private

    def storage = File.join(@app, "storage")

    # SQLite's own backup makes a sound copy while the app is writing to it,
    # including what's still in the WAL. Copying the file might not.
    def copy_database(to)
      from = File.join(storage, DATABASE)
      raise Error, "there's no database at #{from}" unless File.file?(from)

      Backup.run!("sqlite3", from, ".backup '#{to}'")
      Backup.check_database!(to)
    end

    # Uploads never change once they're written, so hard links are as good as
    # copies, and quicker
    def link_uploads(into)
      upload_paths.each do |path|
        to = File.join(into, path)
        FileUtils.mkdir_p(File.dirname(to))
        begin
          FileUtils.ln(File.join(storage, path), to)
        rescue SystemCallError
          FileUtils.cp(File.join(storage, path), to)
        end
      end
    end

    # The uploads, as paths inside storage. Not the databases.
    def upload_paths
      Dir.glob("**/*", base: storage).reject { it.include?(".sqlite3") }.select { File.file?(File.join(storage, it)) }
    end

    def revision
      File.read(File.join(@app, "REVISION")).strip
    rescue SystemCallError
      "unknown"
    end
  end
end
