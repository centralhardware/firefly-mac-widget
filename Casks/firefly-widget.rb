cask "firefly-widget" do
  version "0.2.0"
  sha256 "8a2b7e208f52db3f48032dc3d35506b20cf9f5a338e1292ca1b0fb930629836e"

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
