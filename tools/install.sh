#!/bin/bash
# Install or upgrade the widget for the current user from this checkout.
set -euo pipefail
cd "$(dirname "$0")/.."
tools/build.sh >/dev/null
kpackagetool6 -t Plasma/Applet -u package 2>/dev/null || kpackagetool6 -t Plasma/Applet -i package
