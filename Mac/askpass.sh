#!/bin/bash
# sudo askpass helper: asks for the administrator password and passes it straight to sudo.
# Nothing is stored or logged.
exec /usr/bin/osascript -e 'text returned of (display dialog "Enter your Mac administrator password for USB access to the camera.

Add meg a Mac rendszergazdai jelszavát a kamera USB-eléréséhez." default answer "" with hidden answer with title "Recording Limit Unlock" buttons {"Cancel", "OK"} default button "OK" with icon caution)'
