#!/usr/bin/env bash
# hafiza-senkron · link.sh
#
# One-time setup, once per machine. Claude Code writes project memory to
# ~/.claude/projects/<encoded-project-path>/memory/ (or under $CLAUDE_CONFIG_DIR
# when that is set), which lives only on this
# machine. This script makes that path a symlink to a "memory" folder inside
# your project. When the project sits in a synced folder (Google Drive,
# Dropbox, iCloud Drive, OneDrive), every machine shares the same memory.
#
# Usage (from anywhere):
#   bash .claude/memory-sync/link.sh                 # project = $CLAUDE_PROJECT_DIR or two levels up
#   bash .claude/memory-sync/link.sh --print         # only show the paths, change nothing
#   bash .claude/memory-sync/link.sh --local PATH    # use this exact local memory path
#
# Nothing is deleted. Local memory found on this machine is copied into the
# synced folder (first machine) or into memory/_machine-backup-<host>-<time>/
# (any later machine) before the link is created.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="${CLAUDE_PROJECT_DIR:-$(cd "$SCRIPT_DIR/../.." && pwd)}"
LOCAL_OVERRIDE=""
PRINT_ONLY=0

while [ $# -gt 0 ]; do
  case "$1" in
    --local) LOCAL_OVERRIDE="${2:?--local needs a path}"; shift 2 ;;
    --print) PRINT_ONLY=1; shift ;;
    --root)  ROOT="$(cd "${2:?--root needs a path}" && pwd)"; shift 2 ;;
    -h|--help) sed -n '2,18p' "$0"; exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
done

# Claude Code keys memory by the git repository root when the project is in a
# git repo, otherwise by the folder it was opened in.
KEY="$ROOT"
if top="$(git -C "$ROOT" rev-parse --show-toplevel 2>/dev/null)"; then KEY="$top"; fi

ENCODED="$(python3 "$SCRIPT_DIR/encode.py" "$KEY")"

REAL="$KEY/memory"
LOCAL="${LOCAL_OVERRIDE:-${CLAUDE_CONFIG_DIR:-$HOME/.claude}/projects/$ENCODED/memory}"
STAMP="$(hostname -s 2>/dev/null || echo machine)-$(date +%Y%m%d-%H%M%S)"

echo "Project      : $KEY"
echo "Synced memory: $REAL"
echo "Local path   : $LOCAL"
echo

if [ "$PRINT_ONLY" = 1 ]; then exit 0; fi

if [ -L "$LOCAL" ] && [ "$(readlink "$LOCAL")" = "$REAL" ]; then
  echo "OK: already linked on this machine. Nothing to do."
  exit 0
fi

mkdir -p "$(dirname "$LOCAL")"

# An empty local folder holds nothing worth backing up.
if [ -d "$LOCAL" ] && [ ! -L "$LOCAL" ] && [ -z "$(ls -A "$LOCAL")" ]; then rmdir "$LOCAL"; fi

if [ -d "$LOCAL" ] && [ ! -L "$LOCAL" ]; then
  if [ -d "$REAL" ]; then
    # Another machine set up the synced folder first. Never overwrite it:
    # park this machine's memory inside it for review.
    BACKUP="$REAL/_machine-backup-$STAMP"
    cp -R "$LOCAL" "$BACKUP"
    mv "$LOCAL" "$LOCAL.bak-$STAMP"
    echo "! This machine had its own memory files."
    echo "  Copied to   : $BACKUP"
    echo "  Local parked: $LOCAL.bak-$STAMP"
    echo "  Merge what is worth keeping into memory/, then delete the backup folder."
  else
    # First machine: promote local memory to the synced folder.
    cp -R "$LOCAL" "$LOCAL.bak-$STAMP"
    mv "$LOCAL" "$REAL"
    echo "OK: moved $(find "$REAL" -name '*.md' | wc -l | tr -d ' ') memory file(s) into the synced folder."
    echo "    Safety copy: $LOCAL.bak-$STAMP"
  fi
elif [ -L "$LOCAL" ]; then
  rm "$LOCAL"   # old symlink pointing somewhere else
fi

[ -d "$REAL" ] || { mkdir -p "$REAL"; echo "OK: created empty synced memory folder."; }

ln -s "$REAL" "$LOCAL"

# Prove the link works before calling it done.
PROBE=".link-probe-$$"
: > "$REAL/$PROBE"
if [ -f "$LOCAL/$PROBE" ]; then
  rm -f "$REAL/$PROBE"
  echo "OK: linked. Writes to the local path land in $REAL"
else
  rm -f "$REAL/$PROBE"
  echo "ERROR: link created but the check failed. Look at permissions." >&2
  exit 1
fi
