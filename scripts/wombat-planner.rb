# The Homebrew cask of Planner. Its source is scripts/wombat-planner.rb in wmbt-dev/planner; each release writes it
# to Casks/wombat-planner.rb in wmbt-dev/homebrew-tap with the version and sha256 of that release.
cask "wombat-planner" do
  version "1.0"
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"

  url "https://github.com/wmbt-dev/planner/releases/download/v#{version}/Planner-#{version}.dmg"
  name "Planner"
  desc "Daily planner on the system calendars and reminders"
  homepage "https://github.com/wmbt-dev/planner"

  livecheck do
    url "https://github.com/wmbt-dev/planner/releases/download/feed/appcast.xml"
    strategy :sparkle, &:short_version
  end

  # The app updates itself with Sparkle, so brew upgrade leaves it alone.
  auto_updates true
  depends_on macos: :golden_gate

  app "Planner.app"
end
