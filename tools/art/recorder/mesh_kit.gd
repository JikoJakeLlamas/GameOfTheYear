class_name MeshKit
extends RefCounted
## Stands in for the game's MeshKit while icons are made: instead of building a coarse mesh it notes what was asked for,
## so that Blender can make the same thing round and smooth. See tools/blender/icon_shapes.sh.

const LEAFY := 0.75
const STONY := 0.5
const SMALL_LEAVES := 0.82
const TILED := 0.92
const PLASTERED := 0.2
const BARK := 0.15
const FUR := 0.62
const SCUFFED := 0.44
const PLAID := 0.48
const CLOTH := 0.54
const WOODEN := 0.3

var _ops := []


func _note(what: String, color: Color, values: Array) -> MeshKit:
	var flat := []
	for value: Variant in values:
		if value is Vector3:
			flat.append([value.x, value.y, value.z])
		elif value is Vector2:
			flat.append([value.x, value.y])
		else:
			flat.append(value)
	_ops.append([what, color.to_html(false), snappedf(color.a, 0.01), flat])
	return self


func box(center: Vector3, size: Vector3, color: Color, rotation := Vector3.ZERO) -> MeshKit:
	return _note("box", color, [center, size, rotation])


func ball(center: Vector3, size: Vector3, color: Color, _detail := 12, rotation := Vector3.ZERO) -> MeshKit:
	return _note("ball", color, [center, size, rotation])


func tube(center: Vector3, bottom: float, top: float, height: float, color: Color, rotation := Vector3.ZERO, _sides := 0) -> MeshKit:
	return _note("tube", color, [center, bottom, top, height, rotation])


func capsule(center: Vector3, radius: float, height: float, color: Color, rotation := Vector3.ZERO, _sides := 8) -> MeshKit:
	return _note("capsule", color, [center, radius, height, rotation])


func pipe(from: Vector3, to: Vector3, radius: float, color: Color) -> MeshKit:
	return _note("pipe", color, [from, to, radius])


func ring(center: Vector3, radius: float, thick: float, color: Color, rotation := Vector3.ZERO, _sides := 14) -> MeshKit:
	return _note("ring", color, [center, radius, thick, rotation])


func leaf(from: Vector3, reach: Vector3, width: float, color: Color) -> MeshKit:
	return _note("leaf", color, [from, reach, width])


func leaves(middle: Vector3, size: Vector3, count: int, length: float, color: Color, lowest := -0.4) -> MeshKit:
	return _note("leaves", color, [middle, size, count, length, lowest])


func crown(middle: Vector3, size: Vector3, color: Color, _clumps := 6, _detail := 8, _small := false) -> MeshKit:
	return _note("leaves", color, [middle, size, 90, size.x * 0.12, -0.7])


func swell(_first: int, _from: Vector3, _by: float) -> void:
	pass


func size_now() -> int:
	return _ops.size()


static func brighter(color: Color, amount: float) -> Color:
	return Color.from_hsv(color.h, color.s, clampf(color.v * (1.0 + amount), 0.0, 1.0), color.a)


func prism(center: Vector3, size: Vector3, color: Color, rotation := Vector3.ZERO) -> MeshKit:
	return _note("prism", color, [center, size, rotation])


func slab(origin: Vector3, a: Vector2, b: Vector2, depth: float, color: Color, yaw := 0.0, thick := 0.14) -> MeshKit:
	var middle := (a + b) / 2.0
	return box(origin + Vector3(middle.x, middle.y, 0).rotated(Vector3.UP, yaw), Vector3(a.distance_to(b), thick, depth), color, Vector3(0, yaw, (b - a).angle()))


func wall(origin: Vector3, points: PackedVector2Array, color: Color, yaw := 0.0) -> MeshKit:
	return _note("wall", color, [origin, Array(points).map(func(p: Vector2) -> Array: return [p.x, p.y]), yaw])


func roof(origin: Vector3, width: float, height: float, depth: float, color: Color, gable: Color, yaw := 0.0) -> MeshKit:
	return _note("roof", color, [origin, width, height, depth, gable.to_html(false), yaw])


func tile(center: Vector3, half: Vector2, color: Color) -> MeshKit:
	return _note("tile", color, [center, half])


func build() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.UP, Vector3.RIGHT])
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.set_meta("ops", _ops)
	return mesh


func node() -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = build()
	return instance


static func glowing(color: Color) -> Color:
	return Color(color, 0.0)
