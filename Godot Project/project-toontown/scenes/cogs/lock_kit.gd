extends Node3D

## What The Lockout wears and carries: the bow of his padlock head, which pops up when he is
## startled, and the ring of ninety-nine keys in his hand. The numbers come from lockdown.gd.

const NODE := "LockKit"
const RING := "OutfitKeys"
const _HELD := "res://assets/cog_nation/lock_keyring.glb"
const RING_AT := Vector3(-0.25, -0.35, -0.16)
const RING_SIZE := 0.62

## He is looking for them, or has dropped them, so there are none in his hand.
var away := false
## How far his lock has sprung open, from 0 to 1.
var open := 0.0
## He shakes them, from 0 to 1.
var shake := 0.0

var _clock := 0.0
var _opened := 0.0
var _bow: Node3D
var _bow_home := Transform3D.IDENTITY
var _ring: Node3D
var _who: Node


## Puts all of it on a Cog who is standing in his first pose.
static func fit(actor: Node3D, head: Node3D) -> void:
	if head == null or head.has_node(NODE):
		return
	var kit := (load("res://scenes/cogs/lock_kit.gd") as GDScript).new() as Node3D
	kit.name = NODE
	head.add_child(kit)
	var hand := actor.find_child("joint_Rhold", true, false) as Node3D
	var ring: Node3D = null
	# The defeat clip never moves that joint, so it would hang in the air.
	if hand != null and actor.name != &"LoseActor" and not hand.has_node(RING):
		ring = (load(_HELD) as PackedScene).instantiate() as Node3D
		ring.name = RING
		hand.add_child(ring)
		ring.position = RING_AT
		ring.scale = Vector3.ONE * RING_SIZE
	kit.call("_take", head, ring)


## Tells every kit on this Cog how things are.
static func tell(cog: Node, key: String, value: Variant) -> void:
	for kit: Node in cog.find_children(NODE, "", true, false) if cog != null else []:
		kit.set(key, value)


func _take(head: Node3D, ring: Node3D) -> void:
	_bow = head.find_child("Shackle", true, false) as Node3D
	_ring = ring
	if _bow != null:
		_bow_home = _bow.transform


## Whoever it is that has this head on, and says things.
func _speaker() -> Node:
	if not is_instance_valid(_who):
		_who = self
		while _who != null and not _who is StreetCog:
			_who = _who.get_parent()
	return _who


func _process(delta: float) -> void:
	_clock += delta
	_opened = move_toward(_opened, open, delta * 5.0)
	var who := _speaker()
	var talks := who != null and String(who.get_meta("chat_line", "")) != "" and Time.get_ticks_msec() < int(who.get_meta("chat_until", 0))
	if is_instance_valid(_bow):
		# It rattles while he talks, and turns to the side once it is open.
		var rattle := absf(sin(_clock * 15.0)) * 0.05 if talks else 0.0
		_bow.transform = Transform3D(Basis(Vector3.UP, _opened * 0.7) * Basis(Vector3.BACK, sin(_clock * 15.0) * 0.03 if talks else 0.0) * _bow_home.basis, _bow_home.origin + Vector3.UP * (rattle + _opened * 0.3))
	if is_instance_valid(_ring):
		var hand := _ring.get_parent() as Node3D
		_ring.visible = not away and hand.basis.x.normalized().x < 0.995
		if _ring.visible:
			# It hangs straight down, whatever his hand is doing.
			var size := hand.global_basis.get_scale().x * RING_SIZE
			var side := _flat(hand.global_basis.y)
			var swing := sin(_clock * (2.1 + shake * 22.0)) * (0.07 + shake * 0.35)
			_ring.global_basis = (Basis(side.cross(Vector3.UP).normalized(), Vector3.UP, side) * Basis(Vector3.BACK, swing)).orthonormalized().scaled(Vector3.ONE * size)


static func _flat(way: Vector3) -> Vector3:
	var flat := Vector3(way.x, 0.0, way.z)
	return flat.normalized() if flat.length() > 0.05 else Vector3.BACK
