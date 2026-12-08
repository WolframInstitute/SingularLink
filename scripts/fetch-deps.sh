#!/usr/bin/env bash
set -euo pipefail

project_root="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$project_root/.deps"

fetch() {
  local name="$1" url="$2" revision="$3" target
  target="$project_root/.deps/$name"
  if [[ -d "$target/.git" ]]; then
    if [[ "$(git -C "$target" rev-parse HEAD)" != "$revision" ]] || [[ -n "$(git -C "$target" status --porcelain)" ]]; then
      printf '%s\n' "$target differs from the pinned revision; move it aside before fetching." >&2
      exit 1
    fi
    return
  fi
  git init --quiet "$target"
  git -C "$target" remote add origin "$url"
  git -C "$target" fetch --quiet --depth 1 origin "$revision"
  git -C "$target" checkout --quiet --detach FETCH_HEAD
}

fetch PacletPage https://github.com/WolframInstitute/PacletPage.git a3af5d5ad5f23f6515da453de3d9823c090fc3d6
fetch MarkdownToNotebook https://github.com/WolframInstitute/MarkdownToNotebook.git 5193cf05045a2eef72414bf47026412afca9e64d
fetch WolframParser https://github.com/sw1sh/WolframParser.git b30e75b1060b976f14202a3850f8131242f3a8f7
