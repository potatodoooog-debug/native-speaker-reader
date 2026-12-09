#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_BUNDLE="$ROOT_DIR/dist/MurMur Reader.app"
APP_EXECUTABLE="$APP_BUNDLE/Contents/MacOS/NativeSpeakerApp"
DESKTOP_LAUNCHER="$HOME/Desktop/MurMur Reader"

cd "$ROOT_DIR"

if [[ ! -d "$ROOT_DIR/.git" ]]; then
  echo "Error: Not a local Git repository ($ROOT_DIR)." >&2
  exit 1
fi

if [[ -n "$(git status --porcelain --untracked-files=no)" ]]; then
  echo "Error: Uncommitted tracked changes detected in $ROOT_DIR." >&2
  echo "Please commit, stash, or discard tracked changes before running local update." >&2
  exit 1
fi

echo "==> Fetching origin/main..."
GIT_TERMINAL_PROMPT=0 GCM_INTERACTIVE=never git fetch origin main --quiet

LOCAL_SHA="$(git rev-parse HEAD)"
REMOTE_SHA="$(git rev-parse origin/main)"

if [[ "$LOCAL_SHA" == "$REMOTE_SHA" ]]; then
  echo "Already up to date at ${LOCAL_SHA:0:7}."
else
  echo "==> Pulling latest commits from origin/main..."
  GIT_TERMINAL_PROMPT=0 GCM_INTERACTIVE=never git pull --ff-only origin main
fi

echo "==> Building NativeSpeakerApp (release)..."
swift build -c release --product NativeSpeakerApp

echo "==> Packaging MurMur Reader.app..."
if [[ -e "$DESKTOP_LAUNCHER" || -L "$DESKTOP_LAUNCHER" ]]; then
  export NSR_CREATE_DESKTOP_ALIAS="${NSR_CREATE_DESKTOP_ALIAS:-1}"
fi
"$ROOT_DIR/Scripts/package-macos-app.sh"

# Cleanly terminate any running MurMur Reader instance launched from this repo's dist bundle.
RUNNING_PIDS="$(ps -ax -o pid=,command= | awk -v target="$APP_EXECUTABLE" 'index($0, target) { print $1 }')"
if [[ -n "$RUNNING_PIDS" ]]; then
  echo "==> Closing running MurMur Reader..."
  while IFS= read -r pid; do
    [[ -n "$pid" ]] && kill -TERM "$pid" 2>/dev/null || true
  done <<< "$RUNNING_PIDS"

  for _ in {1..50}; do
    STILL_RUNNING=0
    while IFS= read -r pid; do
      if [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null; then
        STILL_RUNNING=1
        break
      fi
    done <<< "$RUNNING_PIDS"
    if [[ "$STILL_RUNNING" == "0" ]]; then
      break
    fi
    sleep 0.1
  done
fi

echo "==> Opening $APP_BUNDLE..."
open "$APP_BUNDLE"
echo "Update complete."
