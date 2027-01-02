BATS_TEST_RETRIES=1

@test "retry after the output directory became unwritable" {
  if ((BATS_TEST_TRY_NUMBER == 1)); then
    rmdir "$GATHER_DIR"
    touch "$GATHER_DIR"
    false
  fi
}
