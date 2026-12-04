#!/bin/bash
# Registers the yt-dlp native messaging host for Chrome.
# Run this once after loading the extension.
#
# Usage: ./install-host.sh <extension-id>
#   The extension ID is shown in chrome://extensions/ with Developer mode on.

set -e

EXT_ID="$1"
if [ -z "$EXT_ID" ]; then
  echo "Usage: ./install-host.sh <extension-id>"
  echo "  Find your extension ID at chrome://extensions/ (Developer mode)"
  exit 1
fi

HOST_NAME="com.mediadownloader.ytdlp"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Host scripts must live OUTSIDE ~/Documents on macOS Sequoia —
# Chrome cannot execute scripts from TCC-protected directories.
HOST_DIR="$HOME/.local/share/media-downloader"
mkdir -p "$HOST_DIR"
cp "$SCRIPT_DIR/yt-dlp-host.py" "$HOST_DIR/"
cp "$SCRIPT_DIR/yt-dlp-host.sh" "$HOST_DIR/" 2>/dev/null || true
cp "$SCRIPT_DIR/fetch-yt-dlp.sh" "$HOST_DIR/" 2>/dev/null || true
cp "$SCRIPT_DIR/fetch-gallery-dl.sh" "$HOST_DIR/" 2>/dev/null || true
chmod +x "$HOST_DIR/yt-dlp-host.py" "$HOST_DIR/yt-dlp-host.sh" 2>/dev/null
HOST_SCRIPT="$HOST_DIR/yt-dlp-host.sh"

# Each Chromium browser reads host manifests from its own folder, so register
# with every one that is installed. Google Chrome always gets one.
if [ "$(uname)" = "Darwin" ]; then
  AS="$HOME/Library/Application Support"
  CHROME="$AS/Google/Chrome"
  BROWSERS=("$CHROME" "$AS/Google/Chrome Beta" "$AS/Google/Chrome Dev" "$AS/Google/Chrome Canary"
    "$AS/Chromium" "$AS/BraveSoftware/Brave-Browser" "$AS/Microsoft Edge" "$AS/Arc/User Data" "$AS/Vivaldi")
else
  CHROME="$HOME/.config/google-chrome"
  BROWSERS=("$CHROME" "$HOME/.config/chromium" "$HOME/.config/BraveSoftware/Brave-Browser" "$HOME/.config/microsoft-edge")
fi

echo "Installed native messaging host:"
for B in "${BROWSERS[@]}"; do
  [ "$B" = "$CHROME" ] || [ -d "$B" ] || continue
  TARGET_DIR="$B/NativeMessagingHosts"
  mkdir -p "$TARGET_DIR"
  cat > "$TARGET_DIR/$HOST_NAME.json" << EOF
{
  "name": "$HOST_NAME",
  "description": "yt-dlp native messaging host for Media Downloader",
  "path": "$HOST_SCRIPT",
  "type": "stdio",
  "allowed_origins": [
    "chrome-extension://$EXT_ID/"
  ]
}
EOF
  echo "  Manifest: $TARGET_DIR/$HOST_NAME.json"
done
echo "  Script:   $HOST_SCRIPT"
echo "  Extension: $EXT_ID"
echo ""
echo "Reload the extension in chrome://extensions/ to activate."
