#!/bin/bash
# Writes what the game's own decorations, furniture and vehicles are made of to build/icon_shapes.json.
# icons.py makes them again from that, round and smooth. Run it when one of those models has changed.
cd "$(dirname "$0")/../.." || exit 1
root="$(pwd -W 2>/dev/null || pwd)"
work="$(mktemp -d)"; work="$(cygpath -m "$work" 2>/dev/null || echo "$work")"
mkdir -p build
printf 'config_version=5\n[application]\nconfig/name="shapes"\n' > "$work/project.godot"
for file in decor festival furniture stair trophy vehicle wall; do cp "client/scripts/${file}_models.gd" "$work/"; done
cp tools/art/recorder/*.gd "$work/"
{ echo "class_name Landscape"; grep -E "^const (TRIM|PETALS|IRON|WOOD|DARK_WOOD|STONE)\b" client/scripts/landscape.gd
  for part in blossom lamp_post; do sed -n "/^static func $part(/,/^\$/p" client/scripts/landscape.gd; done; } > "$work/landscape.gd"
{ echo "class_name HouseRoom"; grep -E "^const (DOOR|THICK)\b" client/scripts/house_room.gd; } > "$work/house_room.gd"
printf "class_name BarangayScenery\nstatic func vegetables(_a = 0, _b = 0, _c = 0, _d = 0, _e = 0, _f = 0, _g = 0) -> void:\n\tpass\n" > "$work/barangay_scenery.gd"  # icon_things.py fills the cart itself
godot="$root/tools/godot/Godot_v4.8-stable_win64_console.exe"
timeout 90 "$godot" --headless --path "$work" --import >/dev/null 2>&1
timeout 90 "$godot" --headless --path "$work" -s note_shapes.gd -- "$root/server/src/catalog.json" "$root/build/icon_shapes.json" 2>&1 | grep -vE "^Godot|^$"
rm -rf "$work"
