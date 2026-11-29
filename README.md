# Firefly Widget

A macOS WidgetKit widget with [Firefly III](https://www.firefly-iii.org/) asset account balances and net worth
(small / medium / large).

## Install

```sh
brew tap centralhardware/firefly-mac-widget https://github.com/centralhardware/firefly-mac-widget
brew install --cask firefly-widget
```

Open **Firefly Widget** once, enter the server URL and a personal access token, then press **Save & Test**.
Add the widget from the desktop (right-click → Edit Widgets → Firefly Balances).

The config lives in `~/.config/firefly-widget/config.json` (mode 600). The widget reads that file through a
read-only sandbox exception, because the app is self-signed and can't use app groups or a shared keychain.
Balances in other currencies are converted to the display currency with daily rates from open.er-api.com.
The widget refreshes about every 15 minutes, which is as often as WidgetKit allows.

## Build

CI builds on every push (`macos-15`) and uploads the dmg as an artifact. The build is signed with the shared
`LocalCodeSign` certificate from the `MACOS_CERT_P12` / `MACOS_CERT_PASSWORD` secrets. Pushing a `v*` tag
makes a release and opens a PR that bumps the cask.

Locally: `brew install xcodegen create-dmg && ./build-app.sh`
