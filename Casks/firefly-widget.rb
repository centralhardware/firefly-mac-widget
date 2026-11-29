cask "firefly-widget" do
  version "0.1.0"
  sha256 "929b2eccc9b5a73f53c5dcbfe144b88e176fed3e0cf704736afda5f875b6bede"

  url "https://github.com/centralhardware/firefly-mac-widget/releases/download/v#{version}/FireflyWidget-#{version}.dmg"
  name "Firefly Widget"
  desc "macOS desktop widget with Firefly III account balances"
  homepage "https://github.com/centralhardware/firefly-mac-widget"

  depends_on macos: ">= :sonoma"
  depends_on arch: :arm64

  app "FireflyWidget.app"

  # Self-signed, not notarized: drop the quarantine flag so Gatekeeper lets the first launch through.
  postflight do
    system_command "/usr/bin/xattr", args: ["-dr", "com.apple.quarantine", "#{appdir}/FireflyWidget.app"]
  end

  zap trash: "~/.config/firefly-widget"
end
