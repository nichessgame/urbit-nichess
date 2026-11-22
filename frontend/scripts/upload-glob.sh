#!/usr/bin/env bash
# Build the frontend and upload it as the glob of the %nichess desk.
#
# Usage: scripts/upload-glob.sh <ship-url> <code> [pier]
#
# <ship-url> is where the ship serves its web interface, e.g.
# http://localhost:8080, and <code> is its +code. The ship must have the
# %nichess desk installed with a glob-ames docket entry naming the ship
# itself (backend/install.sh <pier> our does that). This does the same as
# selecting the dist directory on the ship's /docket/upload page.
#
# The ship records the new glob's hash in the desk's docket file. If the
# desk is mounted, pass the ship's [pier] directory so the hash is written
# to the mounted docket file too, or the next |commit resets the glob.

set -euo pipefail

if [ $# -lt 2 ]; then
  sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'
  exit 1
fi

url="${1%/}"
code="$2"
pier="${3:+$(cd "$3" && pwd)}"
cd "$(dirname "$0")/.."

npm run build

# Docket's upload drops zero bytes from the end of every file, which corrupts
# them (fonts are inlined in vite.config.mjs for this reason)
broken=0
while IFS= read -r file; do
  if [ "$(tail -c 1 "$file" | od -An -tx1 | tr -d ' ')" = "00" ]; then
    echo "error: $file ends in a zero byte, docket would truncate it" >&2
    broken=1
  fi
done < <(find dist -type f)
[ "$broken" = 0 ] || exit 1

cookies="$(mktemp)"
trap 'rm -f "$cookies"' EXIT
curl -sf -c "$cookies" -o /dev/null --data-urlencode "password=$code" "$url/~/login"

content_type() {
  case "$1" in
    *.html) echo 'text/html' ;;
    *.js) echo 'application/javascript' ;;
    *.css) echo 'text/css' ;;
    *.svg) echo 'image/svg+xml' ;;
    *.png) echo 'image/png' ;;
    *.ico) echo 'image/x-icon' ;;
    *.woff2) echo 'font/woff2' ;;
    *.woff) echo 'font/woff' ;;
    *.ogg) echo 'audio/ogg' ;;
    *.json) echo 'application/json' ;;
    *) echo 'application/octet-stream' ;;
  esac
}

# Docket drops the first path segment, here "dist/"
args=(-F 'desk=nichess')
while IFS= read -r file; do
  args+=(-F "glob=@$file;filename=$file;type=$(content_type "$file")")
done < <(find dist -type f | sort)

response="$(curl -sf -b "$cookies" "${args[@]}" "$url/docket/upload")"
if grep -q 'successfully globbed' <<< "$response"; then
  hash="$(curl -sf -b "$cookies" "$url/~/scry/docket/charges.json" |
    node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{
      const c=JSON.parse(s); console.log((c.initial??c).nichess.href.glob["glob-reference"].hash)})')"
  echo "Uploaded glob $hash. Open $url/apps/nichess/"
  if [ -n "$pier" ] && [ -f "$pier/nichess/desk.docket-0" ]; then
    sed -i "s/\(glob-ames+\[~[a-z-]*\) 0v[0-9a-v.]*\]/\1 $hash]/" "$pier/nichess/desk.docket-0"
    echo "Wrote the glob hash to $pier/nichess/desk.docket-0"
  fi
else
  echo "Upload failed:" >&2
  sed -e 's/<[^>]*>/ /g' <<< "$response" >&2
  exit 1
fi
