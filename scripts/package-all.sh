#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/dist"
SKILLS_ROOT="${SKILLS_ROOT:-$ROOT/skills}"
SKILL_DIR="${SKILL_DIR:-}"
mkdir -p "$OUT"

PKG="${SKILL_CREATOR_PKG:-}"
if [[ -z "$PKG" ]]; then
  NPM_ROOT_GLOBAL="$(npm root -g 2>/dev/null || true)"
  if [[ -n "$NPM_ROOT_GLOBAL" && -f "$NPM_ROOT_GLOBAL/openclaw/skills/skill-creator/scripts/package_skill.py" ]]; then
    PKG="$NPM_ROOT_GLOBAL/openclaw/skills/skill-creator/scripts/package_skill.py"
  elif [[ -f "$HOME/.npm-global/lib/node_modules/openclaw/skills/skill-creator/scripts/package_skill.py" ]]; then
    PKG="$HOME/.npm-global/lib/node_modules/openclaw/skills/skill-creator/scripts/package_skill.py"
  fi
fi

if [[ -z "$PKG" || ! -f "$PKG" ]]; then
  echo "Error: package_skill.py not found. Install openclaw globally or set SKILL_CREATOR_PKG." >&2
  exit 2
fi

package_one() {
  local dir="$1"
  if [[ ! -d "$dir" ]]; then
    echo "Error: skill directory does not exist: $dir" >&2
    exit 2
  fi
  echo "==> Packaging $dir"
  python3 "$PKG" "$dir" "$OUT"
}

if [[ -n "$SKILL_DIR" ]]; then
  package_one "$SKILL_DIR"
else
  if [[ ! -d "$SKILLS_ROOT" ]]; then
    echo "Error: skills root does not exist: $SKILLS_ROOT" >&2
    exit 2
  fi
  mapfile -t skill_dirs < <(find "$SKILLS_ROOT" -mindepth 1 -maxdepth 1 -type d | sort)
  if [[ ${#skill_dirs[@]} -eq 0 ]]; then
    echo "Error: no skills found under $SKILLS_ROOT" >&2
    exit 2
  fi
  for dir in "${skill_dirs[@]}"; do
    package_one "$dir"
  done
fi

ls -la "$OUT"
