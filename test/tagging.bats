#!/usr/bin/env bats

bats_require_minimum_version 1.5.0

setup() {
  load test_helper
  fixtures tagging
}

@test "No tag filter runs all tests" {
  run -0 bats "$FIXTURE_ROOT/tagged.bats"
  [ "${lines[0]}" == "1..5" ]
  [ "${lines[1]}" == "ok 1 No tags" ]
  [ "${lines[2]}" == "ok 2 Only file tags" ]
  [ "${lines[3]}" == "ok 3 File and test tags" ]
  [ "${lines[4]}" == "ok 4 File and other test tags" ]
  [ "${lines[5]}" == "ok 5 Only test tags" ]
  [ ${#lines[@]} -eq 6 ]
}

@test "Empty tag filter runs tests without tag" {
  run -0 bats --filter-tags '' "$FIXTURE_ROOT/tagged.bats"
  [ "${lines[0]}" == "1..1" ]
  [ "${lines[1]}" == "ok 1 No tags" ]
  [ ${#lines[@]} -eq 2 ]
}

@test "--filter-tags (also) selects tests that contain additional tags" {
  run -0 bats --filter-tags 'file:tag:1' "$FIXTURE_ROOT/tagged.bats"
  [ "${lines[0]}" == "1..3" ]
  [ "${lines[1]}" == "ok 1 Only file tags" ]
  [ "${lines[2]}" == "ok 2 File and test tags" ]
  [ "${lines[3]}" == "ok 3 File and other test tags" ]
  [ ${#lines[@]} -eq 4 ]
}

@test "--filter-tags only selects tests that match all tags (logic and)" {
  run -0 bats --filter-tags 'test:tag:1,file:tag:1' "$FIXTURE_ROOT/tagged.bats"
  [ "${lines[0]}" == "1..1" ]
  [ "${lines[1]}" == "ok 1 File and test tags" ]
  [ ${#lines[@]} -eq 2 ]
}

@test "multiple --filter-tags work as logical or" {
  run -0 bats --filter-tags 'test:tag:1,file:tag:1' --filter-tags 'test:tag:2,file:tag:1' "$FIXTURE_ROOT/tagged.bats"
  [ "${lines[0]}" == "1..2" ]
  [ "${lines[1]}" == "ok 1 File and test tags" ]
  [ "${lines[2]}" == "ok 2 File and other test tags" ]
  [ ${#lines[@]} -eq 3 ]
}

@test "--filter-tags order of tags does not matter" {
  # note the reversed order in comparison to test above
  run -0 bats --filter-tags 'file:tag:1,test:tag:1' "$FIXTURE_ROOT/tagged.bats"
  [ "${lines[0]}" == "1..1" ]
  [ "${lines[1]}" == "ok 1 File and test tags" ]
  [ ${#lines[@]} -eq 2 ]
}

@test "exit with error on invalid tags in .bats file" {
  run -1 bats "$FIXTURE_ROOT/invalid_tags.bats"
  [ "${lines[0]}" = "$FIXTURE_ROOT/invalid_tags.bats:1: Error: Invalid file_tags: ',bc'. Tags must not be empty. Please remove redundant commas!" ]
  [ "${lines[1]}" = "$FIXTURE_ROOT/invalid_tags.bats:2: Error: Invalid file_tags: 'a+b'. Valid tags must match [-_:[:alnum:]]+ and be separated with comma (and optional spaces)" ]
  [ "${lines[2]}" = "$FIXTURE_ROOT/invalid_tags.bats:4: Error: Invalid test_tags: ',bc'. Tags must not be empty. Please remove redundant commas!" ]
  [ "${lines[3]}" = "$FIXTURE_ROOT/invalid_tags.bats:5: Error: Invalid test_tags: 'a+b'. Valid tags must match [-_:[:alnum:]]+ and be separated with comma (and optional spaces)" ]
  [ "${lines[4]}" = "1..1" ]
  [ "${lines[5]}" = "not ok 1 bats-gather-tests" ]
  [ ${#lines[@]} -eq 6 ]
}

@test "--filter-tags allows for negation via !" {
  run -0 bats --filter-tags '!file:tag:1' "$FIXTURE_ROOT/tagged.bats"
  [ "${lines[0]}" = '1..2' ]
  [ "${lines[1]}" = 'ok 1 No tags' ]
  [ "${lines[2]}" = 'ok 2 Only test tags' ]
  [ "${#lines[@]}" -eq 3 ]
}

run_tagged_suite_with_hooks() {
  export TAG_FILTER_LOG="$BATS_TEST_TMPDIR/tag-filter-log"
  reentrant_run -0 bats --formatter tap --setup-suite-file "$FIXTURE_ROOT/setup_tag_filter.bash" \
    "$@" "$FIXTURE_ROOT/tagged.bats"
}

assert_suite_hook_matches() {
  local expected=$*
  [ "$(cat "$TAG_FILTER_LOG")" = "setup $expected"$'\n'"teardown $expected" ]
}

@test "bats_tags_allowed accepts each supplied tag set without a filter" {
  run_tagged_suite_with_hooks
  [ "$output" = $'1..5\nok 1 No tags\nok 2 Only file tags\nok 3 File and test tags\nok 4 File and other test tags\nok 5 Only test tags' ]
  assert_suite_hook_matches untagged file file-and-test file-and-other test-only alternatives
}

@test "bats_tags_allowed matches only untagged tests with an empty filter" {
  run_tagged_suite_with_hooks --filter-tags ''
  [ "$output" = $'1..1\nok 1 No tags' ]
  assert_suite_hook_matches untagged
}

@test "bats_tags_allowed shares the CLI tag filter semantics" {
  run_tagged_suite_with_hooks --filter-tags ' file:tag:1 , ! test:tag:2 ' --filter-tags 'test:tag:3,!file:tag:1'
  [ "$output" = $'1..3\nok 1 Only file tags\nok 2 File and test tags\nok 3 Only test tags' ]
  assert_suite_hook_matches file file-and-test test-only alternatives
}

@test "bats_tags_allowed checks complete tag sets independently of the name filter" {
  run_tagged_suite_with_hooks --filter-tags 'test:tag:1,file:tag:1' --filter-tags '' --filter '^No tags$'
  [ "$output" = $'1..1\nok 1 No tags' ]
  assert_suite_hook_matches untagged file-and-test
}

require_tag_collation_difference() {
  if ! locale -a 2>/dev/null | grep -qi '^en_US\.utf-\?8$'; then
    skip "en_US.UTF-8 locale is not available on this system"
  fi
  if ! LC_ALL=C bash -c '[[ Z < a ]]' || ! LC_ALL=en_US.UTF-8 bash -c '[[ a < Z ]]'; then
    skip "Bash does not collate Z and a differently in C and en_US.UTF-8"
  fi
}

run_tagged_suite_with_hook_state() {
  export TAG_FILTER_LOG="$BATS_TEST_TMPDIR/tag-filter-log"
  TAG_FILTER_HOOK_STATE="$1" TAG_FILTER_QUERY="$2" reentrant_run -0 bats --formatter tap \
    --setup-suite-file "$FIXTURE_ROOT/setup_hook_state.bash" --filter-tags "$3" "$FIXTURE_ROOT/hook_state.bats"
}

@test "bats_tags_allowed uses startup collation after a hook changes its locale" {
  require_tag_collation_difference
  LC_ALL=C run_tagged_suite_with_hook_state locale 'Z,a' 'Z,a'
  [ "$output" = $'1..1\nok 1 Mixed-case collation' ]
  run -0 cat "$TAG_FILTER_LOG"
  [ "$output" = 'allowed' ]
}

@test "bats_tags_allowed uses startup case matching after a hook enables nocasematch" {
  LC_ALL=C run_tagged_suite_with_hook_state nocasematch 'linux,APP' 'linux,!app'
  [ "$output" = $'1..1\nok 1 Case-sensitive negation' ]
  run -0 cat "$TAG_FILTER_LOG"
  [ "$output" = 'allowed' ]
}

@test "bats_tags_allowed uses startup collation after a hook enables compat40" {
  require_tag_collation_difference
  if ! LC_ALL=en_US.UTF-8 bash -c 'shopt -s compat40 && [[ Z < a ]]'; then
    skip "Bash does not change collation under compat40"
  fi
  LC_ALL=en_US.UTF-8 run_tagged_suite_with_hook_state compat40 'Z,a' 'Z,a'
  [ "$output" = $'1..1\nok 1 Mixed-case collation' ]
  run -0 cat "$TAG_FILTER_LOG"
  [ "$output" = 'allowed' ]
}

@test "BATS_TEST_TAGS are set correctly" {
  run -0 bats "$FIXTURE_ROOT/BATS_TEST_TAGS.bats"
}

@test "Print tags on error" {
  run -1 bats "$FIXTURE_ROOT/print_tags_on_error.bats"

  [ "${lines[2]}" = '# tags: file_tag test_tag' ]
}
