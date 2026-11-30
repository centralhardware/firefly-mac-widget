# Firefly Widget

A macOS WidgetKit widget with [Firefly III](https://www.firefly-iii.org/) asset account balances and net worth
(small / medium / large).

## Install

```sh
brew tap centralhardware/firefly-mac-widget https://github.com/centralhardware/firefly-mac-widget
# The cask is self-signed, not notarized: Homebrew refuses it until the tap is trusted.
brew trust centralhardware/firefly-mac-widget
brew install --cask firefly-widget
```

Open **Firefly Widget** once, enter the server URL and a personal access token, then press **Save & Test**.
The accounts then appear as a checklist: uncheck any you don't want listed in the widget (they still count toward
net worth). Changes save and reload the widget right away.
Add the widget from the desktop (right-click → Edit Widgets → Firefly Balances).

### Trust the signature

The app is signed with the self-signed `LocalCodeSign` certificate and isn't notarized, so macOS needs to be
told to trust it:

1. **Gatekeeper.** The cask clears the quarantine flag itself. If you installed from the dmg by hand, run
   `xattr -dr com.apple.quarantine /Applications/FireflyWidget.app`, or right-click the app → Open once.
2. **Code-signing trust.** Pull the certificate out of the app and trust it for code signing. It's the same
   key as the other Mac tools, so this is a one-time step per Mac:

   ```sh
   cd /tmp && codesign -d --extract-certificates /Applications/FireflyWidget.app
   sudo security add-trusted-cert -d -r trustRoot -p codeSign \
     -k /Library/Keychains/System.keychain codesign0
   ```

3. **Check that the widget is registered.** Launch the app once, then run:

   ```sh
   pluginkit -m -v -i me.centralhardware.fireflywidget.balance
   ```

   A line starting with `+` means it's registered. If nothing is listed, run
   `pluginkit -a /Applications/FireflyWidget.app/Contents/PlugIns/BalanceWidget.appex`, then log out and back in.

The config lives in `~/.config/firefly-widget/config.json` (mode 600). The widget reads that file through a
read-only sandbox exception, because the app is self-signed and can't use app groups or a shared keychain.
Balances in other currencies are converted to the display currency with daily rates from open.er-api.com.
The widget refreshes about every 15 minutes, which is as often as WidgetKit allows.

## Build

CI builds on every push (`macos-15`) and uploads the dmg as an artifact. The build is signed with the shared
`LocalCodeSign` certificate from the `MACOS_CERT_P12` / `MACOS_CERT_PASSWORD` secrets. Pushing a `v*` tag
makes a release and opens a PR that bumps the cask.

Locally: `brew install xcodegen create-dmg && ./build-app.sh`
