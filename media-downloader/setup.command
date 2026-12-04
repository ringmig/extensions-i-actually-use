#!/bin/bash
# Double-click once per Mac. Fetches yt-dlp and ffmpeg and registers the native
# host with Chrome, so nothing has to be installed beforehand. Safe to re-run:
# it also refreshes the host after the extension folder has been updated.
set -e
cd "$(dirname "$0")"

# The "key" in manifest.json pins this ID on every machine.
EXT_ID="jmhedjechefldglimlldkckbgakhlnif"
# Must match HOST_DIR in install-host.sh.
BIN_DIR="$HOME/.local/share/media-downloader/bin"
mkdir -p "$BIN_DIR"

echo "Checking yt-dlp..."
./fetch-yt-dlp.sh "$BIN_DIR" || true
"$BIN_DIR/yt-dlp" --version

echo "Checking gallery-dl (Instagram stories)..."
./fetch-gallery-dl.sh "$BIN_DIR" || true
"$BIN_DIR/gallery-dl" --version

if [ ! -x "$BIN_DIR/ffmpeg" ]; then
  echo "Fetching ffmpeg..."
  [ "$(uname -m)" = "arm64" ] && ARCH=arm64 || ARCH=amd64
  TMP="$(mktemp -d)"
  curl -fL --progress-bar -o "$TMP/ffmpeg.zip" \
    "https://ffmpeg.martin-riedl.de/redirect/latest/macos/$ARCH/release/ffmpeg.zip"
  unzip -oq "$TMP/ffmpeg.zip" ffmpeg -d "$BIN_DIR"
  rm -rf "$TMP"
  chmod +x "$BIN_DIR/ffmpeg"
fi

# The host itself is a Python script. On a Mac without Python this opens
# Apple's own installer for the command line tools, and setup has to run again after it.
if ! /usr/bin/python3 --version; then
  echo
  echo "SETUP NOT FINISHED: Python is missing. Finish Apple's installer, then double-click setup.command again."
  exit 1
fi

./install-host.sh "$EXT_ID"

# Start the host the way the browser does, so a broken install shows here and not on the first download.
echo
if /usr/bin/python3 -c '
import json, struct, subprocess, sys
msg = json.dumps({"ping": True}).encode()
out = subprocess.run([sys.argv[1]], input=struct.pack("<I", len(msg)) + msg,
                     capture_output=True, timeout=30).stdout
sys.exit(0 if out[4:].startswith(b"{") else 1)
' "$HOME/.local/share/media-downloader/yt-dlp-host.sh"; then
  echo "SETUP DONE. Downloads from YouTube and other video sites work now."
else
  echo "SETUP NOT FINISHED: the downloader did not answer. Send a screenshot of this window."
  exit 1
fi
