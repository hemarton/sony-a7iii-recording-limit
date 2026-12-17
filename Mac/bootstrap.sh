#!/bin/bash
# Prepare everything Mac/package.sh needs:
#  - the pinned Sony-PMCA-RE source with the patch in patches/
#  - a portable Python 3.13.18 (python-build-standalone, installed by uv) in output/runtime
#  - a virtual environment with the pinned build packages (Mac/build-pins.txt) in output/portable
# Requires the Xcode Command Line Tools and uv. Everything goes into this folder.
set -euo pipefail
cd "$(dirname "$0")/.."
[[ "$(uname -m)" == arm64 ]] || { echo "Build on an Apple silicon Mac."; exit 1; }
command -v swiftc >/dev/null || { echo "Install the Xcode Command Line Tools first: xcode-select --install"; exit 1; }
command -v uv >/dev/null || { echo "Install uv first: https://docs.astral.sh/uv/getting-started/installation/"; exit 1; }

REV=a82f5baaa8e9c3d9f28f94699e860fb2e48cc8e0
[[ -d Sony-PMCA-RE ]] || git clone https://github.com/ma1co/Sony-PMCA-RE.git
git -C Sony-PMCA-RE checkout -q --detach "$REV"
if ! git -C Sony-PMCA-RE apply --reverse --check "$PWD"/patches/*.patch 2>/dev/null; then
    git -C Sony-PMCA-RE apply "$PWD"/patches/*.patch
fi

export UV_PYTHON_INSTALL_DIR="$PWD/output/runtime" UV_CACHE_DIR="$PWD/output/uv-cache"
uv python install 3.13.18
uv venv --allow-existing --python 3.13.18 --python-preference only-managed output/portable
uv pip install --python output/portable/bin/python -r Mac/build-pins.txt
echo "Ready. Next: bash Mac/package.sh"
