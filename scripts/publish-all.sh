#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

VERSION="${VERSION:-}"
SLUG_PREFIX="${SLUG_PREFIX:-miniade-}"
TAGS="${TAGS:-latest}"
CHANGELOG="${CHANGELOG:-release ${VERSION:-unknown}}"
DRY_RUN="${DRY_RUN:-false}"
REGISTRY="${CLAWHUB_REGISTRY:-https://clawhub.ai/api/v1}"
TOKEN="${CLAWHUB_TOKEN:-}"
SKILLS_ROOT="${SKILLS_ROOT:-skills}"
SKILL_DIR="${SKILL_DIR:-}"
SLUG_DEFAULT="${SLUG_DEFAULT:-your-skill-name}"
NAME_DEFAULT="${NAME_DEFAULT:-Your Skill Name}"
SLUG="${SLUG:-}"
NAME="${NAME:-}"

if [[ -z "$VERSION" ]]; then
  echo "Error: VERSION is required (env)." >&2
  exit 2
fi

if [[ -z "$TOKEN" && -f "$HOME/.config/clawhub/config.json" ]]; then
  TOKEN="$(python3 - <<'PY'
import json, os
p=os.path.expanduser('~/.config/clawhub/config.json')
print(json.load(open(p)).get('token',''))
PY
)"
fi

if [[ -z "$TOKEN" ]]; then
  echo "Error: CLAWHUB_TOKEN is required (env or ~/.config/clawhub/config.json)." >&2
  exit 2
fi

publish_one() {
  local skill_dir="$1"
  local skill_slug="$2"
  local skill_name="$3"

  if [[ ! -d "$skill_dir" ]]; then
    echo "Error: skill directory does not exist: $skill_dir" >&2
    exit 2
  fi

  local payload
  payload="$(python3 - <<PY
import json
print(json.dumps({
  'slug': '$skill_slug',
  'displayName': '$skill_name',
  'version': '$VERSION',
  'changelog': '$CHANGELOG',
  'tags': [t.strip() for t in '$TAGS'.split(',') if t.strip()],
  'acceptLicenseTerms': True,
}))
PY
)"

  if [[ "$DRY_RUN" == "true" || "$DRY_RUN" == "1" ]]; then
    echo "[DRY_RUN] publish $skill_slug@$VERSION from $skill_dir to $REGISTRY"
    return 0
  fi

  local tmp_body http_code body
  tmp_body="$(mktemp)"
  trap 'rm -f "$tmp_body"' RETURN

  local -a CURL_ARGS
  CURL_ARGS=(--silent --show-error --location
    --request POST
    --url "$REGISTRY/skills"
    --header "Authorization: Bearer $TOKEN"
    --header "User-Agent: openclaw-skill-repo-template"
    --form "payload=$payload")

  while IFS= read -r -d '' file; do
    rel="${file#$skill_dir/}"
    mime="$(file --brief --mime-type "$file")"
    CURL_ARGS+=( --form "files=@$file;filename=$rel;type=$mime" )
  done < <(find "$skill_dir" -type f -print0 | sort -z)

  http_code="$(curl "${CURL_ARGS[@]}" --write-out '%{http_code}' --output "$tmp_body")"
  body="$(cat "$tmp_body")"

  if [[ "$http_code" != "200" && "$http_code" != "201" ]]; then
    echo "Publish failed for $skill_slug: HTTP $http_code" >&2
    echo "$body" >&2
    exit 22
  fi

  echo "$body"
}

if [[ -n "$SKILL_DIR" ]]; then
  final_slug="${SLUG:-${SLUG_PREFIX}${SLUG_DEFAULT}}"
  final_name="${NAME:-$NAME_DEFAULT}"
  publish_one "$SKILL_DIR" "$final_slug" "$final_name"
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
    base="$(basename "$dir")"
    publish_one "$dir" "${SLUG_PREFIX}${base}" "$base"
  done
fi
