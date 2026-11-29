#!/bin/sh
set -eu

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$ROOT"
swift build -c release
APP="$ROOT/dist/Wisper.app"
mkdir -p "$APP/Contents/MacOS"
cp "$ROOT/.build/release/Wisper" "$APP/Contents/MacOS/Wisper"
cp "$ROOT/Info.plist" "$APP/Contents/Info.plist"
codesign --force --deep --sign - "$APP"
printf 'Created %s\n' "$APP"
