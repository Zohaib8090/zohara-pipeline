#!/usr/bin/env bash
# Approve a new date: writes the approval list and signs it with your minisign key.
#
#   tools/approve.sh 2026/09/27              # move users to this Arch snapshot day
#   tools/approve.sh 2026/09/27 mesa,foo     # ...and hold these packages
#
# There are two lists, and this script picks the right one:
#   manifest.json     read by every Zohara Settings. Only for days that still have Plasma's X11 session (kwin-x11), and only
#                     while manifest-v2.json does not exist.
#   manifest-v2.json  read only by Settings that warns about, and blocks on, Plasma (X11). Every day without kwin-x11 goes
#                     here, so older Settings stays on its old day until it has updated itself. Once this file exists, all
#                     later days go here. Publish the new Settings to every channel BEFORE the first one.
#
# The private key stays on your machine (default ~/.minisign/zohara.key).
# After it finishes, review the diff, then commit and push.
set -euo pipefail

date_arg="${1:?usage: approve.sh YYYY/MM/DD [held,packages]}"
held="${2:-}"
key="${ZOHARA_MINISIGN_KEY:-$HOME/.minisign/zohara.key}"
# Every Settings build reports 0.1.0, so a higher requirement would stop all of them, including their own updates.
min_version=0.1.0
here="$(cd "$(dirname "$0")/.." && pwd)"

[[ "$date_arg" =~ ^[0-9]{4}/[0-9]{2}/[0-9]{2}$ ]] || { echo "Date must look like 2026/09/27" >&2; exit 1; }
[ -f "$key" ] || { echo "No signing key at $key (see README: minisign -G)" >&2; exit 1; }
command -v minisign >/dev/null || { echo "minisign is not installed" >&2; exit 1; }
command -v jq >/dev/null || { echo "jq is not installed" >&2; exit 1; }
command -v bsdtar >/dev/null || { echo "bsdtar is not installed" >&2; exit 1; }

# The archive must actually have that day, or every user's update would fail. Its package list also says which list to use.
url="https://archive.archlinux.org/repos/${date_arg}/extra/os/x86_64/extra.db"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
curl --fail --silent --show-error --location --retry 3 --max-time 300 -o "$tmp/extra.db" "$url" \
  || { echo "Could not read the Arch Linux Archive snapshot for $date_arg ($url)" >&2; exit 1; }
bsdtar -tf "$tmp/extra.db" > "$tmp/names"
# a sanity check, so a broken download is never read as "no kwin-x11"
grep -q '^plasma-workspace-' "$tmp/names" || { echo "The package list for $date_arg looks incomplete" >&2; exit 1; }

name=manifest.json
if [ -f "$here/manifest-v2.json" ] || ! grep -Eq '^kwin-x11-[0-9]' "$tmp/names"; then name=manifest-v2.json; fi

# Never go backwards in either list: clients refuse it, so signing it would only strand users.
for existing in manifest.json manifest-v2.json; do
  [ -f "$here/$existing" ] || continue
  current="$(jq -r .approved_date "$here/$existing")"
  if [[ "$date_arg" < "$current" ]]; then
    echo "$date_arg is older than $current in $existing" >&2
    exit 1
  fi
done

jq -n --arg d "$date_arg" --arg h "$held" --arg v "$min_version" \
  '{approved_date: $d, held_packages: ($h | split(",") | map(select(. != ""))), min_updater_version: $v}' \
  > "$here/$name"

minisign -S -s "$key" -m "$here/$name" -x "$here/$name.minisig" -t "approved $date_arg"
if [ "$name" = manifest-v2.json ]; then
  echo "This day goes into manifest-v2.json: older Zohara Settings stays on $(jq -r .approved_date "$here/manifest.json") until it has updated itself."
  echo "Check that the new Settings is published in every channel before you push."
fi
echo "Signed. Now: git add $name $name.minisig && git commit && git push"
