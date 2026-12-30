# frozen_string_literal: true

require "json"
require "net/http"

module Backup
  # Says how a backup went: printed, and sent to an XMPP room through
  # Prosody's mod_slack_webhooks, like SiteActivityJob
  class Notifier
    def initialize(url, attempts: 3, wait: 60, out: $stdout)
      @url = url
      @attempts = attempts
      @wait = wait
      @out = out
    end

    # Never raises: a message that can't be sent mustn't fail the backup
    def say(text)
      @out.puts(text)
      return if @url.nil?

      sent = @attempts.times.any? do |attempt|
        sleep(@wait) unless attempt.zero?
        post(text)
      end
      @out.puts("Couldn't send that to Prosody") unless sent
    end

    private

    def post(text)
      # mod_slack_webhooks only accepts exactly this content type
      response = Net::HTTP.post(URI(@url), { text:, username: "castlebarac.ie backups" }.to_json,
                                "Content-Type" => "application/json")
      response.is_a?(Net::HTTPSuccess)
    rescue StandardError
      false
    end
  end
end
