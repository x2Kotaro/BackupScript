#!/bin/bash
# Dex_Mcp - remove the macOS auto-start LaunchAgent.
set -euo pipefail

LABEL="com.valkyrie.dexmcp"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
UID_NUM="$(id -u)"

launchctl bootout "gui/$UID_NUM/$LABEL" 2>/dev/null || true
rm -f "$PLIST"
for DIR in "$HOME/Opiumware/autoexec" "$HOME/Hydrogen/autoexec" "$HOME/Documents/Macsploit Automatic Execution"; do
  rm -f "$DIR/autoexec_dexbridge.lua"
done
echo "removed $PLIST, the executor autoexec copies, and stopped the daemon."
