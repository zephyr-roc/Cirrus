#!/bin/bash
set -euo pipefail
xcodebuild -version
test ! -e YabCore
test ! -e scripts/cef
test ! -e Sources/NativeTextInput
if grep -En 'import YabCoreClient|\bChromiumPage\(|import NativeTextInput' Sources/Fast/*.swift; then exit 1; fi
bin="$(mktemp -d)"
trap 'rm -rf "$bin"' EXIT
sdk="$(xcrun --show-sdk-path)"
args=(-swift-version 5 -suppress-warnings -enable-testing -target "$(uname -m)-apple-macosx15.4" -I "$bin" -sdk "$sdk" -diagnostic-style llvm)
for module in YabStore SyncKit YabDesign MailCore YabUpdate; do
  echo "Emitting $module"
  xcrun swiftc -emit-module -parse-as-library -module-name "$module" -emit-module-path "$bin/$module.swiftmodule" \
    -experimental-skip-non-inlinable-function-bodies-without-types "${args[@]}" $(find "Sources/$module" -name '*.swift' | sort)
done
# Invoke the driver so Observation and SwiftUI macros use Xcode's plug-in server.
echo 'Type-checking the desktop target'
xcrun swiftc -typecheck -enable-batch-mode -driver-batch-count 3 -j 3 -continue-building-after-errors \
  -module-name Fast "${args[@]}" $(find Sources/Fast -name '*.swift' | sort)
