#!/usr/bin/env bash
# Copy ps-pr-review, ps-review-loop, and ps-resolve into a Cursor skills directory.
set -euo pipefail

ROOT="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/skills"
SKILLS=(ps-pr-review ps-review-loop ps-resolve)

usage() {
  cat <<'EOF'
Usage: scripts/install-cursor-skills.sh [--dest DIR | --project REPO]

Copies ps-pr-review, ps-review-loop, and ps-resolve. Replaces only those three
directory names. Does not symlink.

Destination, in order:
  --dest DIR       that directory
  --project REPO   REPO/.cursor/skills
  (default)        the user Agent Store files/skills, when exactly one
                   t*-u* store exists under
                   ~/Library/Application Support/Cursor/AgentStores
  (fallback)       ~/.cursor/skills

Refuses ~/.cursor/skills-cursor.
EOF
}

die() {
  echo "install-cursor-skills: $*" >&2
  exit 1
}

dest=""
project=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    --dest)
      [[ $# -ge 2 ]] || die "--dest needs a directory"
      dest="$2"
      shift 2
      ;;
    --project)
      [[ $# -ge 2 ]] || die "--project needs a repository path"
      project="$2"
      shift 2
      ;;
    *)
      die "unknown argument: $1"
      ;;
  esac
done

if [[ -n "$dest" && -n "$project" ]]; then
  die "pass only one of --dest or --project"
fi

if [[ -n "$project" ]]; then
  [[ -d "$project" ]] || die "not a directory: $project"
  dest="$(CDPATH= cd -- "$project" && pwd)/.cursor/skills"
fi

if [[ -z "$dest" ]]; then
  store_root="${HOME}/Library/Application Support/Cursor/AgentStores"
  matches=()
  if [[ -d "$store_root" ]]; then
    while IFS= read -r found; do
      matches+=("$found")
    done < <(find "$store_root" -maxdepth 3 -type d -name 't*-u*' | sort)
  fi
  if [[ ${#matches[@]} -eq 1 ]]; then
    dest="${matches[0]}/files/skills"
  else
    dest="${HOME}/.cursor/skills"
  fi
fi

refuse_skills_cursor() {
  case "$1" in
    */.cursor/skills-cursor|*/.cursor/skills-cursor/*)
      die "refusing to write into skills-cursor ($1)"
      ;;
  esac
}

refuse_skills_cursor "$dest"

if [[ -d "$dest" ]]; then
  dest="$(CDPATH= cd -- "$dest" && pwd)"
else
  parent="$(dirname "$dest")"
  base="$(basename "$dest")"
  refuse_skills_cursor "$parent/$base"
  mkdir -p "$parent"
  dest="$(CDPATH= cd -- "$parent" && pwd)/$base"
fi

refuse_skills_cursor "$dest"
mkdir -p "$dest"

src_real="$(CDPATH= cd -- "$SRC" && pwd)"
if [[ "$dest" == "$src_real" ]]; then
  die "refusing to install over the pack source ($dest)"
fi

for name in "${SKILLS[@]}"; do
  [[ -f "$SRC/$name/SKILL.md" ]] || die "missing $SRC/$name/SKILL.md"
done

for name in "${SKILLS[@]}"; do
  rm -rf "$dest/$name"
  cp -R "$SRC/$name" "$dest/$name"
done

echo "Installed into $dest"
echo "Reload Cursor, then run:"
for name in "${SKILLS[@]}"; do
  echo "  /$name"
done
