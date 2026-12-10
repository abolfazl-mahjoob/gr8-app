#!/usr/bin/env bash
# Package review builds on macOS only; never claim distribution signing.
set -euo pipefail
[[ $# == 3 ]] || { echo "usage: $0 ios|macos app-path output-dir" >&2; exit 2; }
platform=$1
app=$2
out=$3
test -d "$app"
mkdir -p "$out"
out=$(cd "$out" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
case "$platform" in
  ios)
    plist="$app/Info.plist"
    test "$(/usr/libexec/PlistBuddy -c 'Print :DTPlatformName' "$plist")" = iphoneos
    exe=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$plist")
    xcrun lipo -verify_arch arm64 "$app/$exe"
    test ! -f "$app/embedded.mobileprovision"
    mkdir "$tmp/Payload"
    ditto "$app" "$tmp/Payload/Runner.app"
    file="$out/GR8-Academy-iOS-Device-UNSIGNED.ipa"
    ditto -c -k --keepParent "$tmp/Payload" "$file"
    unzip -tq "$file"
    unzip -Z1 "$file" | grep -Fx 'Payload/Runner.app/Info.plist' >/dev/null
    unzip -Z1 "$file" | grep -Fx "Payload/Runner.app/$exe" >/dev/null
    ;;
  macos)
    plist="$app/Contents/Info.plist"
    exe=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$plist")
    test -x "$app/Contents/MacOS/$exe"
    mkdir "$tmp/image"
    ditto "$app" "$tmp/image/GR8 Academy.app"
    ln -s /Applications "$tmp/image/Applications"
    file="$out/GR8-Academy-macOS-Review.dmg"
    hdiutil create -volname 'GR8 Academy Review' -srcfolder "$tmp/image" -format UDZO -ov "$file"
    hdiutil verify "$file"
    ;;
  *) echo "Unsupported platform: $platform" >&2; exit 2 ;;
esac
test -s "$file"
shasum -a 256 "$file"
