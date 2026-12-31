#!/usr/bin/env bash
# Save and list firmware versions. A version is a git tag (v1, v2, ...) on the
# commit it was built from, plus its UF2 files in versions/<tag>/. The files are
# kept because west.yml follows branches, so a commit alone does not determine
# the firmware; the tag message records the source revisions used.
set -euo pipefail
cd "$(dirname "$0")/.."

latest_version() {
  git for-each-ref --count=1 --sort=-v:refname --format='%(refname:short)' 'refs/tags/v[0-9]*'
}

save_version() {
  local note="$1" inputs latest version half
  [ -n "$note" ] || {
    echo 'Describe the version: make save-version NOTE="what changed"' >&2
    exit 1
  }
  [ -z "$(git status --porcelain)" ] || {
    echo "Commit your changes first, so the version matches a commit." >&2
    exit 1
  }
  inputs="$(./scripts/build.sh inputs)"
  for half in left right; do
    if [ ! -f "artifacts/$half.uf2" ] || [ "$(cat "artifacts/$half.inputs")" != "$inputs" ]; then
      echo "artifacts/$half.uf2 is missing or out of date - run 'make build' first." >&2
      exit 1
    fi
  done
  cmp -s artifacts/left.revisions artifacts/right.revisions || {
    echo "The halves were built from different ZMK or Zephyr sources - run 'make build' first." >&2
    exit 1
  }

  latest="$(latest_version)"
  version="v$((${latest#v} + 1))"
  mkdir -p "versions/$version"
  cp artifacts/left.uf2 artifacts/right.uf2 "versions/$version/"
  git tag -a "$version" -m "$note" -m "$(cat artifacts/left.revisions)"
  echo "==> Saved $version. Flash it any time with: make flash VERSION=$version"
}

list_versions() {
  git for-each-ref --sort=-v:refname \
    --format='%(refname:short)  %(creatordate:short)  %(contents:subject)' 'refs/tags/v[0-9]*'
}

case "${1:-}" in
  save) save_version "${2:-}" ;;
  list) list_versions ;;
  *)
    echo "Usage: $0 {save NOTE|list}" >&2
    exit 1
    ;;
esac
