# Third-party code

This project depends on [Sony-PMCA-RE](https://github.com/ma1co/Sony-PMCA-RE), copyright (c) 2015 ma1co, MIT License. `setup.sh` and `Mac/bootstrap.sh` download it at a pinned commit. The patch in `patches/` modifies a few lines of it, and parts of `reclimit.py` follow its approach and use its setting IDs and values:

> The MIT License (MIT)
> 
> Copyright (c) 2015 ma1co
> 
> Permission is hereby granted, free of charge, to any person obtaining a copy
> of this software and associated documentation files (the "Software"), to deal
> in the Software without restriction, including without limitation the rights
> to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
> copies of the Software, and to permit persons to whom the Software is
> furnished to do so, subject to the following conditions:
> 
> The above copyright notice and this permission notice shall be included in all
> copies or substantial portions of the Software.
> 
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
> IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
> FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
> AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
> LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
> OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
> SOFTWARE.

## macOS app (`Mac/`)

The downloadable app contains a frozen Python helper (`CameraSession`, built with PyInstaller) and the components below. `Mac/package.sh` copies each license text into the app, under `Contents/Resources/Licenses`; the texts not shipped by the packages themselves are kept in `Mac/licenses/`. The Python version is pinned in `Mac/bootstrap.sh`, the package versions in `Mac/build-pins.txt`.

| Component | License | Source |
|---|---|---|
| Sony-PMCA-RE (patched, see above) | MIT | https://github.com/ma1co/Sony-PMCA-RE |
| libusb 1.0.30 | LGPL 2.1 or later; a separate, dynamically loaded `libusb-1.0.dylib` that can be replaced | https://github.com/libusb/libusb/tree/v1.0.30 |
| CPython 3.13.18 (python-build-standalone build, installed by uv) | PSF License | https://www.python.org, https://github.com/astral-sh/python-build-standalone |
| bzip2, statically linked in CPython's `_bz2` module | bzip2 license (BSD-style) | https://sourceware.org/bzip2/ |
| Expat 2.11.0, statically linked in CPython's `pyexpat` module | MIT | https://libexpat.github.io |
| libffi, statically linked in CPython's `_ctypes` module | MIT | https://github.com/libffi/libffi |
| xz / liblzma 5.8.5, statically linked in CPython's `_lzma` module | 0BSD | https://tukaani.org/xz/ |
| mpdecimal, statically linked in CPython's `_decimal` module | BSD 2-Clause | https://www.bytereef.org/mpdecimal/ |
| pyusb 1.3.1 | BSD 3-Clause | https://github.com/pyusb/pyusb |
| pycryptodomex 3.24.2 | BSD 2-Clause and public domain | https://github.com/Legrandin/pycryptodome |
| libusb-package 1.0.30.1 | Apache 2.0 | https://github.com/pyocd/libusb-package |
| importlib_resources 6.5.2 | Apache 2.0 | https://github.com/python/importlib_resources |
| zipp 3.23.1 | MIT | https://github.com/jaraco/zipp |
| PyInstaller 6.22.3 (bootloader) | GPL 2.0 or later, with an exception that allows distributing the built program under any license | https://github.com/pyinstaller/pyinstaller |
| ConfettiSwiftUI 3.0.0 (unmodified copy in `Mac/ThirdParty/ConfettiSwiftUI`) | MIT | https://github.com/simibac/ConfettiSwiftUI |

pyinstaller-hooks-contrib (Apache 2.0 / GPL 2.0) is used only while building; its license text is included anyway.

No Sony firmware, Sony software or Sony settings data is included in this repository or in the app.
