@test "failing test that prints a byte that is not valid UTF-8" {
  printf 'before \377 after\n'
  false
}

@test "passing test after it" {
  true
}
