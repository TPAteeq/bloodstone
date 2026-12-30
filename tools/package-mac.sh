#!/usr/bin/env bash
# Builds dist/Bloodstone.app and a zip of it for Apple silicon. Signed ad hoc only: there is no Apple developer ID.
#   tools/package-mac.sh [VERSION]
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
version=${1:-0.4.1}
app=dist/Bloodstone.app
mkdir -p bin dist
blood build bloodsidian.main --release -o bin/bloodstone
blood build bloodsidian_mcp.main --release -o bin/bloodstone-mcp
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources/fonts"
cp bin/bloodstone bin/bloodstone-mcp "$app/Contents/MacOS/"
cp assets/fonts/* "$app/Contents/Resources/fonts/"
cp LICENSE "$app/Contents/Resources/LICENSE.txt"
cp pkg/LICENSE "$app/Contents/Resources/BLOOD-LICENSE.txt"
sed "s/@VERSION@/$version/g" packaging/Info.plist > "$app/Contents/Info.plist"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/AppIcon.iconset"
for size in 16 32 128 256 512; do
    sips -s format png -z $size $size packaging/icon.svg --out "$tmp/AppIcon.iconset/icon_${size}x$size.png" >/dev/null
    sips -s format png -z $((size * 2)) $((size * 2)) packaging/icon.svg --out "$tmp/AppIcon.iconset/icon_${size}x$size@2x.png" >/dev/null
done
iconutil -c icns "$tmp/AppIcon.iconset" -o "$app/Contents/Resources/AppIcon.icns"
codesign --force --sign - "$app/Contents/MacOS/bloodstone-mcp"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
rm -f "dist/Bloodstone-$version-macos-arm64.zip"
ditto -c -k --keepParent "$app" "dist/Bloodstone-$version-macos-arm64.zip"
(cd dist && shasum -a 256 "Bloodstone-$version-macos-arm64.zip" > SHA256SUMS.txt)
du -sh "$app"; ls -l dist
