#!/bin/zsh
set -euo pipefail
ROOT="${0:A:h}"
cd "$ROOT"
mkdir -p .build/release
SDK_PATH="${SDK_PATH:-/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk}"
MODULE_CACHE="/private/tmp/repodoctor-module-cache"
mkdir -p "$MODULE_CACHE"
CLANG_MODULE_CACHE_PATH="$MODULE_CACHE" SWIFT_MODULECACHE_PATH="$MODULE_CACHE" swiftc -sdk "$SDK_PATH" -O -parse-as-library -target arm64-apple-macosx14.0 Sources/RepoDoctor/*.swift -framework SwiftUI -framework AppKit -o .build/release/RepoDoctor
APP="$ROOT/RepoDoctor.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/RepoDoctor "$APP/Contents/MacOS/RepoDoctor"
cp Resources/AppIcon.svg "$APP/Contents/Resources/AppIcon.svg"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp -R Resources/en.lproj "$APP/Contents/Resources/en.lproj"
xattr -cr "$APP" 2>/dev/null || true
codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || true
xattr -cr "$APP" 2>/dev/null || true
codesign --verify --deep --strict "$APP"
echo "Built $APP"
