#!/usr/bin/env bash
set -euo pipefail

# Verify split static bundle archives (site.zip.part*) and optionally extract
# the verified site into a target directory for deployment.
#
# Usage:
#   scripts/verify-bundle.sh [output_dir]

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"

OUT_DIR="${1:-}"
CLEANUP_OUT_DIR=0
WORK_DIR="$(mktemp -d)"

cleanup() {
  rm -rf "$WORK_DIR"
  if [[ "$CLEANUP_OUT_DIR" -eq 1 && -n "$OUT_DIR" ]]; then
    rm -rf "$OUT_DIR"
  fi
}
trap cleanup EXIT

warn() {
  if [[ "${GITHUB_ACTIONS:-}" == "true" ]]; then
    echo "::warning::$*"
  else
    echo "[WARN] $*" >&2
  fi
}

fail() {
  if [[ "${GITHUB_ACTIONS:-}" == "true" ]]; then
    echo "::error::$*"
  else
    echo "[ERROR] $*" >&2
  fi
  exit 1
}

if [[ "$#" -gt 1 ]]; then
  fail "Usage: $0 [output_dir]"
fi

# Collect split archive parts in natural version order (part0, part1, ..., part10).
mapfile -t PARTS < <(
  find "$REPO_ROOT" -maxdepth 1 -type f -name 'site.zip.part*' -printf '%f\n' \
    | LC_ALL=C sort -V
)

if [[ "${#PARTS[@]}" -eq 0 ]]; then
  fail "No site.zip.part* files found in $REPO_ROOT"
fi

echo "Found ${#PARTS[@]} bundle part(s): ${PARTS[*]}"

ZIP_PATH="$WORK_DIR/site.zip"
PART_PATHS=()
for part in "${PARTS[@]}"; do
  PART_PATHS+=("$REPO_ROOT/$part")
done

cat -- "${PART_PATHS[@]}" > "$ZIP_PATH"

echo "Verifying archive integrity with unzip -tq..."
unzip -tq "$ZIP_PATH"

if [[ -z "$OUT_DIR" ]]; then
  OUT_DIR="$(mktemp -d)"
  CLEANUP_OUT_DIR=1
else
  # Reject obviously dangerous extraction targets before wiping.
  RESOLVED_OUT="$(realpath -m -- "$OUT_DIR")"
  RESOLVED_HOME="$(realpath -m -- "${HOME:-/nonexistent}")"
  if [[ "$RESOLVED_OUT" == "/" || "$RESOLVED_OUT" == "." || "$RESOLVED_OUT" == "$RESOLVED_HOME" || "$RESOLVED_OUT" == "$REPO_ROOT" ]]; then
    fail "Refusing to wipe unsafe output directory: $OUT_DIR ($RESOLVED_OUT)"
  fi
  rm -rf -- "$RESOLVED_OUT"
  mkdir -p -- "$RESOLVED_OUT"
  OUT_DIR="$RESOLVED_OUT"
fi

echo "Extracting bundle to $OUT_DIR..."
unzip -q "$ZIP_PATH" -d "$OUT_DIR"

# Required files check.
REQUIRED_FILES=(
  "index.html"
  "manifest.webmanifest"
  "sw.js"
  "registerSW.js"
  ".nojekyll"
)

for rel in "${REQUIRED_FILES[@]}"; do
  if [[ ! -f "$OUT_DIR/$rel" ]]; then
    fail "Missing required file in extracted bundle: $rel"
  fi
done

shopt -s nullglob
JS_FILES=("$OUT_DIR"/assets/*.js)
CSS_FILES=("$OUT_DIR"/assets/*.css)
PDF_WORKERS=("$OUT_DIR"/assets/pdf.worker.min-*.mjs)
shopt -u nullglob

if [[ "${#JS_FILES[@]}" -eq 0 ]]; then
  fail "No assets/*.js files found in extracted bundle"
fi

if [[ "${#CSS_FILES[@]}" -eq 0 ]]; then
  fail "No assets/*.css files found in extracted bundle"
fi

# Non-fatal checks for known upstream bundle issues.
MANIFEST_PATH="$OUT_DIR/manifest.webmanifest"
if command -v python3 >/dev/null 2>&1; then
  while IFS= read -r line; do
    warn "$line"
  done < <(
    python3 - "$MANIFEST_PATH" <<'PY'
import json, sys
with open(sys.argv[1], "r", encoding="utf-8") as f:
    data = json.load(f)
for field in ("start_url", "scope"):
    val = data.get(field)
    if isinstance(val, str) and val.startswith("/") and not val.startswith("//"):
        print(f"manifest.webmanifest uses root-relative {field}={val!r}; consider './' for GitHub Pages subpath compatibility.")
PY
  )
else
  if grep -Eq '"(start_url|scope)"[[:space:]]*:[[:space:]]*"/' "$MANIFEST_PATH"; then
    warn "manifest.webmanifest appears to use root-relative start_url or scope; consider './' for GitHub Pages subpath compatibility."
  fi
fi

# Check JS bundles under assets/ for root-relative pdfjs paths.
if grep -Erl '/pdfjs/(cmaps|standard_fonts)/' -- "${JS_FILES[@]}" >/dev/null 2>&1; then
  while IFS= read -r match_file; do
    rel_file="${match_file#"$OUT_DIR/"}"
    warn "$rel_file references root-relative /pdfjs/cmaps/ or /pdfjs/standard_fonts/; consider relative ./pdfjs/ paths for subpath hosting."
  done < <(grep -Erl '/pdfjs/(cmaps|standard_fonts)/' -- "${JS_FILES[@]}")
fi

# Check sw.js for duplicate precacheAndRoute URLs.
SW_PATH="$OUT_DIR/sw.js"
if command -v python3 >/dev/null 2>&1; then
  while IFS= read -r line; do
    warn "$line"
  done < <(
    python3 - "$SW_PATH" <<'PY'
import collections, re, sys
with open(sys.argv[1], "r", encoding="utf-8") as f:
    content = f.read()
m = re.search(r"precacheAndRoute\(\s*\[(.*?)\]", content, re.S)
if not m:
    sys.exit(0)
urls = re.findall(r'url\s*:\s*["\']([^"\']+)["\']', m.group(1))
dups = sorted(u for u, c in collections.Counter(urls).items() if c > 1)
if dups:
    print("sw.js precacheAndRoute contains duplicate URL(s): " + ", ".join(dups))
PY
  )
else
  warn "python3 not found; skipping sw.js duplicate precache check."
fi

# Check for pdf.worker.min-*.mjs files omitted from sw.js precache.
for worker in "${PDF_WORKERS[@]}"; do
  rel_worker="${worker#"$OUT_DIR/"}"
  if ! grep -Fq "$rel_worker" "$SW_PATH"; then
    warn "$rel_worker is present in the bundle but omitted from sw.js precache."
  fi
done

FILE_COUNT="$(find "$OUT_DIR" -type f | wc -l | tr -d ' ')"
EXTRACTED_SIZE="$(du -sh "$OUT_DIR" | awk '{print $1}')"
echo "Bundle verification passed: $FILE_COUNT files, $EXTRACTED_SIZE extracted."
