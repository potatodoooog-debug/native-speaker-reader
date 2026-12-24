#!/usr/bin/env bash
set -euo pipefail

LOCAL_SIGNER_CN="MurMur Reader Local Signer"
SECURITY_BIN="/usr/bin/security"
OPENSSL_BIN="/usr/bin/openssl"
CODESIGN_BIN="/usr/bin/codesign"
PLISTBUDDY_BIN="/usr/libexec/PlistBuddy"

CHECK_ONLY=0
RESIGN_APP_PATH=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --check-only)
      CHECK_ONLY=1
      shift
      ;;
    --resign-app)
      if [[ $# -lt 2 ]]; then
        echo "Missing app bundle path after --resign-app" >&2
        exit 2
      fi
      RESIGN_APP_PATH="$2"
      shift 2
      ;;
    *)
      echo "Unknown option: $1" >&2
      echo "Usage: $0 [--check-only] [--resign-app <path/to/MurMur Reader.app>]" >&2
      exit 2
      ;;
  esac
done

resolve_login_keychain() {
  local kc
  kc="$("$SECURITY_BIN" login-keychain 2>/dev/null | tr -d '[:space:]"')"
  if [[ -z "$kc" || ! -f "$kc" ]]; then
    kc="$HOME/Library/Keychains/login.keychain-db"
  fi
  printf '%s' "$kc"
}

find_preferred_identity() {
  local keychain_arg=("$@")
  local output
  output="$("$SECURITY_BIN" find-identity -v -p codesigning "${keychain_arg[@]}" 2>/dev/null || true)"

  python3 - "$LOCAL_SIGNER_CN" "$output" <<'PY'
import re
import sys

local_cn = sys.argv[1]
text = sys.argv[2]
pattern = re.compile(r'^\s*\d+\)\s+([0-9A-Fa-f]{40})\s+"([^"]+)"', re.MULTILINE)

dev_id = None
apple_dev = None
local_signer = None

for match in pattern.finditer(text):
    sha1, name = match.group(1).upper(), match.group(2)
    if "Developer ID Application:" in name and dev_id is None:
        dev_id = (sha1, name, "apple-developer")
    elif "Apple Development:" in name and apple_dev is None:
        apple_dev = (sha1, name, "apple-developer")
    elif local_cn in name and local_signer is None:
        local_signer = (sha1, name, "local-signer")

chosen = dev_id or apple_dev or local_signer
if chosen:
    print(f"{chosen[0]}\t{chosen[1]}\t{chosen[2]}")
PY
}

create_local_signer_identity() {
  local login_keychain="$1"
  local tmp_dir
  tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/nsr-codesign.XXXXXX")"
  chmod 700 "$tmp_dir"
  trap 'rm -rf "$tmp_dir"' RETURN

  local openssl_cfg="$tmp_dir/openssl.cnf"
  cat > "$openssl_cfg" <<EOF
[req]
distinguished_name = req_dn
x509_extensions = v3_codesign
prompt = no

[req_dn]
CN = $LOCAL_SIGNER_CN

[v3_codesign]
basicConstraints = critical,CA:FALSE
keyUsage = critical,digitalSignature
extendedKeyUsage = critical,codeSigning
EOF

  local p12_pass
  p12_pass="$("$OPENSSL_BIN" rand -hex 24)"

  echo "Generating 10-year local code-signing identity: $LOCAL_SIGNER_CN..."
  "$OPENSSL_BIN" req -x509 -newkey rsa:2048 -nodes \
    -keyout "$tmp_dir/signer.key" \
    -out "$tmp_dir/signer.pem" \
    -days 3650 \
    -sha256 \
    -config "$openssl_cfg" >/dev/null 2>&1

  "$OPENSSL_BIN" pkcs12 -export \
    -out "$tmp_dir/signer.p12" \
    -inkey "$tmp_dir/signer.key" \
    -in "$tmp_dir/signer.pem" \
    -name "$LOCAL_SIGNER_CN" \
    -passout "pass:$p12_pass" >/dev/null 2>&1

  echo "Importing identity into login keychain..."
  "$SECURITY_BIN" import "$tmp_dir/signer.p12" \
    -k "$login_keychain" \
    -P "$p12_pass" \
    -T "$CODESIGN_BIN" >/dev/null

  echo "Trusting identity for local code signing (macOS may ask once for your login password or Touch ID)..."
  "$SECURITY_BIN" add-trusted-cert \
    -d -r trustRoot -p codeSign \
    -k "$login_keychain" \
    "$tmp_dir/signer.pem"
}

clean_bundle_xattrs() {
  local bundle_path="$1"
  xattr -cr "$bundle_path" 2>/dev/null || true
  xattr -d com.apple.FinderInfo "$bundle_path" 2>/dev/null || true
  xattr -d 'com.apple.fileprovider.fpfs#P' "$bundle_path" 2>/dev/null || true
}

resign_app_atomically() {
  local target_app="$1"
  local identity_sha1="$2"
  local signing_mode="$3"

  if [[ ! -d "$target_app" ]]; then
    echo "App bundle not found: $target_app" >&2
    exit 1
  fi

  local abs_target parent_dir base_name stage_root staging_app dest_staging_app backup_app plist_path
  abs_target="$(cd "$(dirname "$target_app")" && pwd)/$(basename "$target_app")"
  parent_dir="$(dirname "$abs_target")"
  base_name="$(basename "$abs_target" .app)"
  stage_root="$(mktemp -d "${TMPDIR:-/tmp}/nsr-resign.XXXXXX")"
  chmod 700 "$stage_root"
  trap 'rm -rf "$stage_root"' RETURN
  staging_app="$stage_root/$base_name.app"
  dest_staging_app="$parent_dir/.$base_name.signing-$$.app"
  backup_app="$parent_dir/.$base_name.backup-$$.app"

  rm -rf "$dest_staging_app" "$backup_app"
  ditto --noextattr --norsrc "$abs_target" "$staging_app"
  clean_bundle_xattrs "$staging_app"

  plist_path="$staging_app/Contents/Info.plist"
  if [[ -f "$plist_path" ]]; then
    "$PLISTBUDDY_BIN" -c "Set :NSRCodeSigningMode $signing_mode" "$plist_path" 2>/dev/null \
      || "$PLISTBUDDY_BIN" -c "Add :NSRCodeSigningMode string $signing_mode" "$plist_path"
  fi

  echo "Re-signing fresh copy with mode '$signing_mode'..."
  clean_bundle_xattrs "$staging_app"
  "$CODESIGN_BIN" --force --sign "$identity_sha1" "$staging_app"
  clean_bundle_xattrs "$staging_app"
  "$CODESIGN_BIN" --verify --deep --strict "$staging_app"

  ditto --noextattr --norsrc "$staging_app" "$dest_staging_app"
  clean_bundle_xattrs "$dest_staging_app"

  mv "$abs_target" "$backup_app"
  if ! mv "$dest_staging_app" "$abs_target"; then
    mv "$backup_app" "$abs_target"
    rm -rf "$dest_staging_app"
    echo "Failed to swap signed bundle into place; restored original app." >&2
    exit 1
  fi
  rm -rf "$backup_app"
  clean_bundle_xattrs "$abs_target"
  echo "Successfully re-signed: $abs_target ($signing_mode)"
}

LOGIN_KEYCHAIN="$(resolve_login_keychain)"
RESOLVED="$(find_preferred_identity)"

if [[ "$CHECK_ONLY" == "1" ]]; then
  if [[ -n "$RESOLVED" ]]; then
    IFS=$'\t' read -r ID_SHA1 ID_NAME ID_MODE <<< "$RESOLVED"
    echo "$ID_NAME"
    exit 0
  fi
  exit 1
fi

if [[ -z "$RESOLVED" ]]; then
  create_local_signer_identity "$LOGIN_KEYCHAIN"
  RESOLVED="$(find_preferred_identity "$LOGIN_KEYCHAIN")"
  if [[ -z "$RESOLVED" ]]; then
    RESOLVED="$(find_preferred_identity)"
  fi
fi

if [[ -z "$RESOLVED" ]]; then
  echo "Could not verify a valid code-signing identity in $LOGIN_KEYCHAIN." >&2
  exit 1
fi

IFS=$'\t' read -r ID_SHA1 ID_NAME ID_MODE <<< "$RESOLVED"
echo "Persistent signing identity ready: $ID_NAME ($ID_MODE)"

if [[ -n "$RESIGN_APP_PATH" ]]; then
  resign_app_atomically "$RESIGN_APP_PATH" "$ID_SHA1" "$ID_MODE"
fi
