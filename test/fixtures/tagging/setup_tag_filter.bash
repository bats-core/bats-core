setup_suite() {
  type bats_tags_allowed >/dev/null
  record_allowed_tags setup
}

teardown_suite() {
  record_allowed_tags teardown
}

record_allowed_tags() {
  local allowed=("$1")
  bats_tags_allowed && allowed+=(no-alternatives)
  bats_tags_allowed '' && allowed+=(untagged)
  bats_tags_allowed 'file:tag:1' && allowed+=(file)
  bats_tags_allowed ' test:tag:1 , file:tag:1 ' && allowed+=(file-and-test)
  bats_tags_allowed 'file:tag:1,test:tag:2' && allowed+=(file-and-other)
  bats_tags_allowed 'test:tag:3' && allowed+=(test-only)
  if bats_tags_allowed 'test:tag:1' 'test:tag:3' && bats_tags_allowed 'test:tag:3' 'test:tag:1'; then
    allowed+=(alternatives)
  fi
  printf '%s\n' "${allowed[*]}" >>"$TAG_FILTER_LOG"
}
