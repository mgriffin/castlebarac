# frozen_string_literal: true

module Backup
  # The settings, from KEY=value lines in backup.env. Environment variables
  # of the same names win, e.g. to restore on a laptop without the file.
  class Config
    KEYS = %w[BUNNY_HOST BUNNY_ZONE BUNNY_PASSWORD AGE_RECIPIENT BACKUP_WEBHOOK_URL].freeze
    DEFAULT_FILE = "/var/castlebarac/shared/backup.env"

    def self.load(path = ENV.fetch("BACKUP_ENV_FILE", DEFAULT_FILE), env: ENV)
      from_file = File.exist?(path) ? parse(File.read(path)) : {}
      new(from_file.merge(env.to_h.slice(*KEYS).reject { |_, value| value.empty? }))
    end

    # Blank lines and # comments are skipped, and so is anything after a #
    # that follows a space. Values can be in double quotes.
    def self.parse(text)
      text.each_line.filter_map do |line|
        line = line.sub(/\s#.*/, "").strip
        next if line.empty? || line.start_with?("#")

        key, value = line.split("=", 2)
        [key.strip, value.to_s.strip.delete_prefix('"').delete_suffix('"')]
      end.to_h
    end

    def initialize(values)
      @values = values
    end

    def bunny_host = fetch("BUNNY_HOST")
    def bunny_zone = fetch("BUNNY_ZONE")
    def bunny_password = fetch("BUNNY_PASSWORD")
    def age_recipient = fetch("AGE_RECIPIENT")

    # Nil when it isn't set, so messages are only printed
    def webhook_url
      url = @values["BACKUP_WEBHOOK_URL"].to_s
      url unless url.empty?
    end

    def storage
      Storage.new(host: bunny_host, zone: bunny_zone, password: bunny_password)
    end

    private

    def fetch(key)
      value = @values[key].to_s
      raise Error, "#{key} isn't set" if value.empty?

      value
    end
  end
end
