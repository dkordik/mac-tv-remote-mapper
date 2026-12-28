#!/bin/bash
# Rebuild this repo's Automator launcher app(s) from deploy/launchers/ and add them as
# login items. Run it in Terminal on the Mac itself: adding a login item prompts for
# permission. An app that already exists is left as is.
#
# DEST=<dir> changes where the apps go (default ~/Documents).
# NO_LOGIN_ITEM=1 only builds the apps.
set -euo pipefail
cd "$(dirname "$0")/launchers"

stub="/System/Library/CoreServices/Automator Application Stub.app"
dest="${DEST:-$HOME/Documents}"
mkdir -p "$dest"

for src in */; do
  name="${src%/}"
  app="$dest/$name.app"
  if [[ -e "$app" ]]; then
    echo "Already there: $app"
  else
    cp -RX "$stub" "$app"
    cp "$name/Info.plist" "$name/document.wflow" "$app/Contents/"
    codesign --force --sign - "$app"
    echo "Built: $app"
  fi
  [[ "${NO_LOGIN_ITEM:-}" == 1 ]] && continue
  osascript - "$name" "$app" <<'APPLESCRIPT' >/dev/null
on run argv
  tell application "System Events"
    if not (exists login item (item 1 of argv)) then
      make login item at end with properties {path:(item 2 of argv), hidden:false}
    end if
  end tell
end run
APPLESCRIPT
  echo "Login item: $name"
done
