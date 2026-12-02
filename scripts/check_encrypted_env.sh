#!/usr/bin/env sh
set -eu

MODE="${1:---staged}"

case "$MODE" in
  --staged|--all) ;;
  *)
    echo "Usage: $0 [--staged|--all]" >&2
    exit 2
    ;;
esac

verify_sops_json() {
  if command -v jq >/dev/null 2>&1; then
    jq -e '
      type == "object"
      and (.sops | type == "object")
      and (.sops.mac | type == "string" and length > 0)
      and (
        [
          (.sops.age // []),
          (.sops.pgp // []),
          (.sops.kms // []),
          (.sops.gcp_kms // []),
          (.sops.azure_kv // []),
          (.sops.hc_vault // [])
        ]
        | map(if type == "array" then length else 0 end)
        | add > 0
      )
      and (
        del(.sops)
        | [.. | scalars]
        | all(. == null or . == "" or (type == "string" and test("^ENC\\[.+\\]$")))
      )
    ' >/dev/null 2>&1
    return $?
  elif command -v python3 >/dev/null 2>&1; then
    python3 -c '
import json, re, sys

try:
    data = json.load(sys.stdin)
except Exception:
    sys.exit(1)

if not isinstance(data, dict):
    sys.exit(1)

sops = data.get("sops")
if not isinstance(sops, dict):
    sys.exit(1)

mac = sops.get("mac")
if not isinstance(mac, str) or not mac:
    sys.exit(1)

key_fields = ("age", "pgp", "kms", "gcp_kms", "azure_kv", "hc_vault")
has_recipient = any(
    isinstance(sops.get(field), list) and len(sops.get(field)) > 0
    for field in key_fields
)
if not has_recipient:
    sys.exit(1)

enc_pattern = re.compile(r"^ENC\[.+\]$")

def all_scalars_encrypted(node):
    if isinstance(node, dict):
        return all(all_scalars_encrypted(v) for v in node.values())
    if isinstance(node, list):
        return all(all_scalars_encrypted(v) for v in node)
    if node is None or node == "":
        return True
    return isinstance(node, str) and bool(enc_pattern.match(node))

payload = {k: v for k, v in data.items() if k != "sops"}
sys.exit(0 if all_scalars_encrypted(payload) else 1)
' >/dev/null 2>&1
    return $?
  else
    echo "Error: install 'jq' or 'python3' to verify SOPS-encrypted env files." >&2
    exit 127
  fi
}

if [ "$MODE" = "--staged" ]; then
  FILES=$(git diff --cached --name-only --diff-filter=ACM)
else
  FILES=$(git ls-files)
fi

if [ -z "$FILES" ]; then
  exit 0
fi

FAILED=0

while IFS= read -r file; do
  [ -z "$file" ] && continue
  base=$(basename "$file")

  case "$base" in
    .env.example.json)
      continue
      ;;
    *.enc.json)
      if [ "$MODE" = "--staged" ]; then
        if ! git show ":$file" | verify_sops_json; then
          echo "ERROR: '$file' is not valid SOPS-encrypted JSON (missing .sops metadata or contains plaintext values)." >&2
          echo "       Encrypt it first with: sops -e -i '$file'" >&2
          FAILED=1
        fi
      else
        if [ -f "$file" ] && ! verify_sops_json < "$file"; then
          echo "ERROR: '$file' is not valid SOPS-encrypted JSON (missing .sops metadata or contains plaintext values)." >&2
          echo "       Encrypt it first with: sops -e -i '$file'" >&2
          FAILED=1
        fi
      fi
      ;;
    .env|.env.*)
      echo "ERROR: Refusing to commit unencrypted env file '$file'." >&2
      echo "       Keep plaintext env files gitignored and commit '*.enc.json' files encrypted with SOPS instead." >&2
      FAILED=1
      ;;
    age.key|*.agekey)
      echo "ERROR: Refusing to commit age private key '$file'." >&2
      FAILED=1
      ;;
  esac
done <<EOF
$FILES
EOF

exit "$FAILED"
