#!/usr/bin/env bash
# Check that versions are saved from the right firmware and can be selected again.
# Runs in a throwaway repository and never reaches a real flash.
set -euo pipefail
source_root="$(cd "$(dirname "$0")/.." && pwd)"
workspace="$(mktemp -d)"
trap 'rm -rf "$workspace"' EXIT
cd "$workspace"

fail() {
  echo "FAILED: $1" >&2
  exit 1
}

commit() {
  git add -A
  git commit -qm "$1"
}

# Stand-in for a build: records what version.sh reads from a real one.
fake_build() {
  local half
  for half in left right; do
    echo "$half firmware $1" >"artifacts/$half.uf2"
    echo "zmk $1" >"artifacts/$half.revisions"
    ./scripts/build.sh inputs >"artifacts/$half.inputs"
  done
}

expect_refusal() {
  local reason="$1" tags_before
  shift
  tags_before="$(git tag)"
  if ./scripts/version.sh save "$@" >/dev/null 2>&1; then
    fail "saved a version despite $reason"
  fi
  [ "$(git tag)" = "$tags_before" ] || fail "created a tag despite $reason"
}

mkdir scripts config artifacts
cp "$source_root"/scripts/{build,flash,version}.sh scripts/
echo "keymap" >config/test.keymap
printf '/artifacts/\n/versions/\n' >.gitignore
# Ignore personal git settings such as commit signing and hooks.
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
git init -q
git config user.name "Version test"
git config user.email "version-test@example.invalid"
commit "first"

fake_build one
./scripts/version.sh save 'first "quoted" note' >/dev/null
echo "changed" >config/test.keymap
commit "second"
expect_refusal "firmware older than config/" "stale"
fake_build two
./scripts/version.sh save "second" >/dev/null
[ "$(git tag)" = $'v1\nv2' ] || fail "expected versions v1 and v2"
[ "$(cat versions/v1/left.uf2)" = "left firmware one" ] || fail "v1 holds the wrong firmware"
[ "$(cat versions/v2/right.uf2)" = "right firmware two" ] || fail "v2 holds the wrong firmware"
[ "$(git tag -l v1 --format='%(contents:subject)')" = 'first "quoted" note' ] || fail "v1 lost its note"
[ "$(git tag -l v2 --format='%(contents:body)')" = "zmk two" ] || fail "v2 does not record its sources"

git tag -a v9 -m "ninth"
./scripts/version.sh save "tenth" >/dev/null
./scripts/version.sh list >list.txt
[ "$(head -1 list.txt | cut -d' ' -f1)" = "v10" ] || fail "v10 should follow v9 and be listed first"
rm list.txt

expect_refusal "an empty note" ""
touch notes.txt
expect_refusal "uncommitted changes" "dirty"
rm notes.txt
echo "zmk other" >artifacts/right.revisions
expect_refusal "halves built from different sources" "mismatched"

if output="$(./scripts/flash.sh left v99 2>&1)"; then
  fail "flashed a version that does not exist"
fi
[[ "$output" == *"versions/v99/left.uf2"* ]] || fail "a missing version is not named: $output"

echo "PASS: versions"
