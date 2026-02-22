#!/usr/bin/env bash
# Install csv-mini to ~/bin
set -euo pipefail

DEST="$HOME/bin"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SOURCE="$SCRIPT_DIR/csv_mini/cli.py"

mkdir -p "$DEST"
cp "$SOURCE" "$DEST/csv"
chmod +x "$DEST/csv"

echo "Installed csv to $DEST/csv"
