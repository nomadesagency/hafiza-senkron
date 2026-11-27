#!/usr/bin/env bash
# hafiza-senkron · guard.sh
#
# SessionStart hook. Runs every time Claude Code opens the project.
# - If this machine's memory path is not linked to the synced memory/ folder,
#   repairs it with link.sh (local memory is backed up first, nothing deleted).
# - Reports backups waiting to be merged, sync-service conflict copies, and
#   memory piling up under another local key for the same project.
# Prints nothing when everything is fine. Output goes into Claude's context.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="${CLAUDE_PROJECT_DIR:-$(cd "$SCRIPT_DIR/../.." && pwd)}"
KEY="$ROOT"
if top="$(git -C "$ROOT" rev-parse --show-toplevel 2>/dev/null)"; then KEY="$top"; fi
ENCODED="$(python3 "$SCRIPT_DIR/encode.py" "$KEY")"
PROJECTS="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/projects"
LOCAL="$PROJECTS/$ENCODED/memory"
REAL="$KEY/memory"
HEADER="MEMORY SYNC (hafiza-senkron): tell the user about these at the start of your reply:"

if [ ! -d "$REAL" ]; then
  echo "$HEADER"
  echo "- $REAL does not exist. The cloud drive may still be syncing. Memory from this session stays on this machine."
  exit 0
fi

msgs=()

# 0) Has Claude Code changed how it names project folders? Then our path is
#    wrong too: warn and do not touch anything.
drift="$(python3 "$SCRIPT_DIR/encode.py" --check-stdin 2>/dev/null)"
if [ -n "$drift" ]; then
  msgs+=("Claude Code named this session's folder differently from encode.py (expected / actual: $drift). The memory link may point to the wrong place, so automatic repair was skipped. Check for a newer hafiza-senkron.")
# 1) Link missing or wrong: repair
elif ! { [ -L "$LOCAL" ] && [ "$(readlink "$LOCAL")" = "$REAL" ]; }; then
  if out="$(CLAUDE_PROJECT_DIR="$KEY" bash "$SCRIPT_DIR/link.sh" 2>&1)" \
     && [ -L "$LOCAL" ] && [ "$(readlink "$LOCAL")" = "$REAL" ]; then
    msgs+=("Memory was not linked on this machine; repaired automatically. If a backup is listed below, merge it now.")
  else
    msgs+=("Automatic repair FAILED; this machine's memory is not synced. link.sh said: $(printf '%s' "$out" | tail -3 | tr '\n' ' ')")
  fi
fi

# 2) Machine backups waiting to be merged
for d in "$REAL"/_machine-backup-*/; do
  [ -d "$d" ] || continue
  n="$(find "$d" -maxdepth 1 -name '*.md' | wc -l | tr -d ' ')"
  msgs+=("Backup waiting to be merged: memory/$(basename "$d") ($n file(s)). Merge facts that are missing from memory/, ask the user about real contradictions, then delete the folder.")
done

# 3) Conflict copies (Google Drive "name (1).md", Dropbox "conflicted copy", Syncthing)
while IFS= read -r f; do
  [ -n "$f" ] && msgs+=("Sync conflict copy: ${f#"$KEY"/}. Merge it into the original file, then delete it.")
done < <(find "$REAL" -maxdepth 2 \( -name '* ([0-9]*)*' -o -iname '*conflicted copy*' -o -name '*.sync-conflict-*' \) 2>/dev/null)

# 4) Memory under another local key for this project (opened from a different path)
NAME_ENC="$(python3 -c 'import re,sys; print(re.sub(r"[^a-zA-Z0-9]", "-", sys.argv[1]))' "$(basename "$KEY")")"
for d in "$PROJECTS"/*"$NAME_ENC"/; do
  d="${d%/}"
  [ "$d" = "$PROJECTS/$ENCODED" ] && continue
  m="$d/memory"
  if [ -d "$m" ] && [ ! -L "$m" ] && [ -n "$(ls -A "$m" 2>/dev/null)" ]; then
    msgs+=("Unsynced local memory for a project with the same name: $m. If it is this project opened from another path, merge it into memory/.")
  fi
done

if [ ${#msgs[@]} -gt 0 ]; then
  echo "$HEADER"
  printf -- '- %s\n' "${msgs[@]}"
fi
exit 0
