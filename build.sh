#!/bin/bash
# 重新编译并 ad-hoc 签名 KeepAwake.app，然后可用 open -a 启动
set -euo pipefail
cd "$(dirname "$0")"
APP="KeepAwake.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Info.plist "$APP/Contents/Info.plist"
cp Resources/KeepAwake.icns "$APP/Contents/Resources/KeepAwake.icns"
swiftc -O -parse-as-library $(find Sources -name "*.swift" | sort) -o "$APP/Contents/MacOS/KeepAwake"
codesign --force --sign - "$APP"
echo "Built $APP"
