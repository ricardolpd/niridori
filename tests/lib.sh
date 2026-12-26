# Shared by the tests: check "what it proves" command...
fails=0
check() {
  local what=$1 out; shift
  if out=$("$@" 2>&1); then echo "  ok    $what"
  else echo "  FAIL  $what"; if [[ -n "$out" ]]; then tail -n 15 <<< "$out" | sed 's/^/        /'; fi; fails=$((fails + 1)); fi
}
skip() { echo "  skip  $1"; }
has() { command -v "$1" >/dev/null; }
not() { ! "$@"; }
finish() { (( fails == 0 )); exit; }
