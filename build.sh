#!/bin/bash
set -eu
cd "$(dirname "$0")"
app="build/Notch Drawer.app"
mkdir -p "$app/Contents/MacOS"
export MACOSX_DEPLOYMENT_TARGET=14.0
swiftc -module-cache-path "${SWIFT_MODULE_CACHE_PATH:-build/cache}" -O Sources/*.swift -o "$app/Contents/MacOS/NotchDrawer"
cp Info.plist "$app/Contents/"
codesign --force --sign "${SIGN_IDENTITY:--}" "$app"
codesign --verify --strict "$app"
if [[ ${1:-} == test ]]; then
  swiftc -module-cache-path "${SWIFT_MODULE_CACHE_PATH:-build/cache}" Sources/Layout.swift Sources/Order.swift Sources/PopupWatch.swift Sources/Items.swift Sources/Glyphs.swift Tests/main.swift -o build/tests
  build/tests
fi
if [[ ${1:-} == interaction ]]; then
  swiftc -module-cache-path "${SWIFT_MODULE_CACHE_PATH:-build/cache}" Sources/{Items,Drawer,Order,Layout,Glyphs,PanelContent}.swift Tests/Interaction.swift -o build/interaction
  build/interaction
fi
