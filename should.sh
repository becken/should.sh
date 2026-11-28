#!/usr/bin/env bash
#
# Copyright 2026 Truls Becken
#
# Permission is hereby granted, free of charge, to any person obtaining a
# copy of this software and associated documentation files (the "Software"),
# to deal in the Software without restriction, including without limitation
# the rights to use, copy, modify, merge, publish, distribute, sublicense,
# and/or sell copies of the Software, and to permit persons to whom the
# Software is furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included
# in all copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL
# THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR
# OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE,
# ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR
# OTHER DEALINGS IN THE SOFTWARE.
#
set -eu

TESTS_TOTAL=0
TESTS_PASS=0
TESTS_FAIL=0

if [ -t 1 ]; then
  PLAIN='\e[0m'
  RED='\e[31m'
  GREEN='\e[32m'
  BLUE='\e[34m'
else
  PLAIN=
  RED=
  GREEN=
  BLUE=
fi

header() {
  printf "%80s\n" "" | tr ' ' -
  while [ $# -gt 0 ]; do
    echo "$1"; shift
    printf "%80s\n" "" | tr ' ' -
  done
}

should() {
  printf "${BLUE}Test:${PLAIN} Should %-61s" "$*"
  ((++TESTS_TOTAL))
}

assert() {
  local command=$1
  # Get expect args
  local expect_flags="-q"
  if [ "${2:-}" = "-r" ]; then
    expect_flags+=E; shift
  else
    expect_flags+=Fx
  fi
  if [ "${2:-}" = "-z" ]; then
    expect_flags+=z; shift
  fi
  local expect=${2:-}
  # Get pattern args
  local pattern_flags="-"
  if [ "${3:-}" = "-r" ]; then
    pattern_flags+=E; shift
  else
    pattern_flags+=F
  fi
  local pattern=${3:-}
  # Eval command
  local file output status error
  file=$(mktemp err_XXXXXX)
  output=$(eval "$command" 2>"$file") && status=0 || status=$?
  error=$(<"$file")
  rm "$file"
  # Assert status or fancy grep
  if { [ -n "$expect" ] && grep "$expect_flags" "$expect" <<< "$output"; } ||
     { [ -z "$expect" ] && [ "$status" -eq 0 ]; }; then
    echo -e "[${GREEN}PASS${PLAIN}]"
    ((++TESTS_PASS))
  else
    echo -e "[${RED}FAIL${PLAIN}]"
    ((++TESTS_FAIL))
    if [ -n "$expect" ]; then
      local found
      echo "Expect: $expect"
      if [ -n "$pattern" ] && found=$(grep "$pattern_flags" "$pattern" <<< "$output"); then
        echo "Found:  $found"
      elif [ -n "$output" ] && [ "$(wc -l <<< "$output")" -eq 1 ]; then
        echo "Output: $output"
      fi
    fi
    if [ -n "$error" ]; then echo -e "$RED$error$PLAIN"; fi
  fi
}

summary() {
  printf "%80s\n" "" | tr ' ' -
  if [ "$TESTS_FAIL" -eq 0 ] && [ "$TESTS_PASS" -eq "$TESTS_TOTAL" ]; then
    echo -e "${GREEN}All tests passed${PLAIN} ($TESTS_PASS)"
  else
    echo -e "${RED}TESTS FAILED${PLAIN} ($TESTS_FAIL/$TESTS_TOTAL failed)"
  fi
  printf "%80s\n" "" | tr ' ' -
}

declare CAPTURED_OUTPUT CAPTURED_ERROR CAPTURED_STATUS
capture() {
  local command=$1
  local file
  file=$(mktemp err_XXXXXX)
  CAPTURED_OUTPUT=$(eval "$command" 2>"$file") && CAPTURED_STATUS=0 || CAPTURED_STATUS=$?
  CAPTURED_ERROR=$(<"$file")
  rm "$file"
}

output() {
  echo "$CAPTURED_OUTPUT"
  echo "$CAPTURED_ERROR" >&2
  return 1
}

error() {
  echo "$CAPTURED_ERROR"
  echo "$CAPTURED_ERROR" >&2
  return 1
}

status() {
  echo "$CAPTURED_STATUS"
  echo "$CAPTURED_ERROR" >&2
  return 1
}
