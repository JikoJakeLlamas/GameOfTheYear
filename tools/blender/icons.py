"""Makes the icons of the game in client/art, all in one style.
  tools/blender/run.sh icons.py                    every icon
  tools/blender/run.sh icons.py coin,tomato        only these
  tools/blender/run.sh icons.py --part=2/6         one sixth of them, so that no run takes long
  --to=<folder>   puts them somewhere else;  --sheet=<file.png>  only lays finished ones out on white and dark
Models by hand: icon_first.py, icon_food.py, icon_things.py. Those that the game itself has come through icon_shapes.sh."""
import importlib, os, sys, tempfile, time, traceback
import icon_kit as kit
from icon_kit import ART

MODELS = {}  # name -> (function, how to turn it)


def collect():
    for file in ("icon_first", "icon_ui", "icon_nav", "icon_food", "icon_dishes", "icon_things", "icon_game", "icon_animals"):
        if os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)), file + ".py")):
            MODELS.update(importlib.import_module(file).ICONS)


def main():
    options = dict(a[2:].split("=", 1) for a in sys.argv[1:] if a.startswith("--") and "=" in a)
    names = [n for a in sys.argv[1:] if not a.startswith("--") for n in a.split(",")]
    kit.quiet()
    to = options.get("to", ART)
    if "sheet" in options:
        if not names:
            collect()
            names = list(MODELS)
        files = [os.path.join(to, n + ".png") for n in names]
        columns = int(options.get("columns", 8))
        for ground, color in (("light", "#f6e6c4"), ("dark", "#2a1d14")):
            if ground in options.get("grounds", "light,dark"):
                for size in options.get("sizes", "256,48").split(","):
                    kit.sheet(files, options["sheet"].replace(".png", f"_{ground}_{size}.png"), columns if size == "256" else 20, int(size), color)
        return
    collect()
    names = names or sorted(MODELS)
    if "part" in options:
        i, n = map(int, options["part"].split("/"))
        names = names[i - 1::n]
    kit.studio(int(options.get("samples", 20)))
    with tempfile.TemporaryDirectory() as scratch:
        for name in names:
            try:
                began = time.time()
                make, how = MODELS[name]
                toy = kit.Toy()
                how = {**how, **(make(toy) or {})}
                built = time.time()
                kit.shoot(toy, os.path.join(to, name + ".png"), scratch=scratch, **how)
                print(f"{name} {built - began:.1f} + {time.time() - built:.1f} s")
            except Exception:
                traceback.print_exc(limit=-3, file=sys.stdout)
                print(f"FAILED {name}")


if __name__ == "__main__":
    main()
