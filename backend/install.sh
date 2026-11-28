#!/usr/bin/env bash
# Copy the %nichess desk into a mounted desk on a ship.
#
# Usage: ./install.sh <pier> [glob-ship]
#
# <pier> is the ship's directory, e.g. ../mycomet. The %nichess desk must be
# mounted there first (|new-desk %nichess and |mount %nichess in the dojo).
# After copying, run |commit %nichess in the dojo, and |install our %nichess
# the first time.
#
# The guest page of link games is built from ../frontend into desk/web first,
# so the frontend's dependencies must be installed (npm install there).
#
# The docket file names the ship that distributes the frontend glob. Pass
# [glob-ship] (e.g. ~zod, or "our" for the ship in <pier>) to replace it, for
# example when testing on a development ship that will serve the glob itself.

set -euo pipefail

if [ $# -lt 1 ]; then
  sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'
  exit 1
fi

pier="$1"
glob_ship="${2:-}"
here="$(cd "$(dirname "$0")" && pwd)"
target="$pier/nichess"

if [ ! -d "$target" ]; then
  echo "error: $target doesn't exist, mount the desk first with |mount %nichess" >&2
  exit 1
fi

# The agent serves this page itself, see frontend/vite.play.config.mjs
(cd "$here/../frontend" && npm run --silent build:play)

# The docket file is handled separately below
rsync -a --delete --exclude desk.docket-0 "$here/desk/" "$target/"

docket="$(mktemp)"
trap 'rm -f "$docket"' EXIT
cp "$here/desk/desk.docket-0" "$docket"
if [ -n "$glob_ship" ]; then
  if [ "$glob_ship" = "our" ]; then
    # The pier directory is named after the ship for planets and fake ships,
    # but not for comets, so ask the running ship instead.
    port="$(awk '/public/ {print $1}' "$pier/.http.ports")"
    glob_ship="$(curl -sf "http://localhost:$port/~/host")"
  fi
  if ! [[ "$glob_ship" =~ ^~[a-z-]+$ ]]; then
    echo "error: not a ship name: $glob_ship" >&2
    exit 1
  fi
  sed -i "s/glob-ames+\[~[a-z-]* /glob-ames+[$glob_ship /" "$docket"
fi
# The mounted desk is what |commit puts in the ship, including the docket
# file's glob hash. frontend/scripts/upload-glob.sh writes the hash of the
# uploaded glob there, keep it while the glob comes from the same ship.
uploaded="$(grep -o 'glob-ames+\[~[a-z-]* 0v[0-9a-v.]*\]' "$target/desk.docket-0" 2>/dev/null || true)"
wanted="$(grep -o 'glob-ames+\[~[a-z-]* ' "$docket" || true)"
if [ -n "$uploaded" ] && [ -n "$wanted" ] && [[ "$uploaded" == "$wanted"* ]]; then
  sed -i "s/glob-ames+\[~[a-z-]* 0v[0-9a-v.]*\]/$uploaded/" "$docket"
fi
cp "$docket" "$target/desk.docket-0"

echo "Copied to $target. Now run |commit %nichess in the dojo."
