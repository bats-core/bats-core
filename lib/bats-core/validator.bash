#!/usr/bin/env bash

bats_test_count_validator() {
  trap '' INT # continue forwarding
  local warning status=0
  # Give the formatter the original stream while the substitution collects
  # the warning after the checker reaches EOF.
  {
    # The checker inherits the command substitution's stdout.
    # shellcheck disable=SC2327,SC2328
    warning=$(tee >(bats_test_count_warning) >&3) || status=$?
  } 3>&1

  if [[ -n "$warning" ]]; then
    printf '%s\n' "$warning"
    return 1
  fi
  return "$status"
}

bats_test_count_warning() {
  local header line separator='' header_pattern='[0-9]+\.\.[0-9]+'
  if ! IFS= read -r header; then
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
  fi
}
