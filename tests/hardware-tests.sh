#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tools_dir=${N2T_TOOLS_DIR:-}
projects_dir=${N2T_PROJECTS_DIR:-}

resolve_project_dir() {
  local base_dir=$1
  local project_number=$2
  local candidate

  for candidate in \
    "$base_dir/$project_number" \
    "$base_dir/$(printf '%02d' "$project_number")"; do
    if [[ -d "$candidate" ]]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done

  return 1
}

if [[ ! -f "$tools_dir/HardwareSimulator.sh" ]]; then
  printf 'Set N2T_TOOLS_DIR to the native nand2tetris tools directory.\n' >&2
  exit 2
fi

declare -A project_dirs
for project in 1 2; do
  project_dir=$(resolve_project_dir "$projects_dir" "$project") || {
    printf 'Missing official Project %s fixtures under N2T_PROJECTS_DIR.\n' "$project" >&2
    exit 2
  }
  project_dirs["$project"]="$project_dir"
done

work_dir=$(mktemp -d)
trap 'rm -rf "$work_dir"' EXIT
hardware_dir="$work_dir/hardware"
mkdir -p "$hardware_dir"

for chapter in 01 02; do
  while IFS= read -r -d '' hdl_file; do
    cp "$hdl_file" "$hardware_dir/"
  done < <(find "$repo_root/$chapter" -maxdepth 1 -type f -name '*.hdl' -print0)
done

copy_test_files() {
  local test_root=$1
  while IFS= read -r -d '' test_file; do
    local compare_file="${test_file%.tst}.cmp"
    if [[ ! -f "$compare_file" ]]; then
      printf 'Missing expected output for %s\n' "$test_file" >&2
      exit 1
    fi
    cp "$test_file" "$compare_file" "$hardware_dir/"
  done < <(find "$test_root" -type f -name '*.tst' -print0)
}

for project in 1 2; do
  copy_test_files "${project_dirs[$project]}"
done

run_tests() {
  local dir=$1
  local test_file
  for test_file in "$dir"/*.tst; do
    printf 'Hardware test: %s\n' "$(basename "$test_file")"
    sh "$tools_dir/HardwareSimulator.sh" "$test_file"
  done
}

run_tests "$hardware_dir"

# Run a chip in its own directory. Parts not copied there use the
# simulator's built-in chips, which keeps the large RAM tests fast.
run_chip_test() {
  local chapter=$1 fixture_dir=$2 name=$3
  shift 3
  local dir="$work_dir/$name"
  mkdir -p "$dir"
  local hdl
  for hdl in "$@"; do
    cp "$repo_root/$chapter/$hdl.hdl" "$dir/"
  done
  cp "$fixture_dir/$name.tst" "$fixture_dir/$name.cmp" "$dir/"
  find "$fixture_dir" -maxdepth 1 -name '*.hack' -exec cp {} "$dir/" \;
  run_tests "$dir"
}

project3_dir=$(resolve_project_dir "$projects_dir" 3)
project5_dir=$(resolve_project_dir "$projects_dir" 5)

for chip in Bit Register PC; do
  run_chip_test 03 "$project3_dir/a" "$chip" "$chip"
done
run_chip_test 03 "$project3_dir/a" RAM8 RAM8
run_chip_test 03 "$project3_dir/a" RAM64 RAM64 RAM8
for chip in RAM512 RAM4K RAM16K; do
  run_chip_test 03 "$project3_dir/b" "$chip" "$chip"
done

# Memory.tst is left out: it waits for someone to press keys.
run_chip_test 05 "$project5_dir" CPU CPU
for name in ComputerAdd ComputerMax ComputerRect; do
  run_chip_test 05 "$project5_dir" "$name" Computer CPU Memory
done
