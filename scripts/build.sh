#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
SDK=$(xcrun --sdk macosx --show-sdk-path)
VERSION=$(xcrun --sdk macosx --show-sdk-version)
if [[ ${VERSION%%.*} -lt 26 ]]; then echo 'Flow requires the macOS 26 SDK. Update Command Line Tools in Software Update.'; exit 1; fi
ARCH=$(uname -m)
BUILD="$PWD/.direct-build"
APP="$PWD/dist/Flow.app"
mkdir -p "$BUILD" "$APP/Contents/MacOS"
echo 'Compiling FlowCore…'
xcrun swiftc -sdk "$SDK" -target "$ARCH-apple-macosx26.0" -swift-version 6 -O -parse-as-library -module-name FlowCore -emit-module -emit-module-path "$BUILD/FlowCore.swiftmodule" -emit-object -whole-module-optimization Sources/FlowCore/*.swift -o "$BUILD/FlowCore.o"
echo 'Compiling Flow…'
xcrun swiftc -sdk "$SDK" -target "$ARCH-apple-macosx26.0" -swift-version 6 -O -parse-as-library -I "$BUILD" Sources/Flow/*.swift "$BUILD/FlowCore.o" -o "$BUILD/Flow"
cp "$BUILD/Flow" "$APP/Contents/MacOS/Flow"
mkdir -p "$APP/Contents/Resources"
cp assets/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp Info.plist "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"
echo "Built $APP"
if [[ ${1:-} == --run ]]; then
  osascript -e 'if application id "org.flowtimer.Flow" is running then tell application id "org.flowtimer.Flow" to quit' 2>/dev/null || true
  open "$APP"
fi
