class_name HorseMount
extends Node3D
## A saddled horse under its rider. It looks towards +z, like an avatar, and stands on the ground at the origin.

const JOINTS: Dictionary = Critter.JOINTS["horse"]
const STRIDE := 3.4  # meters in one gallop step

var lift := 0.0  # how far the back is up right now. The rider goes along
var lean := 0.0  # nose up or down
var _body: Node3D
var _head: Node3D
var _tail: Node3D
var _legs: Array[Node3D] = []
var _phase := 0.0
var _clock := randf() * 60.0
var _heard := 0  # hoof beats so far


## look is a coat and a place in the colors of the cloths, as in "black 2".
static func build(look: String) -> HorseMount:
	var horse := HorseMount.new()
	var coat := "horse_" + look.get_slice(" ", 0)
	horse._body = Node3D.new()
	horse._body.name = "Body"
	horse.add_child(horse._body)
	for part: String in [coat, "horse_cloth_" + look.get_slice(" ", 1), "horse_saddle"]:
		horse._body.add_child(MeshKit.sculpted(part))
	horse._head = horse._turning(coat + "_head", JOINTS["head"])
	var reins := MeshKit.sculpted("horse_reins")
	reins.position = -JOINTS["head"]
	horse._head.add_child(reins)
	horse._tail = horse._turning(coat + "_tail", JOINTS["tail"])
	for at: Vector3 in JOINTS["legs"]:
		var leg := horse._turning(coat + "_leg", Vector3(0, at.y, 0))
		leg.position = at
		horse._legs.append(leg)
	return horse


func back() -> Node3D:
	return _body


func _turning(part: String, joint: Vector3) -> Node3D:
	var holder := Node3D.new()
	holder.position = joint
	var model := MeshKit.sculpted(part)
	model.position = -joint
	holder.add_child(model)
	_body.add_child(holder)
	return holder


## gone: meters since the last picture. going: 0 standing, 1 on its way.
func move(delta: float, gone: float, going: float, heard: bool) -> void:
	_clock += delta
	_phase += gone / STRIDE * TAU
	var beat := sin(_phase)
	lift = (0.045 + 0.075 * beat) * going
	lean = -cos(_phase) * 0.075 * going
	_body.position.y = lift
	_body.rotation.x = lean
	# The front legs land one shortly after the other, and so do the back legs.
	for i in _legs.size():
		var late: float = [0.0, 0.7, 2.9, 3.5][i]
		_legs[i].rotation.x = sin(_phase - late) * 0.78 * going
	var idle := 1.0 - going
	_head.rotation = Vector3(0.1 * going + cos(_phase) * 0.12 * going + sin(_clock * 0.9) * 0.05 * idle, sin(_clock * 0.55) * 0.22 * idle, 0)
	_tail.rotation = Vector3(0.75 * going + sin(_phase) * 0.12 * going, 0, sin(_clock * 1.8) * 0.2 * idle + sin(_clock * 7.0) * 0.08 * going)
	var beats := floori(_phase / PI * 1.5)
	if heard and beats != _heard and going > 0.3:
		Sounds.play("clop_1" if beats % 2 else "clop_2", -13.0)
	_heard = beats
