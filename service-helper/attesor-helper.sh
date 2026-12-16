#!/bin/bash
# Attesor integration (experimental). Uses TheNightlyGod/Attesor upstream build and user-driven onboarding.
# Never downloads Apple proprietary binaries or patches applications automatically.
set -euo pipefail
[[ $(uname -s) == Darwin ]] || { echo 'macOS only' >&2; exit 1; }
[[ ${EUID:-999} != 0 ]] || { echo 'Run as your logged-in account, NOT sudo.' >&2; exit 1; }
root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
repo="https://github.com/TheNightlyGod/Attesor.git"
dest="${HOME}/Developer/Attesor"
usage() {
  echo 'Usage: bash attesor-helper.sh check|build|open'
  echo '  check: check Intel/macOS, developer tools and GPU (does not install)'
  echo '  build: clone upstream into ~/Developer/Attesor, build Attesor.app using upstream build_app.sh'
  echo '  open: open already-built upstream Attesor.app; onboarding requires user review'
}
check() {
  echo "OS: $(sw_vers -productVersion)"
  echo "CPU architecture: $(uname -m)"
  [[ $(uname -m) == x86_64 ]] || { echo 'This integration is intended for Intel x86_64.'; return 1; }
  for cmd in git cargo xcrun swiftc xcodebuild; do
    if command -v "$cmd" >/dev/null 2>&1; then
      echo "$cmd: available"
    else
      echo "$cmd: NOT FOUND"
    fi
  done
  system_profiler SPDisplaysDataType 2>/dev/null | grep -E 'Chipset Model|Metal:|VRAM' | head -20 || true
  echo 'Hardware Metal acceleration in Attesor must be validated separately. An EFI framebuffer patch is not proof of supported GPU translation.'
}
build() {
  check
  command -v git >/dev/null && command -v cargo >/dev/null && command -v xcrun >/dev/null || {
    echo 'Missing build tools. Install Xcode Command Line Tools, Rust/cargo and required upstream dependencies.' >&2
    exit 1
  }
  if [[ -e "$dest" ]]; then
    echo "Directory already exists: $dest; will not overwrite or run git pull." >&2
    exit 1
  fi
  mkdir -p "$(dirname "$dest")"
  echo "Cloning Attesor from $repo..."
  git clone --recurse-submodules "$repo" "$dest"
  echo 'Building exactly as described in upstream README (review upstream scripts first):'
  echo "  cd '$dest' && bash manager/build_app.sh"
  echo 'The helper intentionally does not execute newly downloaded scripts unattended.'
}
open_app() {
  app="$dest/manager/build/Attesor.app"
  if [[ ! -d "$app" ]]; then
    echo "Attesor.app not found at $app. Locate output from upstream manager/build_app.sh and open it manually." >&2
    exit 1
  fi
  /usr/bin/open "$app"
}
case "${1:-}" in
  check) check ;;
  build) build ;;
  open) open_app ;;
  *) usage; exit 2 ;;
esac
