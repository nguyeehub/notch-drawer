#!/bin/bash
set -eu
cd "$(dirname "$0")"
app=build/NotchShelf.app
mkdir -p "$app/Contents/MacOS"
export MACOSX_DEPLOYMENT_TARGET=14.0
swiftc -module-cache-path "${SWIFT_MODULE_CACHE_PATH:-build/cache}" -O Sources/*.swift -o "$app/Contents/MacOS/NotchShelf"
cp Info.plist "$app/Contents/"
codesign --force --sign "${SIGN_IDENTITY:--}" "$app"
codesign --verify --strict "$app"
if [[ ${1:-} == test ]]; then
  swiftc -module-cache-path "${SWIFT_MODULE_CACHE_PATH:-build/cache}" Sources/Layout.swift Tests/main.swift -o build/tests
  build/tests
fi
