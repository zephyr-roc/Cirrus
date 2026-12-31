#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

app="$PWD/build/Cirrus.app"
out="$PWD/build/Cirrus.dmg"
if [[ ! -d "$app" ]]; then
    echo '请先运行 ./build.sh。' >&2
    exit 1
fi
tmp="$(mktemp -d "$PWD/build/dmg.XXXXXXXX")"
mount="$tmp/mounted"
mounted=0
cleanup() {
    if (( mounted )); then
        hdiutil detach "$mount" -quiet || return 1
    fi
    rm -rf "$tmp"
}
trap cleanup EXIT

mkdir "$tmp/contents" "$mount"
ditto "$app" "$tmp/contents/Cirrus.app"
ln -s /Applications "$tmp/contents/Applications"
hdiutil create -volname Cirrus -fs HFS+ -format UDZO -imagekey zlib-level=9 \
    -srcfolder "$tmp/contents" "$tmp/Cirrus.dmg"
hdiutil verify "$tmp/Cirrus.dmg"
hdiutil attach -readonly -nobrowse -noautoopen -mountpoint "$mount" "$tmp/Cirrus.dmg"
mounted=1
test "$(readlink "$mount/Applications")" = /Applications
installed="$mount/Cirrus.app"
codesign --verify --strict --verbose "$installed"
archs="$(lipo -archs "$installed/Contents/MacOS/Cirrus")"
printf 'Mounted executable architectures: %s\n' "$archs"
test "$archs" = arm64
cmp "$app/Contents/Info.plist" "$installed/Contents/Info.plist"
cmp "$app/Contents/MacOS/Cirrus" "$installed/Contents/MacOS/Cirrus"
cmp LICENSE "$installed/Contents/Resources/LICENSE"
hdiutil detach "$mount"
mounted=0
mv -f "$tmp/Cirrus.dmg" "$out"
stat -f 'Disk image: %z bytes' "$out"
(cd build && shasum -a 256 Cirrus.dmg > Cirrus.dmg.sha256 && shasum -a 256 -c Cirrus.dmg.sha256)
printf 'Verified disk image: %s\n' "$out"
