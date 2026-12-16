#!/bin/bash
cd "$(dirname "$0")" || exit 1
exec sudo /bin/bash "$PWD/EFI.sh" restore
