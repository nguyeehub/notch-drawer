#!/bin/bash
set -eu
cd "$(dirname "$0")"
app="build/Notch Drawer.app"
mkdir -p "$app/Contents/MacOS"
export MACOSX_DEPLOYMENT_TARGET=14.0
cache="${SWIFT_MODULE_CACHE_PATH:-build/cache}"
binary="$app/Contents/MacOS/NotchDrawer"
compile() {
  swiftc -target "$1-apple-macosx$MACOSX_DEPLOYMENT_TARGET" -module-cache-path "$cache" -O Sources/*.swift -o "$2"
}
if [[ ${1:-} == universal ]]; then
  compile arm64 build/NotchDrawer-arm64
  compile x86_64 build/NotchDrawer-x86_64
  lipo -create build/NotchDrawer-arm64 build/NotchDrawer-x86_64 -output "$binary"
else
  compile "$(uname -m)" "$binary"
fi
cp Info.plist "$app/Contents/"
mkdir -p "$app/Contents/Resources"
cp Resources/NotchDrawer.icns "$app/Contents/Resources/"
codesign --force --sign "${SIGN_IDENTITY:--}" "$app"
codesign --verify --strict "$app"
if [[ ${1:-} == test ]]; then
  swiftc -module-cache-path "${SWIFT_MODULE_CACHE_PATH:-build/cache}" Sources/Layout.swift Sources/Order.swift Sources/PopupWatch.swift Sources/Items.swift Sources/Glyphs.swift Sources/LoginItem.swift Sources/Updates.swift Tests/main.swift -o build/tests
  build/tests
fi
if [[ ${1:-} == interaction ]]; then
  swiftc -module-cache-path "${SWIFT_MODULE_CACHE_PATH:-build/cache}" Sources/{Items,Drawer,Order,Layout,Glyphs,PanelContent,LoginItem,Updates}.swift Tests/Interaction.swift -o build/interaction
  build/interaction
fi
