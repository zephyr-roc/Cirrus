#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ $# -gt 1 || ${1:-arm64} != arm64 ]]; then
    echo "Usage: scripts/compile.sh [arm64]" >&2
    exit 2
fi

out=build/arm64
mkdir -p "$out"
args=(--arch arm64 -c release --scratch-path .build/arm64 -j 3)
# Keep the large desktop target in batches to limit peak compiler memory on CI.
echo "Compiling Fast for arm64 (Release, -Osize, -dead_strip)"
swift build --product Fast "${args[@]}" -debug-info-format none \
    -Xswiftc -Osize -Xlinker -dead_strip \
    -Xswiftc -no-whole-module-optimization -Xswiftc -enable-batch-mode \
    -Xswiftc -driver-batch-count -Xswiftc 12 2>&1 | tee "$out/compile.log"
cp "$(swift build "${args[@]}" --show-bin-path)/Fast" "$out/Fast"
test "$(lipo -archs "$out/Fast")" = arm64
stat -f 'Linked arm64 executable: %z bytes' "$out/Fast"
