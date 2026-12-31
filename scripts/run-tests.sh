#!/usr/bin/env bash
# Run ZMK native-simulator tests while retaining safe incremental build output.
#
# ZMK_SRC_DIR and ZMK_BUILD_DIR come from build.sh. J sets the number of parallel
# cases, and ZMK_TESTS_AUTO_ACCEPT=1 rewrites the snapshots of failing ones.
set -uo pipefail

if [ "$#" -ne 1 ]; then
  echo "Usage: $0 <test suite or case path>" >&2
  exit 1
fi

path="$1"
build_root="$ZMK_BUILD_DIR"
results_log="$build_root/tests/pass-fail.log"
mkdir -p "$build_root/tests"

if [ ! -f "$path/native_sim.keymap" ]; then
  testcases=()
  while IFS= read -r -d '' keymap; do
    testcases+=("$(dirname "$keymap")")
  done < <(find "$path" -name native_sim.keymap -print0)

  if [ "${#testcases[@]}" -eq 0 ]; then
    echo "No native-simulator tests found under $path." >&2
    exit 1
  fi

  : >"$results_log"
  status=0
  printf '%s\0' "${testcases[@]}" | xargs -0 -n 1 -P "${J:-4}" "$0" || status=$?
  sort -k2 "$results_log"
  exit "$status"
fi

absolute_path="$(realpath "$path")"
testcase="${absolute_path##*/tests/}"
echo "Running $testcase:"

build_dir="$build_root/tests/$testcase"
build_log="$build_dir.log"
mkdir -p "$(dirname "$build_dir")"

# CMake arguments force reconfiguration, so pass them only to the first build and
# let Ninja rebuild what changed after that.
build_cmd=(west build -d "$build_dir")
if [ ! -f "$build_dir/build.ninja" ]; then
  build_cmd+=(-s "$ZMK_SRC_DIR" -b native_sim//zmk_test_mock --pristine=auto
    -- -DCONFIG_ASSERT=y "-DZMK_CONFIG=$absolute_path")
fi
if ! "${build_cmd[@]}" >"$build_log" 2>&1; then
  echo "FAILED: $testcase did not build (see $build_log)" | tee -a "$results_log"
  exit 1
fi

"$build_dir/zephyr/zmk.exe" |
  sed -e 's/.*> //' |
  tee "$build_dir/keycode_events_full.log" |
  sed -n -f "$path/events.patterns" >"$build_dir/keycode_events.log"

if ! diff -auZ "$path/keycode_events.snapshot" "$build_dir/keycode_events.log"; then
  if [ -n "${ZMK_TESTS_AUTO_ACCEPT:-}" ]; then
    echo "Auto-accepting failure for $testcase"
    cp "$build_dir/keycode_events.log" "$path/keycode_events.snapshot"
  else
    echo "FAILED: $testcase" | tee -a "$results_log"
    exit 1
  fi
fi

echo "PASS: $testcase" | tee -a "$results_log"
