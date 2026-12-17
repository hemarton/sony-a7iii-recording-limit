#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p output
if [[ ! -x output/engines/CameraSession/CameraSession || desktop.py -nt output/engines/CameraSession/CameraSession || reclimit.py -nt output/engines/CameraSession/CameraSession ]]; then
    bash Mac/engine.sh
fi
if [[ ! -f output/AppIcon.icns || Mac/Icon.swift -nt output/AppIcon.icns ]]; then
    swift -module-cache-path output/swift-cache Mac/Icon.swift
    iconutil -c icns output/AppIcon.iconset
fi
swiftc -module-cache-path output/swift-cache -target arm64-apple-macosx14.0 -parse-as-library Mac/Flow.swift Mac/App.swift Mac/ThirdParty/ConfettiSwiftUI/*.swift -o output/A7Limit
name=$(plutil -extract CFBundleDisplayName raw Mac/Info.plist)
app="../$name.app"
archive="../$name - Apple Silicon.zip"
res="$app/Contents/Resources"
mkdir -p "$app/Contents/MacOS" "$res/Licenses"
cp Mac/Info.plist "$app/Contents/"
cp output/A7Limit "$app/Contents/MacOS/"
cp output/AppIcon.icns Mac/Guide-EN.txt Mac/Guide-HU.txt "$res/"
cp Mac/askpass.sh "$res/" && chmod 755 "$res/askpass.sh"
ditto output/engines/CameraSession "$res/CameraSession"
cp LICENSE "$res/Licenses/Recording-limit.txt"
cp THIRD_PARTY.md "$res/Licenses/"
cp Sony-PMCA-RE/LICENSE.txt "$res/Licenses/Sony-PMCA-RE.txt"
cp Mac/libusb-COPYING.txt Mac/build-pins.txt "$res/Licenses/"
cp Mac/ThirdParty/ConfettiSwiftUI/LICENSE "$res/Licenses/ConfettiSwiftUI.txt"
cp output/runtime/cpython-3.13-macos-aarch64-none/lib/python3.13/LICENSE.txt "$res/Licenses/Python.txt"
cp /opt/homebrew/opt/openssl@3/LICENSE.txt "$res/Licenses/OpenSSL.txt"
cp /opt/homebrew/opt/xz/COPYING.0BSD "$res/Licenses/xz.txt"
cp /opt/homebrew/opt/mpdecimal/COPYRIGHT.txt "$res/Licenses/mpdecimal.txt"
for pkg in pyusb pycryptodomex importlib_resources zipp libusb_package pyinstaller pyinstaller_hooks_contrib; do
    file=$(find output/portable/lib/python3.13/site-packages/"$pkg"-*.dist-info -type f \( -name "LICENSE*" -o -name "COPYING*" \) | head -1)
    cp "$file" "$res/Licenses/$pkg.txt"
done
plutil -lint "$app/Contents/Info.plist"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --deep --strict --verbose=2 "$app"
"$res/CameraSession/CameraSession" --self-test
ditto -c -k --keepParent --norsrc "$app" "$archive"
ls -lh "$archive"
