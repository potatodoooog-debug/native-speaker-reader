#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RUN_PACKAGE=0
RUN_AI_VALIDATION=1

usage() {
  cat <<'EOF'
Usage: Scripts/verify-round.sh [options]

Runs the standard round verification harness:
  swift build
  swift run NativeSpeakerCoreChecks
  swift run NativeSpeakerExplainQualityChecks
  swift run NativeSpeakerSmokeTests
  swift run NativeSpeakerAIValidation
  Dashboard inline script parse
  git diff --check

Options:
  --package            Also build dist/MurMur Reader.app and refresh the Desktop launcher.
  --no-ai-validation   Skip NativeSpeakerAIValidation for a faster local-only pass.
  -h, --help           Show this help.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --package)
      RUN_PACKAGE=1
      shift
      ;;
    --no-ai-validation)
      RUN_AI_VALIDATION=0
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

cd "$ROOT_DIR"

step() {
  printf '\n==> %s\n' "$1"
}

run() {
  printf '+'
  printf ' %q' "$@"
  printf '\n'
  "$@"
}

step "Build"
run swift build

step "Core checks"
run swift run NativeSpeakerCoreChecks

step "Explain quality checks"
run swift run NativeSpeakerExplainQualityChecks

step "Smoke tests"
run swift run NativeSpeakerSmokeTests

if [[ "$RUN_AI_VALIDATION" == "1" ]]; then
  step "AI validation"
  run swift run NativeSpeakerAIValidation
else
  step "AI validation"
  echo "Skipped by --no-ai-validation."
fi

step "Dashboard inline script parse"
echo "+ node dashboard inline script parse"
node - <<'NODE'
const fs = require('fs');
const html = fs.readFileSync('Docs/dashboard.html', 'utf8');
const scripts = [...html.matchAll(/<script[^>]*>([\s\S]*?)<\/script>/gi)].map((match) => match[1]);
for (const script of scripts) {
  new Function(script);
}
console.log(`dashboard inline scripts parsed: ${scripts.length}`);
NODE

step "Diff whitespace check"
run git diff --check

if [[ "$RUN_PACKAGE" == "1" ]]; then
  step "Package macOS app"
  echo "+ NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh"
  NSR_CREATE_DESKTOP_ALIAS=1 "$ROOT_DIR/Scripts/package-macos-app.sh"
fi

printf '\nRound verification passed.\n'
