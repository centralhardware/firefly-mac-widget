#!/bin/sh
# Builds FireflyWidget.app (host app + WidgetKit extension) into ./build and packs a dmg.
set -e
cd "$(dirname "$0")"
VERSION=${VERSION:-0.1.0}
xcodegen generate
xcodebuild -project FireflyWidget.xcodeproj -scheme FireflyWidget -configuration Release \
  -derivedDataPath build/dd ARCHS=arm64 MARKETING_VERSION="$VERSION" CURRENT_PROJECT_VERSION="$VERSION" \
  CODE_SIGNING_ALLOWED=NO build | xcpretty || exit 1
rm -rf build/FireflyWidget.app
cp -R build/dd/Build/Products/Release/FireflyWidget.app build/
APP=build/FireflyWidget.app
APPEX="$APP/Contents/PlugIns/BalanceWidget.appex"

# Sign with the shared LocalCodeSign certificate when CI provides one, same as the other Mac tools.
# The extension is signed first with its sandbox entitlements, then the app around it.
SIGN=-
if [ -n "$MACOS_CERT_P12" ]; then
  KC="$PWD/build/signing.keychain-db"
  security delete-keychain "$KC" 2>/dev/null || true
  security create-keychain -p ci "$KC"
  security set-keychain-settings "$KC"
  security unlock-keychain -p ci "$KC"
  echo "$MACOS_CERT_P12" | base64 --decode > build/cert.p12
  security import build/cert.p12 -k "$KC" -P "$MACOS_CERT_PASSWORD" -T /usr/bin/codesign
  rm build/cert.p12
  security set-key-partition-list -S apple-tool:,apple: -s -k ci "$KC" >/dev/null
  OLD_KCS=$(security list-keychains -d user | tr -d '"')
  security list-keychains -d user -s "$KC" $OLD_KCS
  SIGN=$(security find-certificate -c "LocalCodeSign" -Z "$KC" | awk '/SHA-1/ {print $NF}')
fi
codesign --force --options runtime --entitlements Widget/BalanceWidget.entitlements ${KC:+--keychain "$KC"} --sign "$SIGN" "$APPEX"
codesign --force --options runtime ${KC:+--keychain "$KC"} --sign "$SIGN" "$APP"
if [ -n "$KC" ]; then
  security list-keychains -d user -s $OLD_KCS
  security delete-keychain "$KC"
fi
codesign --verify --deep --strict --verbose=2 "$APP"
codesign -d --entitlements - "$APPEX"

rm -rf build/FireflyWidget.dmg build/dmg && mkdir build/dmg && cp -R "$APP" build/dmg/
create-dmg --volname FireflyWidget --window-size 600 380 --icon-size 112 \
  --icon FireflyWidget.app 160 170 --app-drop-link 440 170 --hide-extension FireflyWidget.app \
  --no-internet-enable build/FireflyWidget.dmg build/dmg
echo "Built build/FireflyWidget.dmg"
