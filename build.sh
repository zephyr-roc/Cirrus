#!/bin/bash
# Adapted from Yab for the independent, WebKit-only Cirrus distribution.
set -euo pipefail
cd "$(dirname "$0")"
NAME=Cirrus
USER_DISPLAY_NAME=Cirrus
BUNDLE_ID=io.github.zephyr-roc.cirrus.webkit.dev
APP=build/Cirrus.app
MINIMUM=15.4
SCRATCH=build/tools
GOOGLE_KEYS=""
VERSION="$(tr -d '[:space:]' <VERSION)"
BUILD="$(date +%Y%m%d%H%M)"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
mkdir -p "$SCRATCH"
case "${1:-}" in
    "") scripts/compile.sh ;;
    --assemble) ;;
    *) echo "Usage: ./build.sh [--assemble]" >&2; exit 2 ;;
esac
test "$(lipo -archs build/arm64/Fast)" = arm64
rm -rf "$APP"
out="$APP/Contents/Resources"
mkdir -p "$APP/Contents/MacOS" "$out"
install -m 755 build/arm64/Fast "$APP/Contents/MacOS/$NAME"
strip -S -x "$APP/Contents/MacOS/$NAME"
mkdir -p "$SCRATCH/Cirrus.iconset"
xcrun swift scripts/CirrusIcon.swift "$SCRATCH/Cirrus.iconset"
iconutil -c icns "$SCRATCH/Cirrus.iconset" -o "$out/Cirrus.icns"
cp "$SCRATCH/Mark.png" "$out/"
for name in bins.dat emoji.dat emoji-groups.dat Caveat.ttf Yab.sdef DarkReader PageScripts DevTools \
            Charm Google Sites AssistantIcons PasswordManagerIcons AgentIcons StoreIcons; do
    cp -R "Resources/$name" "$out/"
done
mkdir -p "$out/LaunchArrival"
cp Resources/LaunchArrival/Waves.metal "$out/LaunchArrival/"
cp -R Resources/Localization/en.lproj "$out/"
cp -R Skills "$out/skills"
cp LICENSE NOTICE TRADEMARKS.md THIRD_PARTY_NOTICES.md "$out/"
cp THIRD_PARTY_NOTICES.md "$out/Acknowledgements.txt"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>$USER_DISPLAY_NAME</string>
  <key>CFBundleDisplayName</key><string>$USER_DISPLAY_NAME</string>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleLocalizations</key><array><string>en</string></array>
  <key>CFBundleExecutable</key><string>$NAME</string>
  <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$BUILD</string>
  <key>CFBundleIconFile</key><string>Cirrus</string>


  <key>LSMinimumSystemVersion</key><string>$MINIMUM</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.productivity</string>
  <key>NSHumanReadableCopyright</key><string>© 2026 Serafim Korablev · Yab contributors and Cirrus contributors</string>
  <key>NSHighResolutionCapable</key><true/>
  <!-- Scriptable as Arc and Chrome are: windows, tabs, spaces
       (Resources/Yab.sdef, Scripting.swift). -->
  <key>NSAppleScriptEnabled</key><true/>
  <key>OSAScriptingDefinition</key><string>Yab.sdef</string>
  <!-- Owning http and https is what lets macOS offer this app as the default
       browser, and what sends a link clicked in Mail here. -->
  <key>CFBundleURLTypes</key>
  <array>
    <dict>
      <key>CFBundleURLName</key><string>Web address</string>
      <key>CFBundleURLSchemes</key>
      <array><string>http</string><string>https</string></array>
    </dict>
    <!-- mailto: what lets macOS offer it as the mail app (Settings › Mail,
         Default mail app), and a mail link in another app then opens a new
         mail here (MailtoPeek.swift). -->
    <dict>
      <key>CFBundleURLName</key><string>Mail address</string>
      <key>CFBundleURLSchemes</key><array><string>mailto</string></array>
    </dict>
    <dict>
      <key>CFBundleURLName</key><string>Shared Cirrus Boost</string>
      <key>CFBundleURLSchemes</key><array><string>cirrus-boost</string></array>
    </dict>
  </array>
  <key>CFBundleDocumentTypes</key>
  <array>
    <dict>
      <key>CFBundleTypeName</key><string>Web page</string>
      <key>CFBundleTypeRole</key><string>Viewer</string>
      <key>LSItemContentTypes</key>
      <array><string>public.html</string><string>public.xhtml</string><string>com.apple.web-internet-location</string></array>
    </dict>
  </array>
  <!-- A browser goes wherever it is pointed, including at http sites and at
       whatever is running on localhost. -->
  <key>NSAppTransportSecurity</key>
  <dict><key>NSAllowsArbitraryLoads</key><true/></dict>
  <!-- A site's notification can say who sent it, their face large and Yab's
       small in the corner, as Messages does: macOS shows it so for an app
       that sends messages (SiteNotices). Without the profile's entitlement
       it is an ordinary notification. -->
  <!-- The page in front, handed off to an iPhone or another Mac signed in to
       the same Apple ID (PageContinuity); the iPhone app lists the same type. -->
  <key>NSUserActivityTypes</key>
  <array><string>INSendMessageIntent</string><string>dev.serafim.fast.page</string><string>NSUserActivityTypeBrowsingWeb</string></array>
  <!-- A browser is asked for these by the pages it shows, not by itself. macOS
       still wants a sentence to put in its own prompt, and touching the APIs
       without one is a crash rather than a refusal. -->
  <key>NSAppleEventsUsageDescription</key>
  <string>To send a message in Messages when you ask an agent to. Cirrus sends only what you asked for.</string>
  <key>NSCameraUsageDescription</key>
  <string>Websites you visit can ask to use your camera. Cirrus asks you first, every time, for each site.</string>
  <key>NSMicrophoneUsageDescription</key>
  <string>Websites you visit can ask to use your microphone. Cirrus asks you first, every time, for each site.</string>
  <!-- WebKit registers a .local name for a page's WebRTC connection, as X
       does on load, and macOS asks about the local network then. The name
       keeps this Mac's address from the page; the words say what it is. -->
  <key>NSLocalNetworkUsageDescription</key>
  <string>Some websites, like X and video calls, open live connections that can reach devices on your network.</string>
  <key>NSBluetoothAlwaysUsageDescription</key>
  <string>Websites you visit can ask to connect to a Bluetooth device. Cirrus asks you first, for each site.</string>
  <key>NSLocationUsageDescription</key>
  <string>Websites you visit can ask where you are. Cirrus asks you first, for each site.</string>
  <key>NSLocationWhenInUseUsageDescription</key>
  <string>Websites you visit can ask where you are. Cirrus asks you first, for each site.</string>
  <key>NSCalendarsFullAccessUsageDescription</key>
  <string>To show and join your next meeting, and add an event when you choose Add to calendar. Nothing leaves this Mac.</string>
  <key>NSCalendarsUsageDescription</key>
  <string>To show and join your next meeting, and add an event when you choose Add to calendar. Nothing leaves this Mac.</string>
  <key>NSContactsUsageDescription</key>
  <string>To fill in your own address from your card in Contacts, when you ask. Cirrus reads only your card, and nothing leaves this Mac.</string>
  <key>NSDownloadsFolderUsageDescription</key>
  <string>Files you download are saved to your Downloads folder, and an agent you ask can read files there.</string>
  <key>NSDocumentsFolderUsageDescription</key>
  <string>An agent you ask can read and change files in your Documents folder.</string>
  <key>NSDesktopFolderUsageDescription</key>
  <string>An agent you ask can read and change files on your Desktop.</string>
  <key>NSRemovableVolumesUsageDescription</key>
  <string>An agent you ask can read and change files on this disk.</string>
  <key>NSNetworkVolumesUsageDescription</key>
  <string>An agent you ask can read and change files on this network disk.</string>
  ${GOOGLE_KEYS}
</dict>
</plist>
PLIST
# SwiftPM builds the executable, but doesn't run Xcode's App Intents metadata
# extraction phase. Compile the small declarations file once for its constant
# values, then let Apple's processor put the actions into the app bundle.
# The temporary definitions satisfy references to the browser without building
# the entire UI a second time; the real executable was compiled above.
INTENTS="$SCRATCH/app-intents"
mkdir -p "$INTENTS"
cat > "$INTENTS/bridge.swift" <<'SWIFT'
import Foundation
struct Bookmark { static func keepable(_ url: URL) -> Bool { true } }
enum Links {
    static func take(_ url: URL) {}
    @MainActor static func requestNewTab() {}
}
SWIFT
printf '%s\n' '["AppIntent","AppEntity"]' > "$INTENTS/protocols.json"
SDK="$(xcrun --sdk macosx --show-sdk-path)"
TRIPLE="arm64-apple-macosx$MINIMUM"
# One spelling of the source for the compiler's constant values and the
# processor's list, which matches them by path: in a tree reached through a
# symlink (the farm's rev trees, /Users/Shared/yab-lanes) $PWD and the
# compiler's own working directory differ, and every action was refused
# ("Unable to find matching source file").
INTENT_SOURCE="$(pwd -P)/Sources/Fast/SystemIntents.swift"
xcrun swiftc -parse-as-library -whole-module-optimization -c \
  -module-name Fast -target "$TRIPLE" -sdk "$SDK" \
  -Xfrontend -const-gather-protocols-file -Xfrontend "$INTENTS/protocols.json" \
  -emit-const-values-path "$INTENTS/Fast.swiftconstvalues" \
  "$INTENT_SOURCE" "$INTENTS/bridge.swift" -o "$INTENTS/Fast.o"
printf '%s\n' "$INTENT_SOURCE" > "$INTENTS/sources.list"
printf '%s\n' "$PWD/$INTENTS/Fast.swiftconstvalues" > "$INTENTS/const.list"
xcrun appintentsmetadataprocessor --output "$PWD/$APP/Contents/Resources" \
  --toolchain-dir "$(xcode-select -p)/Toolchains/XcodeDefault.xctoolchain" \
  --module-name Fast --sdk-root "$SDK" \
  --xcode-version "$(xcodebuild -version | awk '/Build version/{print $3}')" \
  --platform-family macOS --deployment-target "$MINIMUM" --target-triple "$TRIPLE" \
  --source-file-list "$PWD/$INTENTS/sources.list" \
  --swift-const-vals-list "$PWD/$INTENTS/const.list" --force
test -s "$APP/Contents/Resources/Metadata.appintents/extract.actionsdata"
plutil -lint "$APP/Contents/Info.plist"
codesign --force --sign - --entitlements yab.entitlements "$APP"
codesign --verify --strict --deep --verbose "$APP"
test "$(lipo -archs "$APP/Contents/MacOS/$NAME")" = arm64
stat -f 'Signed arm64 executable: %z bytes' "$APP/Contents/MacOS/$NAME"
otool -L "$APP/Contents/MacOS/$NAME" > build/libraries.txt
grep -q '/WebKit.framework/' build/libraries.txt
if grep -Ei 'chromium|yabcore|libcef' build/libraries.txt ||
   find "$APP" -iname '*chromium*' -o -iname '*yabcore*' -o -iname '*libcef*' | grep .; then exit 1; fi
