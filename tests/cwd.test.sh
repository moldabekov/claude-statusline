#!/bin/bash
# Tests for how statusline.sh handles the current directory: $HOME contracted to ~ on line 1,
# and the real path used to find .python-version (line 3).
# Usage: bash tests/cwd.test.sh
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
YELLOW=$'\033[33m' RESET=$'\033[0m'
FAILED=0

T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
mkdir -p "$T/home/Work/project" "$T/other"

# <current_dir> <expected dir text> <name>
check() {
  local line1 expected
  line1=$(printf '{"model":{"display_name":"M"},"workspace":{"current_dir":"%s"}}' "$1" \
    | HOME="$T/home" STATUSLINE_UPDATE_CHECK=0 bash "$ROOT/statusline.sh" 2>/dev/null | sed -n 1p)
  expected=" ${YELLOW}${2}${RESET}"
  if [[ "$line1" == *"$expected"* ]]; then
    echo "PASS $3"
  else
    echo "FAIL $3"
    echo "    expected [$(printf '%s' "$expected" | cat -v)] in line 1"
    echo "    got [$(printf '%s' "$line1" | cat -v)]"
    FAILED=$((FAILED + 1))
  fi
}

# bash 3.2 (macOS) keeps the backslash of a quoted \~ replacement, so it showed \~/...
check "$T/home/Work/project" "~/Work/project" "directory under HOME starts with a plain ~"
check "$T/home"              "~"              "HOME itself shows as ~"
check "$T/other"             "$T/other"       "directory outside HOME stays absolute"

# <project dir> <name>
check_python() {
  local line3
  echo 3.12.4 > "$1/.python-version"
  line3=$(printf '{"model":{"display_name":"M"},"workspace":{"current_dir":"%s"}}' "$1" \
    | env -u VIRTUAL_ENV HOME="$T/home" STATUSLINE_UPDATE_CHECK=0 bash "$ROOT/statusline.sh" 2>/dev/null | sed -n 3p)
  if [[ "$line3" == *" 3.12.4"* ]]; then
    echo "PASS $2"
  else
    echo "FAIL $2"
    echo "    expected [ 3.12.4] in line 3"
    echo "    got [$(printf '%s' "$line3" | cat -v)]"
    FAILED=$((FAILED + 1))
  fi
}

check_python "$T/home/Work/project" ".python-version is found under HOME"
check_python "$T/other"             ".python-version is found outside HOME"

if [ "$FAILED" -gt 0 ]; then
  echo "$FAILED test(s) failed"
  exit 1
fi
echo "all tests passed"
