# The Homebrew cask of Planner. Its source is scripts/wombat-planner.rb in wmbt-dev/planner; each v tag writes it
# to Casks/wombat-planner.rb in wmbt-dev/homebrew-tap with the version and sha256 of that release.
cask "wombat-planner" do
  version "1.0"
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"

  # The version is the tag without its v, and the image carries only the numbers: v1.0-alpha.5 has Planner-1.0.dmg.
  url "https://github.com/wmbt-dev/planner/releases/download/v#{version}/Planner-#{version.sub(/-.*/, "")}.dmg"
  name "Planner"
  desc "Daily planner on the system calendars and reminders"
  homepage "https://github.com/wmbt-dev/planner"

  livecheck do
    url "https://github.com/wmbt-dev/planner/releases/download/feed/appcast.xml"
    strategy :sparkle do |item|
      item.url[%r{/download/v([^/]+)/}, 1]
    end
  end

  # The app updates itself with Sparkle, so brew upgrade leaves it alone.
  auto_updates true
  # The same app from the other channel.
  conflicts_with cask: "wombat-planner@nightly"
  depends_on macos: :golden_gate

  app "Planner.app"
end
