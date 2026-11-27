require "open3"
require "tempfile"

# Runs the real bin/commit-msg, the way the git hook and CI do.
RSpec.describe "bin/commit-msg" do
  let(:script) { File.expand_path("../../bin/commit-msg", __dir__) }

  def check(message, env = {})
    Tempfile.create("COMMIT_EDITMSG") do |file|
      file.write(message)
      file.flush
      _out, err, status = Open3.capture3(env, "ruby", script, file.path)
      [ status.success?, err ]
    end
  end

  [
    "fix(cart): keep the minimum quantity on update",
    "feat!: require a new secret to boot",
    "chore(main): release 1.1.0",
    "chore(deps): bump rails from 8.1.4 to 8.1.4.1",
    "Merge pull request #38 from DiegoRenan/share-site",
    "Revert \"fix: something\"",
    "# git comment\n\nfix(deps): update rack\n\nFree-form body.\n",
    "fix(shop): show \"Pedir de novo\" on the order page — mobile"
  ].each do |message|
    it "accepts #{message.inspect}" do
      expect(check(message).first).to be(true)
    end
  end

  it "reads non-ASCII messages under a C locale" do
    expect(check("fix(shop): show the price in R$ — mobile\n", { "LC_ALL" => "C" }).first).to be(true)
  end

  {
    "Add a Share button" => "does not match",
    "fixes: something" => "unknown type 'fixes'",
    "fix: ends with a period." => "ends with a period",
    "fix:no space" => "does not match",
    "fixup! fix: something" => "does not match",
    "fix: #{'x' * 100}" => "maximum 100",
    "# only a comment\n" => "empty message"
  }.each do |message, error|
    it "rejects #{message[0, 40].inspect}" do
      success, err = check(message)
      expect(success).to be(false)
      expect(err).to include(error)
    end
  end
end
