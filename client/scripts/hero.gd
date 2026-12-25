class_name Hero
## The adventurers: textured people whose face, body and hair can each take five shapes.
## Avatar draws them for the outfit "adventurer". Made from the customization pack by tools/blender/heroes.py.

const OUTFIT := "adventurer"
## The choices of a look, and the shapes behind choices 2 to 5. The first choice is the model as it is.
const SHAPES := {
	"nose": ["Nose_02_Narrow", "Nose_03_Wide", "Nose_04_Rounded", "Nose_05_Pronounced"],
	"eye_shape": ["Eyes_02_Large", "Eyes_03_Small", "Eyes_04_WideSet", "Eyes_05_CloseSet"],
	"brows": ["Brows_02_Straight", "Brows_03_Arched", "Brows_04_Raised", "Brows_05_Lowered"],
	"chin": ["Chin_02_Pointed", "Chin_03_Rounded", "Chin_04_Short", "Chin_05_Long"],
	"face": ["Face_02_Narrow", "Face_03_Wide", "Face_04_Angular", "Face_05_Soft"],
	"ears": ["Ears_02_Small", "Ears_03_Large", "Ears_04_Outward", "Ears_05_Close"],
	"build": ["Build_02_Slim", "Build_03_Athletic", "Build_04_Stocky", "Build_05_Soft"],
}
const NAMES := {
	"nose": ["Classic", "Narrow", "Wide", "Rounded", "Pronounced"], "eye_shape": ["Classic", "Large", "Small", "Wide set", "Close set"],
	"brows": ["Classic", "Straight", "Arched", "Raised", "Lowered"], "chin": ["Classic", "Pointed", "Rounded", "Short", "Long"],
	"face": ["Classic", "Narrow", "Wide", "Angular", "Soft"], "ears": ["Classic", "Small", "Large", "Outward", "Close"], "build": ["Classic", "Slim", "Athletic", "Stocky", "Soft"],
}
const HAIR_NAMES := {"man": ["Classic", "Swept side", "Textured crop", "Medium layers", "Messy waves"], "woman": ["Ponytail", "Bob", "High bun", "Twin braids", "Long layers"]}
## The painted skin, times this, is the skin of the pack's five pictures.
const TONES := {
	"#fbe0c8": Color(1.053, 1.085, 1.122), "#f3cfae": Color(1, 1, 1), "#d9a37a": Color(0.91, 0.79, 0.68), "#b57a50": Color(0.721, 0.573, 0.463), "#7c4d32": Color(0.523, 0.399, 0.329), "#5a3524": Color(0.4, 0.29, 0.235),
}
const SKINS := ["#fbe0c8", "#f3cfae", "#d9a37a", "#b57a50", "#7c4d32"]
## With these colors the hair and the eyes stay as they were painted.
const OWN_HAIR := {"man": "#2b1d17", "woman": "#6b3f22"}
const OWN_EYES := "#5b3a22"
## Lower and upper edge of the eyes, how wide they reach, and the plain skin over them.
const LIDS := {"man": Vector4(1.411, 1.461, 0.089, 1.463), "woman": Vector4(1.446, 1.506, 0.11, 1.508)}
const COVERS_EARS := {"man": ["2"], "woman": ["2", "5"]}
const UNDER_HAT := ["straw", "cap", "bandana"]

static var _parts := {}
static var _meshes := {}  # a WeakRef for each mesh that someone wears now


static func is_one(look: Dictionary) -> bool:
	return look.get("outfit") == OUTFIT


static func part(name: String) -> HeroPart:
	if not _parts.has(name):
		_parts[name] = load("res://art/heroes/%s.res" % name)
	return _parts[name]


static func info(body: String) -> Dictionary:
	return part(body).info


static func hair_of(look: Dictionary) -> String:
	return "%s_hair_%s" % [look["body"], look.get("hairdo", "1")]


## What this look changes about the model, for the body and for the hair.
static func shapes_of(look: Dictionary, hair: bool) -> PackedStringArray:
	var out := PackedStringArray()
	for kind: String in SHAPES:
		var choice := int(look.get(kind, "1"))
		if choice > 1 and (not hair or kind == "face"):
			out.append(SHAPES[kind][choice - 2])
	if hair and look["hat"] in UNDER_HAT:
		out.append("Hat")
	if not hair and look.get("hairdo", "1") in COVERS_EARS[look["body"]]:
		for shape in SHAPES["ears"]:
			var at := out.find(shape)
			if at >= 0:
				out.remove_at(at)
		out.append("Tuck")
	return out


static func mesh(name: String, shapes: PackedStringArray, far: bool) -> ArrayMesh:
	var key := "%s %s %s" % [name, ",".join(shapes), far]
	var had: WeakRef = _meshes.get(key)
	if had and had.get_ref():
		return had.get_ref()
	if _meshes.size() > 200:
		for old: String in _meshes.keys():
			if _meshes[old].get_ref() == null:
				_meshes.erase(old)
	var from := part(name)
	var points := from.points.duplicate()
	for shape in shapes:
		var moves: Array = from.shapes.get(shape, [])
		if moves.is_empty():
			continue
		var which: PackedInt32Array = moves[0]
		var by: PackedVector3Array = moves[1]
		for i in which.size():
			points[which[i]] += by[i]
	var spots := PackedVector2Array()
	for p in from.points:
		spots.append(Vector2(p.x, p.y))
	var made := _build(points, from.normals, from.uv, from.colors, spots, from.bones, from.weights, from.index, from, far)
	_meshes[key] = weakref(made)
	return made


static func _build(points: PackedVector3Array, normals: PackedVector3Array, uv: PackedVector2Array, colors: PackedColorArray, spots: PackedVector2Array, bones: PackedByteArray, weights: PackedByteArray, index: PackedInt32Array, from: HeroPart, far: bool) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var out := ArrayMesh.new()
	if not far:
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_TEX_UV2] = spots
		arrays[Mesh.ARRAY_COLOR] = colors
		var which := PackedInt32Array()
		var much := PackedFloat32Array()
		for i in bones.size():
			which.append(bones[i])
			much.append(weights[i] / 255.0)
		arrays[Mesh.ARRAY_BONES] = which
		arrays[Mesh.ARRAY_WEIGHTS] = much
		arrays[Mesh.ARRAY_INDEX] = index
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return out
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var s := PackedVector2Array()
	var c := PackedColorArray()
	var b := PackedByteArray()
	var w := PackedByteArray()
	for i in from.far_points:
		p.append(points[i])
		n.append(normals[i])
		u.append(uv[i])
		s.append(spots[i])
		c.append(colors[i])
		b.append_array(bones.slice(i * 4, i * 4 + 4))
		w.append_array(weights.slice(i * 4, i * 4 + 4))
	arrays[Mesh.ARRAY_VERTEX] = p
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_TEX_UV] = u
	arrays[Mesh.ARRAY_TEX_UV2] = s
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_CUSTOM0] = b
	arrays[Mesh.ARRAY_CUSTOM1] = w
	arrays[Mesh.ARRAY_INDEX] = from.far_index
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	return out


static func body_material(look: Dictionary) -> ShaderMaterial:
	var material := _material(look["body"])
	material.set_shader_parameter("tone", TONES.get(look["skin"], Color.WHITE))
	material.set_shader_parameter("tinted_eyes", look["eyes"] != OWN_EYES)
	material.set_shader_parameter("iris", Color(look["eyes"]))
	material.set_shader_parameter("scarf", look["extra"] == "scarf")
	material.set_shader_parameter("accent", Color(look["accent"]))
	var face: Array = info(look["body"])["face"]  # two rows of three
	material.set_shader_parameter("face", Basis(Vector3(face[0][0], face[1][0], 0), Vector3(face[0][1], face[1][1], 0), Vector3(face[0][2], face[1][2], 1)))
	material.set_shader_parameter("lids", LIDS[look["body"]])
	return material


static func hair_material(look: Dictionary) -> ShaderMaterial:
	var name := hair_of(look)
	var material := _material(name)
	material.set_shader_parameter("hair", true)
	material.set_shader_parameter("dyed", look["hair"] != OWN_HAIR[look["body"]])
	material.set_shader_parameter("dye", Color(look["hair"]))
	material.set_shader_parameter("bright", part(name).info["bright"])
	return material


static func _material(picture: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/hero.gdshader")
	material.set_shader_parameter("picture", load("res://art/heroes/%s.png" % picture))
	return material


## Where each bone is in this body, and how the model gets from the pose of the pack, with its arms out, to these bones.
static func skeleton(body: String) -> Array:
	var from := info(body)
	var out := []
	for i in from["rest"].size():
		var turn := _turn(from["turn"][i])
		var rest := _vector(from["rest"][i])
		out.append([rest, Transform3D(Basis(turn), rest - turn * _vector(from["pose"][i]))])
	return out


static func _vector(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


static func _turn(a: Array) -> Quaternion:
	return Quaternion(a[1], a[2], a[3], a[0]).normalized()


static var _steps := {}

## Turns of all bones, and how far the hips moved, at `at` (0 to 1) in the walking or running of the pack.
static func step(body: String, kind: String, at: float) -> Array:
	var key := body + kind
	if not _steps.has(key):
		var turns := []
		var hips := PackedVector3Array()
		for row: Array in info(body)["steps"][kind]["turns"]:
			turns.append(row.map(func(q: Array) -> Quaternion: return _turn(q)))
		for h: Array in info(body)["steps"][kind]["hips"]:
			hips.append(_vector(h))
		_steps[key] = [turns, hips]
	var all: Array = _steps[key][0]
	var spot := fposmod(at, 1.0) * all.size()
	var i := int(spot) % all.size()
	var next := (i + 1) % all.size()
	var between := spot - floorf(spot)
	var out: Array[Quaternion] = []
	for bone in all[i].size():
		out.append((all[i][bone] as Quaternion).slerp(all[next][bone], between))
	return [out, (_steps[key][1][i] as Vector3).lerp(_steps[key][1][next], between)]


## Hats, glasses and the like were made for another head. This is the same thing, moved to where this head has it.
static func worn(item: String, look: Dictionary, far: bool) -> ArrayMesh:
	var key := "wear %s %s %s %s" % [item, look["body"], look.get("hairdo", "1") if item in ["flower", "bow"] else "", far]
	var had: WeakRef = _meshes.get(key)
	if had and had.get_ref():
		return had.get_ref()
	var old: ArrayMesh = load("res://art/people/%swear_%s.res" % ["far/" if far else "", item])
	var arrays := old.surface_get_arrays(0)
	var place := place_for(item, look)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in points.size():
		points[i] = place * points[i]
	arrays[Mesh.ARRAY_VERTEX] = points
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, ((Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)) if far else 0)
	_meshes[key] = weakref(made)
	return made


## A point on the head these things were made for, the same point on this head, and the size.
const PLACES := {
	"man": {
		"hat": [Vector3(0, 1.63, -0.022), Vector3(0, 1.53, -0.015), Vector3(0.98, 1.0, 0.98)],
		"cap": [Vector3(0, 1.63, -0.022), Vector3(0, 1.533, -0.015), Vector3(0.97, 1.18, 0.97)],
		"bandana": [Vector3(0, 1.63, -0.022), Vector3(0, 1.533, -0.015), Vector3(0.97, 1.18, 0.97)],
		"flower": [Vector3(0.136, 1.611, 0.074), Vector3(0.128, 1.545, 0.075), Vector3(1, 1, 1)],
		"bow": [Vector3(0, 1.63, -0.022), Vector3(0, 1.512, -0.012), Vector3(1.0, 1.0, 1.0)],
		"glasses": [Vector3(0, 1.505, 0.15), Vector3(0, 1.437, 0.112), Vector3(0.75, 0.8, 0.8)],
		"mustache": [Vector3(0, 1.442, 0.142), Vector3(0, 1.374, 0.116), Vector3(0.8, 0.8, 0.8)],
		"beard": [Vector3(0, 1.352, 0.1), Vector3(0, 1.312, 0.072), Vector3(0.83, 0.8, 0.83)],
		"earrings": [Vector3(0, 1.45, 0), Vector3(0, 1.385, -0.02), Vector3(0.77, 0.84, 0.84)],
	},
	"woman": {
		"hat": [Vector3(0, 1.63, -0.022), Vector3(0, 1.552, 0.07), Vector3(0.96, 1.05, 0.96)],
		"flower": [Vector3(0.136, 1.611, 0.074), Vector3(0.122, 1.56, 0.115), Vector3(1, 1, 1)],
		"bow": [Vector3(0, 1.63, -0.022), Vector3(0, 1.535, 0.08), Vector3(1.0, 1.0, 1.0)],
		"glasses": [Vector3(0, 1.505, 0.15), Vector3(0, 1.478, 0.172), Vector3(0.75, 0.8, 0.8)],
		"mustache": [Vector3(0, 1.442, 0.142), Vector3(0, 1.41, 0.178), Vector3(0.7, 0.7, 0.7)],
		"beard": [Vector3(0, 1.352, 0.1), Vector3(0, 1.345, 0.12), Vector3(0.75, 0.75, 0.75)],
		"earrings": [Vector3(0, 1.45, 0), Vector3(0, 1.42, 0.09), Vector3(0.68, 0.8, 0.76)],
	},
}

static func place_for(item: String, look: Dictionary) -> Transform3D:
	var body: Dictionary = PLACES[look["body"]]
	var p: Array = body.get(item, body["hat"])
	var basis := Basis.from_scale(p[2])
	return Transform3D(basis, p[1] - basis * p[0])
