#!/usr/bin/env bash
# Installs the shared scripts (county-map generator + SEO checks) into an
# Astro project's scripts/ folder.
#
# Usage:
#   ./install.sh /path/to/astro-project
#   ./install.sh /path/to/astro-project --seo-checks-only
#   ./install.sh /path/to/astro-project --county-map-only
#   ./install.sh /path/to/astro-project --seed-only
#   ./install.sh /path/to/astro-project --placeholder-audit-only

set -euo pipefail

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="${1:-}"
MODE="${2:-all}"

if [ -z "$TARGET" ]; then
  echo "Usage: $0 <target-astro-project-path> [--seo-checks-only|--county-map-only|--seed-only|--placeholder-audit-only]"
  exit 1
fi

if [ ! -d "$TARGET" ]; then
  echo "Error: target directory does not exist: $TARGET"
  exit 1
fi

DEST="$TARGET/scripts"
mkdir -p "$DEST"

install_county_map() {
  cp "$SRC_DIR/generate-county-map.mjs" "$DEST/generate-county-map.mjs"
  mkdir -p "$TARGET/.claude/commands"
  cp "$SRC_DIR/.claude/commands/county-map.md" "$TARGET/.claude/commands/county-map.md"
  if [ ! -f "$DEST/county-map.config.json" ]; then
    cp "$SRC_DIR/county-map.config.example.json" "$DEST/county-map.config.json"
    echo "✓ Installed generate-county-map.mjs + a starter county-map.config.json (edit this file for your project)"
  else
    echo "✓ Installed generate-county-map.mjs (county-map.config.json already exists, left untouched)"
  fi
}

install_seo_checks() {
  mkdir -p "$DEST/seo-checks"
  cp "$SRC_DIR/seo-checks/core.mjs" "$DEST/seo-checks/core.mjs"
  cp "$SRC_DIR/seo-checks/check-word-count.mjs" "$DEST/seo-checks/check-word-count.mjs"
  cp "$SRC_DIR/seo-checks/check-metadata-lengths.mjs" "$DEST/seo-checks/check-metadata-lengths.mjs"
  cp "$SRC_DIR/seo-checks/check-page-uniqueness.mjs" "$DEST/seo-checks/check-page-uniqueness.mjs"
  cp "$SRC_DIR/seo-checks/check-intro-uniqueness.mjs" "$DEST/seo-checks/check-intro-uniqueness.mjs"
  mkdir -p "$TARGET/.claude/commands"
  cp "$SRC_DIR/.claude/commands/seo-check.md" "$TARGET/.claude/commands/seo-check.md"
  if [ ! -f "$DEST/seo-checks.config.mjs" ]; then
    cp "$SRC_DIR/seo-checks/seo-checks.config.example.mjs" "$DEST/seo-checks.config.mjs"
    echo "✓ Installed seo-checks/ scripts + /seo-check command + a starter seo-checks.config.mjs (edit this file for your project — it needs your own data imports and title/description logic)"
  else
    echo "✓ Installed seo-checks/ scripts + /seo-check command (seo-checks.config.mjs already exists, left untouched)"
  fi
}

install_seed() {
  mkdir -p "$DEST/seed" "$TARGET/.claude/commands"
  cp "$SRC_DIR/seed/core.mjs" "$DEST/seed/core.mjs"
  cp "$SRC_DIR/seed/seed-scan.mjs" "$DEST/seed/seed-scan.mjs"
  # Default config for astro-business-builder sites. To customize, copy it to
  # scripts/seed.config.mjs — the scanner prefers that file and install never touches it.
  cp "$SRC_DIR/seed/seed.config.mjs" "$DEST/seed/seed.config.mjs"
  cp "$SRC_DIR/.claude/commands/seed-page.md" "$TARGET/.claude/commands/seed-page.md"
  echo "✓ Installed seed/ scanner + /seed-page command (.claude/commands/seed-page.md)"
}

install_placeholder_audit() {
  mkdir -p "$TARGET/.claude/commands"
  cp "$SRC_DIR/.claude/commands/placeholder-audit.md" "$TARGET/.claude/commands/placeholder-audit.md"
  echo "✓ Installed /placeholder-audit command (.claude/commands/placeholder-audit.md)"
}

case "$MODE" in
  --seo-checks-only) install_seo_checks ;;
  --county-map-only) install_county_map ;;
  --seed-only) install_seed ;;
  --placeholder-audit-only) install_placeholder_audit ;;
  all|*) install_county_map; install_seo_checks; install_seed; install_placeholder_audit ;;
esac

echo ""
echo "Done. See $SRC_DIR/README.md for usage."
