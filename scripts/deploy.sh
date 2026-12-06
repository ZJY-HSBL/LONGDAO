#!/usr/bin/env bash
# Run on the server as the dedicated deployment account; no sudo required.
set -Eeuo pipefail
tag="${1:?tag required}"
commit="${2:?commit required}"
archive="${3:?archive required}"
url="${4:?public HTTPS URL required}"
[[ "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ && "$commit" =~ ^[a-f0-9]{40}$ ]]
[[ "$archive" =~ ^longdao-[0-9]+-[0-9]+\.tar\.gz$ ]]
[[ "$url" =~ ^https://[a-zA-Z0-9.-]+/$ ]]
root=/var/www/longdao
archive="$HOME/$archive"
release="$root/releases/$tag"
stage=""
link="$root/.next-$$"
previous=""
switched=0
cleanup() {
  local code=$?
  trap - EXIT
  if ((code!=0 && switched==1)); then
    if [[ -n "$previous" ]]; then
      rm -f -- "$link"
      ln -s -- "$previous" "$link"
      mv -Tf -- "$link" "$root/current"
      echo "Rolled back to $previous" >&2
    else
      rm -f -- "$root/current"
      echo "First deployment failed; removed current link" >&2
    fi
  fi
  [[ -z "$stage" ]] || rm -rf -- "$stage"
  rm -f -- "$link" "$archive"
  exit "$code"
}
trap cleanup EXIT
trap 'exit 130' INT TERM
umask 022
mkdir -p "$root/releases"
exec 9>"$root/.deploy.lock"
flock -w 60 9
if [[ -e "$root/current" || -L "$root/current" ]]; then
  [[ -L "$root/current" ]] || { echo 'current must be a symlink' >&2; exit 1; }
  previous="$(readlink "$root/current")"
  [[ "$previous" =~ ^releases/v[0-9]+\.[0-9]+\.[0-9]+$ && -d "$root/$previous" ]] || { echo 'Invalid current symlink' >&2; exit 1; }
fi
stage="$(mktemp -d "$root/releases/.stage-XXXXXX")"
chmod 755 "$stage"
tar -xzf "$archive" -C "$stage" --no-same-owner --no-same-permissions
for f in index.html legacy.html campaign.html version.json src/explore/main.js vendor/three.module.js downloads/longdao-windows-x86_64.zip downloads/longdao-linux-x86_64.tar.gz downloads/SHA256SUMS.txt screenshots/battle.png screenshots/campaign_return.png; do [[ -s "$stage/$f" ]]; done
python3 - "$stage/version.json" "${tag#v}" "$commit" <<'PY'
import json,sys
with open(sys.argv[1],encoding='utf-8') as f: data=json.load(f)
if data != {"version":sys.argv[2],"commit":sys.argv[3]}: raise SystemExit("Artifact version/commit mismatch")
PY
if [[ -e "$release" ]]; then
  [[ -d "$release" && ! -L "$release" ]]
  diff -qr "$stage" "$release"
else
  mv -T "$stage" "$release"
  stage=""
fi
ln -s "releases/$tag" "$link"
mv -Tf "$link" "$root/current"
switched=1
# Validate the public endpoint, exact version bytes and real static assets.
probe="$(mktemp "$root/.probe-XXXXXX")"
# Reuse the stage variable for temporary probes only if no staging directory remains.
if [[ -n "$stage" ]]; then rm -rf -- "$stage"; fi
stage="$probe"
curl --fail --silent --show-error --retry 2 --max-time 15 -H 'Cache-Control: no-cache' "${url}version.json?commit=$commit" -o "$probe"
cmp -s "$release/version.json" "$probe"
for f in index.html legacy.html assets/logo.svg src/explore/main.js vendor/three.module.js downloads/SHA256SUMS.txt screenshots/battle.png screenshots/campaign_return.png; do
  curl --fail --silent --show-error --retry 2 --max-time 20 -H 'Cache-Control: no-cache' "${url}$f?commit=$commit" -o "$probe"
  cmp -s "$release/$f" "$probe"
done
for f in downloads/longdao-windows-x86_64.zip downloads/longdao-linux-x86_64.tar.gz; do
  curl --fail --silent --show-error --retry 2 --max-time 180 -H 'Cache-Control: no-cache' "${url}$f?commit=$commit" -o "$probe"
  cmp -s "$release/$f" "$probe"
done
echo "Deployed $tag ($commit) to $url"
