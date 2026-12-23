#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
icons=App/Assets.xcassets/AppIcon.appiconset
mkdir -p "$icons" Config
sips -z 1024 1024 Icon.png --out "$icons/Icon.png"
sips -z 128 128 Icon.png --out Web/logo.png
cp Web/logo.png App/logo.png
xcodegen generate
xcodebuild -scheme Nox -project Nox.xcodeproj -configuration Release \
  -destination 'generic/platform=iOS' -derivedDataPath build/Derived \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO build
cd build
stage=$(mktemp -d)
mkdir "$stage/Payload"
ditto Derived/Build/Products/Release-iphoneos/Nox.app "$stage/Payload/Nox.app"
ext="$stage/Payload/Nox.app/PlugIns/NoxSafari.appex"
for file in ../Web/*; do
  test -s "$ext/$(basename "$file")"
done
test -s "$ext/NoxSafari"
test -s "$stage/Payload/Nox.app/Nox"
plutil -lint "$ext/Info.plist"
ditto -c -k --keepParent "$stage/Payload" Nox.ipa
unzip -tq Nox.ipa
