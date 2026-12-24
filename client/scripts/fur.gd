class_name Fur
## Gives farm animals coats of other colors. The colors of the model itself are replaced, so nothing gets slower to draw.

## What each kind is painted with: its coat, and its markings.
const PAINTED := {
	"cow": [Color("#f1e9dd"), Color("#37312f")], "goat": [Color("#f5ecdd"), Color("#c08a55")], "pig": [Color("#f3b4ab"), Color("#5a4038")],
	"sheep": [Color("#f8f0e0"), Color("#54423b")], "bunny": [Color("#efe8dd"), Color("#85786f")],
	"chicken": [Color("#f4ecdf"), Color("#f4ecdf")], "duck": [Color("#f7f1e6"), Color("#f7f1e6")],
}
const NOT_COLORED := ["chick", "duckling"]

static var colors: Array = []  # of the catalog
static var _made := {}


## mesh: the model called `called`. fur: the ids of the coat and the markings, such as "brown plain".
static func dyed(mesh: Mesh, called: String, fur: String) -> Mesh:
	var kind := "goat" if called == "kid_head" else called.get_slice("_", 0)
	if fur == "plain plain" or not PAINTED.has(kind) or called in NOT_COLORED:
		return mesh
	var key := called + " " + fur
	if not _made.has(key):
		_made[key] = _dye(mesh, called, kind, fur)
	return _made[key]


static func _dye(mesh: Mesh, called: String, kind: String, fur: String) -> Mesh:
	var was: Array = PAINTED[kind]
	var birds := kind in ["chicken", "duck"]
	var now := [_color(fur.get_slice(" ", 0), was[0]), _color(fur.get_slice(" ", 1), was[1])]
	var known := {}  # the same few hundred colors come back thousands of times
	var fresh := ArrayMesh.new()
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var spots: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var painted: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for i in painted.size():
			var color := painted[i]
			if absf(color.a - MeshKit.FUR) > 0.02:
				continue  # eyes, beaks and bells
			var shade := color.to_rgba32() & 0xfcfcfcff
			if not birds and known.has(shade):
				painted[i] = known[shade]
				continue
			var marking := 0.0
			if birds:
				# White all over, so the wings and the tail take the second color.
				marking = 1.0 if called.ends_with("_wing") else smoothstep(-0.16, -0.24, spots[i].z) if called == kind else 0.0
				if color.s > 0.28:
					continue
			else:
				marking = _marking(color, was[0], was[1])
				if marking < 0.0:
					known[shade] = color
					continue
			var old: Color = was[0].lerp(was[1], marking)
			var light := clampf(color.get_luminance() / old.get_luminance(), 0.55, 1.18)
			var new: Color = now[0].lerp(now[1], marking)
			painted[i] = Color(minf(new.r * light, 1.0), minf(new.g * light, 1.0), minf(new.b * light, 1.0), color.a)
			known[shade] = painted[i]
		arrays[Mesh.ARRAY_COLOR] = painted
		fresh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return fresh


static func _color(id: String, plain: Color) -> Color:
	for color: Dictionary in colors:
		if color["id"] == id:
			return Color(color["color"]) if color.has("color") else plain
	return plain


## 0 for the coat, 1 for the markings, or -1 for ears, noses and other parts that keep their color.
static func _marking(color: Color, coat: Color, marks: Color) -> float:
	var line := Vector3(marks.r - coat.r, marks.g - coat.g, marks.b - coat.b)
	var at := Vector3(color.r - coat.r, color.g - coat.g, color.b - coat.b)
	var along := clampf(at.dot(line) / line.length_squared(), 0.0, 1.0)
	# Shadows are darker but have the same tint, so only a tint that is far off counts as something else.
	var like := coat.lerp(marks, along)
	var off := absf((color.r - color.b) / maxf(color.v, 0.2) - (like.r - like.b) / maxf(like.v, 0.2))
	if off > 0.2:
		return -1.0
	return smoothstep(0.3, 0.7, along)
