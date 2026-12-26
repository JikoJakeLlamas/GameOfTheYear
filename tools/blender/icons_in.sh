#!/bin/bash
# Lets the game take in the icons: small in the download, and clear at every size.
#   tools/blender/icons_in.sh coin,tomato [folder]    with a folder: takes the pictures from there first, each in one step
#   a third word "later" leaves the import for another time
cd "$(dirname "$0")/../.." || exit 1
godot=tools/godot/Godot_v4.8-stable_win64_console.exe
names=${1//,/ }
if [ -n "$2" ]; then
  mkdir -p build/icons_new
  for name in $names; do
    cp "$2/$name.png" "build/icons_new/$name.png" && mv -f "build/icons_new/$name.png" "client/art/$name.png" || echo "missing: $name"
  done
fi
settle() {
  for name in $names; do
    [ -f "client/art/$name.png.import" ] && sed -i 's/^compress\/mode=.*/compress\/mode=1/; s/^compress\/lossy_quality=.*/compress\/lossy_quality=0.85/; s/^mipmaps\/generate=.*/mipmaps\/generate=true/; s/^detect_3d\/compress_to=.*/detect_3d\/compress_to=0/' "client/art/$name.png.import"
  done
}
settle
[ "$3" = later ] && { echo "pictures are in, import later"; exit; }
for name in $names; do [ -f "client/art/$name.png.import" ] || new=1; done
if [ -n "$new" ]; then
  timeout 280 "$godot" --headless --path client --import 2>&1 | grep -iE "error" | head
  settle
fi
timeout 280 "$godot" --headless --path client --import 2>&1 | grep -iE "error" | head
for name in $names; do
  ls client/.godot/imported/$name.png-*.ctex > /dev/null 2>&1 || echo "not taken in: $name"
done
echo "taken in"
