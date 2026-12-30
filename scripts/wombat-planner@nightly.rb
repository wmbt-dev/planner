# The Homebrew cask of Planner's nightly builds. Its source is scripts/wombat-planner@nightly.rb in wmbt-dev/planner;
# each nightly tag writes it to Casks/wombat-planner@nightly.rb in wmbt-dev/homebrew-tap with its version and sha256.
cask "wombat-planner@nightly" do
  version "20261229-0513"
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"

  # The version is the tag without its nightly- and names the image too.
  url "https://github.com/wmbt-dev/planner/releases/download/nightly-#{version}/Planner-nightly-#{version}.dmg"
  name "Planner Nightly"
  desc "Daily planner on the system calendars and reminders"
  homepage "https://github.com/wmbt-dev/planner"

  livecheck do
    url "https://github.com/wmbt-dev/planner/releases/download/feed/appcast-nightly.xml"
    strategy :sparkle do |item|
      item.url[%r{/download/nightly-([^/]+)/}, 1]
    end
  end

  # The app updates itself with Sparkle, so brew upgrade leaves it alone.
  auto_updates true
  # The same app from the other channel.
  conflicts_with cask: "wombat-planner"
  depends_on macos: :golden_gate

  app "Planner.app"
end
