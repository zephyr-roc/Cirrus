# Cirrus

An independent macOS browser derived from [Yab 0.69.0](https://github.com/yetanotherbrowser/yab/commit/101ca1cfd50535f6bc514c6d13f59a38ef506f2a). The page engine is the copy of WebKit that ships with macOS. Cirrus has a separate bundle identifier, profile, icon and release channel. It is unaffiliated with the upstream project.

## What changes in the fork

- Tabs, workspaces, the command field and native macOS views come from Yab.
- Every page is created with WebKit. The CEF runtime, YabCore, remote renderer, Chrome DevTools and Web Store installation have been removed from the Mac build.
- Choose Settings → Extensions to review a local Web Extension with a manifest.json file. WebKit loads the supplied scripts directly. A Chromium extension that needs unsupported APIs may fail to load or work only partially.
- The application retains browser data importers. Importing bookmarks from another browser does not start that browser's rendering engine.
- Apple Passwords pairing and passkeys keep the upstream signature checks. The ad hoc build does not hold Apple's managed browser entitlement. Installing the DMG cannot grant it. No official Yab update feed, keychain or browsing profile is used.

## Building

Run `./build.sh` followed by `./scripts/package-dmg.sh` with Xcode 26 or newer. The resulting `build/Cirrus.dmg` runs on Apple silicon Macs with macOS 15.4 or later. Both local builds and CI use the arm64 Release configuration, Swift `-Osize` and linker `-dead_strip`. The Intel-compatible [universal build](https://github.com/zephyr-roc/Cirrus/releases/tag/v0.69.0-cirrus.8) remains available.

Upstream development documentation, mobile clients and benchmark fixtures describe Yab. The desktop distribution uses the Swift package and scripts in this fork. See LICENSE, NOTICE, TRADEMARKS.md and THIRD_PARTY_NOTICES.md for attribution. The Mac app uses SF Symbols in place of the separately licensed Central Icon System assets.

## Import an installed Safari extension

1. Open Settings → Extensions → Add → Import from Safari. With no extensions installed, the Add view opens immediately.
2. Cirrus looks in /Applications and ~/Applications, including app subfolders. Search by host app or extension. Choose Folder also accepts an app in another location.
3. Review the selected extension and its requested sites and permissions, then choose Add. Cancel discards the staged copy.

Only the web resources of the selected Safari Web Extension are copied. The Safari app, its native plug-ins, and their containers are never run or imported. Cirrus does not copy enabled states, site access, passwords, cookies, or sessions. Native Safari App Extensions, content blockers, and required native messaging are marked unavailable. Extensions using optional native features can be partially functional. After a host update, reload the extension in Cirrus to review changes.

## Bilingual reading

Choose **View → Translation Engine**, then **Translate Page**. The same controls are in the page context menu. Use Translate To to pick a target language. Cirrus adds translations beneath the original paragraphs, follows newly loaded text and removes translated lines when you choose Show Original Page. Form fields, editable content, code, and elements marked translate=no are skipped. One translation session processes at most 100,000 UTF-16 units or 1,500 blocks, skipping individual blocks longer than 4,000 units.

- Apple Translation is the local default. macOS may offer to download language packs.
- Apple Intelligence uses Foundation Models on a compatible Mac running macOS 26 or later with Apple Intelligence enabled and ready.
- Microsoft Translator uses your Azure key and region when required. Google uses a Cloud Translation Basic API key. DeepL accepts Free and Pro API keys. Provider quotas and pricing apply.
- **Local Agent** uses a connected Codex, Claude Code or Gemini CLI from Settings → AI → Agents. Choose the agent for this page at confirmation. The Commands model is preferred. Each batch is a fresh text-only request with no browser tools or automatic provider switch. Stopping or navigating away cancels the job. No separate API key is needed. The CLI can still use a cloud model and consume its plan quota.
- Custom AI accepts an OpenAI-compatible base URL or a full chat/completions URL, model and API key. Use HTTPS or an HTTP server on loopback. A local HTTP endpoint can run without a key.

The engine menu opens a small native dialog for credentials. Keys are stored in Keychain, separately for each custom URL. Use Forget Key in the same dialog to remove a credential. Before online translation Cirrus asks for permission to send text from that page, including text loaded as you scroll. Avoid using a remote engine for sensitive pages. There is no automatic switch to a cloud service.

## Releases

Pushes to main and manual runs build the Apple silicon app, check WebKit, then mount and verify [Cirrus.dmg](https://github.com/zephyr-roc/Cirrus/releases/latest) before publishing it with its SHA-256 checksum. The workflow checks that the executable contains only arm64 and verifies the downloaded release again. A pull request runs checks without release permissions. The download is ad hoc signed and has no Apple notarization.
