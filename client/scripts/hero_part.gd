class_name HeroPart
extends Resource
## One piece of an adventurer, with the shapes it can take. Made by tools/art/take_heroes.gd.

@export var points: PackedVector3Array
@export var normals: PackedVector3Array
@export var uv: PackedVector2Array
@export var colors: PackedColorArray
@export var bones: PackedByteArray  # four for each point
@export var weights: PackedByteArray
@export var index: PackedInt32Array
## The light copy for far away uses only these points.
@export var far_points: PackedInt32Array
@export var far_index: PackedInt32Array
## Name of a shape, such as Nose_02_Narrow: which points it moves, and by how much.
@export var shapes: Dictionary
@export var info: Dictionary
