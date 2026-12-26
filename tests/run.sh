#!/usr/bin/env bash
# tests/run.sh          quick tests, no changes to your real setup
# tests/run.sh ubuntu   full ./install.sh in a clean Ubuntu container (slow, downloads a lot)
# tests/run.sh arch     the same on Arch
# tests/run.sh all      everything
# Containers use docker, or podman if there is no docker. Force one with OL_CONTAINER=podman
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
repo=$(dirname "$here")
failed=()

quick() {
  for t in checks.sh config.sh; do bash "$here/$t" || failed+=("$t"); done
  python3 "$here/zen.py" || failed+=(zen.py)
}
container() {
  local engine=${OL_CONTAINER:-}
  if [[ -z "$engine" ]]; then engine=$(command -v docker || command -v podman) || { echo "Install docker or podman first" >&2; failed+=("$1"); return; }; fi
  echo; echo "== Full install on $1 ($2)"
  # The repo is read-only in there; the test works on a copy
  "$engine" run --rm -v "$repo:/repo:ro" "$2" bash /repo/tests/container/setup.sh || failed+=("$1")
}

case "${1:-quick}" in
  quick) quick ;;
  ubuntu) container ubuntu docker.io/library/ubuntu:26.04 ;;
  arch) container arch docker.io/library/archlinux:latest ;;
  all) quick; container ubuntu docker.io/library/ubuntu:26.04; container arch docker.io/library/archlinux:latest ;;
  *) sed -n '2,6s/^# //p' "$0"; exit 1 ;;
esac
echo
if (( ${#failed[@]} )); then echo "FAILED: ${failed[*]}"; exit 1; fi
echo "All passed"
