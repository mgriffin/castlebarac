# frozen_string_literal: true

require "test_helper"

class BackupNotifierTest < ActiveSupport::TestCase
  include BackupTestHelper

  setup { @out = StringIO.new }

  test "prints the message and sends it to Prosody" do
    hook = stub_request(:post, WEBHOOK_URL)
           .with(body: { text: "💾 Backup done", username: "castlebarac.ie backups" }.to_json,
                 headers: { "Content-Type" => "application/json" })

    Backup::Notifier.new(WEBHOOK_URL, out: @out).say("💾 Backup done")

    assert_requested hook
    assert_equal "💾 Backup done\n", @out.string
  end

  test "tries again, then gives up without raising" do
    hook = stub_request(:post, WEBHOOK_URL).to_return(status: 503).then.to_timeout

    Backup::Notifier.new(WEBHOOK_URL, attempts: 2, wait: 0, out: @out).say("❌ Backup failed")

    assert_requested hook, times: 2
    assert_includes @out.string, "Couldn't send that to Prosody"
  end

  test "only prints without a webhook" do
    Backup::Notifier.new(nil, out: @out).say("💾 Backup done")

    assert_equal "💾 Backup done\n", @out.string
  end
end
