#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
export PYINSTALLER_CONFIG_DIR="$PWD/output/cache"
output/portable/bin/python -m PyInstaller --clean --noconfirm --onedir --name CameraSession \
    --paths "$PWD/Sony-PMCA-RE" --specpath "$PWD" --distpath output/engines --workpath output/work \
    --add-binary 'output/portable/lib/python3.13/site-packages/libusb_package/libusb-1.0.dylib:libusb_package' \
    --exclude-module tkinter --exclude-module setuptools desktop.py
output/engines/CameraSession/CameraSession --self-test
