#!/bin/bash
set -eu
xcodebuild -version
test ! -e YabCore
test ! -e scripts/cef
test ! -e Sources/NativeTextInput
if grep -En 'import YabCoreClient|\bChromiumPage\(|import NativeTextInput' Sources/Fast/*.swift; then exit 1; fi
for module in MailCore SyncKit YabDesign YabUpdate; do
  swift build -j 3 --target "$module" > /tmp/build.log 2>&1 || { tail -100 /tmp/build.log; exit 1; }
done
bin=$(swift build --show-bin-path)
xcrun swiftc -frontend -typecheck -module-name Fast -swift-version 5 -suppress-warnings -enable-testing \
  -target "$(uname -m)"-apple-macosx15.4 -I "$bin/Modules" -sdk "$(xcrun --show-sdk-path)" \
  -diagnostic-style llvm $(find Sources/Fast -name '*.swift' | sort)
