#!/usr/bin/env bash
set -euo pipefail

VAULT="${HOME}/Documents/ObsidianVaults/rdm-atlas"
SITE="${HOME}/workspace/rdm-wiki"
CONTENT="${SITE}/content"

if [[ ! -d "$VAULT" ]]; then
  echo "Vault not found: $VAULT" >&2
  exit 1
fi

cd "$SITE"

# Safety: ensure we're in a git repo
git rev-parse --is-inside-work-tree >/dev/null

echo "==> Sync vault -> Quartz content"
mkdir -p "$CONTENT"

# Copy markdown + assets, delete removed files, exclude private/obsidian noise
rsync -av --delete \
  --exclude ".obsidian/" \
  --exclude ".trash/" \
  --exclude "_private/" \
  --exclude "*.canvas" \
  --exclude "*.log" \
  "${VAULT}/" "${CONTENT}/"

# Ensure Quartz has a homepage at content/index.md
if [[ ! -f "${CONTENT}/index.md" ]]; then
  echo "ERROR: Missing ${CONTENT}/index.md (Quartz homepage)."
  echo "Fix: rename Atlas.md -> index.md in your vault."
  exit 1
fi

echo "==> Build (optional sanity check)"
npx quartz build >/dev/null

echo "==> Git status"
if git diff --quiet && git diff --cached --quiet && [[ -z "$(git status --porcelain)" ]]; then
  echo "No changes to publish."
  exit 0
fi

echo "==> Commit + push"
git add -A

MSG="${1:-Publish $(date '+%Y-%m-%d %H:%M')}"
git commit -m "$MSG"
git push

echo "✅ Published."
