# Cirrus

An independent macOS browser derived from [Yab 0.69.0](https://github.com/yetanotherbrowser/yab/commit/101ca1cfd50535f6bc514c6d13f59a38ef506f2a). The page engine is the copy of WebKit that ships with macOS. Cirrus has a separate bundle identifier, profile, icon and release channel. It is unaffiliated with the upstream project.

## What changes in the fork

- Tabs, workspaces, the command field and native macOS views come from Yab.
- Every page is created with WebKit. The CEF runtime, YabCore, remote renderer, Chrome DevTools and Web Store installation have been removed from the Mac build.
- Choose Settings → Extensions to review a local Web Extension with a manifest.json file. WebKit loads the supplied scripts directly. A Chromium extension that needs unsupported APIs may fail to load or work only partially.
- The application retains browser data importers. Importing bookmarks from another browser does not start that browser's rendering engine.
- Apple Passwords pairing and passkeys keep the upstream signature checks. The ad hoc build does not hold Apple's managed browser entitlement. Installing the DMG cannot grant it. No official Yab update feed, keychain or browsing profile is used.

## Building

Use a Mac running macOS 15.4 or later with Xcode 26 or newer. Run ./build.sh followed by ./scripts/package-dmg.sh. The result is build/Cirrus.dmg.

Upstream development documentation, mobile clients and benchmark fixtures describe Yab. The desktop distribution uses the Swift package and scripts in this fork. See LICENSE, NOTICE, TRADEMARKS.md and THIRD_PARTY_NOTICES.md for attribution. The Mac app uses SF Symbols in place of the separately licensed Central Icon System assets.
