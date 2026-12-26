#!/usr/bin/env bash
# Runs as root in a clean container: makes a normal user, then hands over to install.sh next to this file
set -euo pipefail
[[ -e /run/.containerenv || -e /.dockerenv ]] || { echo "Only for containers. Use tests/run.sh" >&2; exit 1; }
if command -v apt-get >/dev/null; then
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq
  apt-get install -y -qq sudo python3 >/dev/null 2>&1
  printf '%s\n' 'APT::Get::Assume-Yes "true";' 'Dpkg::Options {"--force-confold";};' > /etc/apt/apt.conf.d/99test
else
  pacman -Syu --noconfirm --needed sudo python >/dev/null
fi
useradd -m -s /bin/bash tester
echo 'tester ALL=(ALL) NOPASSWD:SETENV: ALL' > /etc/sudoers.d/tester
mkdir -p /home/tester/.config/niri
echo 'binds {}' > /home/tester/.config/niri/config.kdl # so 'dms setup' isn't needed
cp -r /repo /home/tester/repo
chown -R tester: /home/tester
exec sudo -u tester -H env USER=tester DEBIAN_FRONTEND=noninteractive bash /home/tester/repo/tests/container/install.sh
