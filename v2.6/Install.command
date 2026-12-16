#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
bash Fullscreen.command check
bash Remove-HDMI.command
bash Fullscreen.command install
echo "Existing wireless drivers, speakers and wireless casting settings were preserved."
