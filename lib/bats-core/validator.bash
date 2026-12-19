#!/usr/bin/env bash

bats_test_count_validator() {
  trap '' INT # continue forwarding
  # Forward the stream immediately and wait for both processes. Append
  # the warning after EOF, even when reopening FD 3 gives a new offset.
  {
    tee -a /dev/fd/3 | bats_test_count_warning >>/dev/fd/3
  } 3>&1
}

bats_test_count_warning() {
  local header line separator='' header_pattern='[0-9]+\.\.[0-9]+'
  if ! IFS= read -r header; then
    # A suite that fails during collection may only write to stderr.
    [[ -n "$header" ]] || return 1
    separator=$'\n'
  fi
  if [[ ! "$header" =~ $header_pattern ]]; then
    cat >/dev/null # keep draining tee when there is no plan to check
    return
  fi

  local expected_number_of_tests="${header:3}" actual_number_of_tests=0
  while IFS= read -r line; do
    case "$line" in
    'ok '* | 'not ok'*)
      ((++actual_number_of_tests))
      ;;
    esac
  done
  if [[ -n "$line" ]]; then
    separator=$'\n'
  fi
  if [[ "$actual_number_of_tests" != "$expected_number_of_tests" ]]; then
    printf '%s# bats warning: Executed %s instead of expected %s tests\n' "$separator" "$actual_number_of_tests" "$expected_number_of_tests"
    return 1
  fi
}
