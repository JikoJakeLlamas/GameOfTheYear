#!/bin/bash
# Runs one of these scripts in Blender without its window: tools/blender/run.sh atlas.py [arguments]
# The Store version of Blender starts through a launcher that neither waits nor prints, so both happen here.
cd "$(dirname "$0")" || exit 1
here="$(pwd -W 2>/dev/null || pwd)"
script="$1"; shift
log="$(mktemp)"; log="$(cygpath -m "$log" 2>/dev/null || echo "$log")"
"${BLENDER:-blender-launcher.exe}" --background --factory-startup --python "$here/start.py" -- "$log" "$here/$script" "$@" >/dev/null 2>&1
for i in $(seq 1 "${LIMIT:-300}"); do
  grep -q '^FINISHED' "$log" && break
  [ "$i" = 25 ] && [ ! -s "$log" ] && { echo "Blender did not start"; break; }
  sleep 1
done
cat "$log"; grep -q '^FINISHED ok' "$log"
