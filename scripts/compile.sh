#!/bin/bash
set -euo pipefail
arch="$1"
case "$arch" in arm64|x86_64) ;; *) exit 2 ;; esac
mkdir -p "build/$arch"
args=(--arch "$arch" -c debug --scratch-path ".build/$arch" -j 3)
swift build --product Fast "${args[@]}" -Xswiftc -gnone -Xswiftc -Osize \
    >"build/$arch/compile.log" 2>&1 || {
    grep -m 150 'error:' "build/$arch/compile.log" || tail -60 "build/$arch/compile.log"
    exit 1
}
cp "$(swift build "${args[@]}" --show-bin-path)/Fast" "build/$arch/Fast"
lipo "build/$arch/Fast" -verify_arch "$arch"
