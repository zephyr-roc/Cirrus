#!/bin/bash
set -euo pipefail
arch="$1"
case "$arch" in arm64|x86_64) ;; *) exit 2 ;; esac
mkdir -p "build/$arch"
args=(--arch "$arch" -c debug --scratch-path ".build/$arch" -j 3)
swift build --product Fast "${args[@]}" -Xswiftc -gnone -Xswiftc -suppress-warnings -Xswiftc -driver-batch-count -Xswiftc 12 \
    >"build/$arch/compile.log" 2>&1 || {
    grep -E "error:|fatal:" "build/$arch/compile.log" | sort -u | head -200 || tail -60 "build/$arch/compile.log"
    exit 1
}
cp "$(swift build "${args[@]}" --show-bin-path)/Fast" "build/$arch/Fast"
lipo "build/$arch/Fast" -verify_arch "$arch"
