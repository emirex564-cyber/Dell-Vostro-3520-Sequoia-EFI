#!/bin/bash
set -eu
cd "$(dirname "$0")"
bin/vostro-hdmi detect
exec /bin/bash HDMI-Status.command
