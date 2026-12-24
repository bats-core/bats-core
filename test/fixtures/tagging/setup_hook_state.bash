setup_suite() {
  local lowercase=a uppercase=Z
  case "$TAG_FILTER_HOOK_STATE" in
  locale) export LC_ALL=en_US.UTF-8 ;;
  nocasematch) shopt -s nocasematch ;;
  compat40) shopt -s compat40 ;;
  esac

  if bats_tags_allowed "$TAG_FILTER_QUERY"; then
    printf 'allowed\n'
  else
    printf 'rejected\n'
  fi >"$TAG_FILTER_LOG"

  case "$TAG_FILTER_HOOK_STATE" in
  locale) [[ $LC_ALL == en_US.UTF-8 && $lowercase < $uppercase ]] ;;
  nocasematch) shopt -q nocasematch ;;
  compat40) shopt -q compat40 ;;
  esac
}
