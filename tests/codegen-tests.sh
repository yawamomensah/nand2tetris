#!/usr/bin/env bash
# Behaviour tests for the Jack compiler's code generation (10/).
set -euo pipefail

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tools_dir=${N2T_TOOLS_DIR:-}
projects_dir=${N2T_PROJECTS_DIR:-}
cases_dir="$repo_root/tests/codegen"

if [[ ! -f "$tools_dir/JackCompiler.sh" || ! -f "$tools_dir/VMEmulator.sh" ]]; then
  printf 'Set N2T_TOOLS_DIR to the native nand2tetris tools directory.\n' >&2
  exit 2
fi
if [[ ! -d "$projects_dir/11" ]]; then
  printf 'Set N2T_PROJECTS_DIR to the official projects checkout.\n' >&2
  exit 2
fi

# No dots in this path: the supplied tools can cut a file name at the first one.
work_dir=$(mktemp -d "${TMPDIR:-/tmp}/n2t-XXXXXX")
trap 'rm -rf "$work_dir"' EXIT

cc -std=gnu11 -Wall -Werror -Wextra -pedantic "$repo_root"/10/*.c -o "$work_dir/jack-compiler"

# build <program> <yours|reference> <dir>
build() {
  mkdir -p "$3"
  cp "$projects_dir/11/$1"/*.jack "$3/"
  if [[ $2 == yours ]]; then
    "$work_dir/jack-compiler" "$3"
  else
    sh "$tools_dir/JackCompiler.sh" "$3"
  fi
  cp "$tools_dir"/OS/*.vm "$3/"
}

# emit_outputs <first address> <last address>: print those RAM words.
# The emulator limits how long one output list can be, so use groups of 16.
emit_outputs() {
  local first=$1 last=$2 address i
  for ((address = first; address <= last; address += 16)); do
    printf 'output-list'
    for ((i = address; i < address + 16 && i <= last; i++)); do
      printf ' RAM[%d]%%D1.6.1' "$i"
    done
    printf ';\noutput;\n'
  done
}

# run_script <dir>: run <dir>/test.tst, leaving <dir>/test.out
run_script() {
  sh "$tools_dir/VMEmulator.sh" "$1/test.tst"
  [[ -s "$1/test.out" ]] || { printf 'No output from the VM Emulator.\n' >&2; exit 1; }
}

# 1. ConvertToBin: expected values come from the program's specification.
printf 'Codegen test: ConvertToBin\n'
dir="$work_dir/ConvertToBin"
build ConvertToBin yours "$dir"
while read -r input bits; do
  [[ -z $input || $input == \#* ]] && continue
  rm -f "$dir/test.out"
  {
    printf 'load,\noutput-file test.out;\nset RAM[8000] %s,\n' "$input"
    # Fill the outputs with a marker, so a program that never ran cannot pass.
    for ((address = 8001; address <= 8016; address++)); do
      printf 'set RAM[%d] 7,\n' "$address"
    done
    printf 'repeat 10000000 { vmstep; }\n'
    emit_outputs 8001 8016
  } > "$dir/test.tst"
  run_script "$dir"
  actual=$(tail -n 1 "$dir/test.out" | tr -d ' |\r')
  if [[ $actual != "$bits" ]]; then
    printf 'FAIL input %s: expected %s, got %s\n' "$input" "$bits" "$actual" >&2
    exit 1
  fi
done < <(tr -d '\r' < "$cases_dir/ConvertToBin.expected")

# 2. The rest: run the same inputs on your build and on the course compiler's
# build, then compare the whole screen (RAM 16384 to 24575).
screen_script() {
  local word a
  printf 'load,\noutput-file test.out;\n'
  while read -r word a; do
    case $word in
      run) printf 'repeat %s { vmstep; }\n' "$a" ;;
      key)
        printf 'set RAM[24576] %s,\nrepeat 1000000 { vmstep; }\n' "$a"
        printf 'set RAM[24576] 0,\nrepeat 1000000 { vmstep; }\n'
        ;;
    esac
  done < <(tr -d '\r' < "$1")
  emit_outputs 16384 24575
}

for program in ComplexArrays Average Pong Square; do
  printf 'Codegen test: %s\n' "$program"
  for who in yours reference; do
    dir="$work_dir/$program/$who"
    build "$program" "$who" "$dir"
    screen_script "$cases_dir/$program.steps" > "$dir/test.tst"
    run_script "$dir"
  done
  # A blank reference screen would mean the test is checking nothing.
  if ! grep -v 'RAM' "$work_dir/$program/reference/test.out" | grep '[1-9]' >/dev/null; then
    printf 'FAIL %s: the reference screen is blank\n' "$program" >&2
    exit 1
  fi
  if ! diff -q "$work_dir/$program/reference/test.out" "$work_dir/$program/yours/test.out"; then
    printf 'FAIL %s: your screen differs from the reference\n' "$program" >&2
    exit 1
  fi
done

printf 'All codegen tests passed.\n'
