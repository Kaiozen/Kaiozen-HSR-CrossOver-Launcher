#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

REPO="Kaiozen/Kaiozen-HSR-CrossOver-Launcher"
TAG="v0.1.9"
ASSET="$ROOT/dist/Kaiozen-HSR-CrossOver-Launcher-v0.1.9-macOS.zip"

command -v gh >/dev/null 2>&1 || { echo "GitHub CLI (gh) is not installed."; exit 1; }
gh auth status >/dev/null

if [[ ! -d .git ]]; then
  git init -b main
fi

git add .
if ! git diff --cached --quiet; then
  git commit -m "Initial public HSR CrossOver launcher"
fi

if gh repo view "$REPO" >/dev/null 2>&1; then
  if ! git remote get-url origin >/dev/null 2>&1; then
    git remote add origin "https://github.com/$REPO.git"
  fi
  git push -u origin main
else
  gh repo create "$REPO" \
    --public \
    --description "Honkai: Star Rail DX11 launcher helper for CrossOver Preview on macOS" \
    --source=. \
    --remote=origin \
    --push
fi

if [[ -f "$ASSET" ]]; then
  if gh release view "$TAG" --repo "$REPO" >/dev/null 2>&1; then
    echo "Release $TAG already exists. Source was pushed; release was not replaced."
  else
    gh release create "$TAG" "$ASSET" \
      --repo "$REPO" \
      --title "Kaiozen HSR CrossOver Launcher $TAG" \
      --notes-file "$ROOT/release-notes/v0.1.9.md"
  fi
else
  echo
  echo "Source was pushed, but the macOS release ZIP is missing."
  echo "Run Scripts/BUILD-MAC-APP.command first, then run this publisher again to create the release."
fi

echo
echo "PUBLISHED=https://github.com/$REPO"
