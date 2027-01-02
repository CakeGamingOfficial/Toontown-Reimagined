extends Node3D

## What The Clean Sweep wears and carries: the mustache that sweeps while he talks, the vacuum on
## his back with a bag that gets fatter, and his broom. The numbers come from dust_up.gd.

const NODE := "SweepKit"
const BROOM := "OutfitBroom"
const _VACUUM := "res://assets/cog_nation/sweep_vacuum.glb"
const _HELD := "res://assets/cog_nation/sweep_broom_held.glb"
## Where the vacuum hangs, from the joint of his badge: aside, up and forward.
const _AT := Vector3(0.0, 0.25, -0.62)
const _SIZE := 0.95
const BROOM_AT := Vector3(-0.25, -0.35, -0.16)
const BROOM_SIZE := 0.62
const RUBBER := Color(1.0, 0.83, 0.25)

## 0 is an empty bag, 1 is one that is about to burst.
var full := 0.0
## His broom is somewhere else, so there is none in his hand.
var away := false
## He is sneezing. It goes from 0 to 1 and the mustache goes with it.
var sneeze := 0.0

var _shown := 0.0
var _clock := 0.0
var _stache: Node3D
var _stache_home := Transform3D.IDENTITY
var _bag: Node3D
var _tank: Node3D
var _broom: Node3D
var _who: Node


## Puts all of it on a Cog who is standing in his first pose.
static func fit(actor: Node3D, head: Node3D) -> void:
	var chest := actor.find_child("joint_attachMeter", true, false) as Node3D
	var packed := load(_VACUUM) as PackedScene
	if head == null or chest == null or packed == null or head.has_node(NODE):
		return
	var kit := (load("res://scenes/cogs/sweep_kit.gd") as GDScript).new() as Node3D
	kit.name = NODE
	head.add_child(kit)
	var tank := packed.instantiate() as Node3D
	tank.name = "SweepVacuum"
	chest.add_child(tank)
	# His head looks the way his front does.
	var skull := _from(head, actor)
	var faces := skull.basis.orthonormalized()
	var joint := _from(chest, actor)
	var unit := skull.basis.x.length() / 1.3
	tank.transform = joint.affine_inverse() * Transform3D(faces.scaled(Vector3.ONE * _SIZE * unit), joint.origin + faces * _AT * unit)
	var hand := actor.find_child("joint_Rhold", true, false) as Node3D
	var broom: Node3D = null
	# The defeat clip never moves that joint, so it would hang in the air.
	if hand != null and actor.name != &"LoseActor" and not hand.has_node(BROOM):
		broom = (load(_HELD) as PackedScene).instantiate() as Node3D
		broom.name = BROOM
		hand.add_child(broom)
		broom.basis = Basis.from_scale(Vector3.ONE * BROOM_SIZE)
		broom.position = BROOM_AT
	kit.call("_take", head, tank, broom)


static func _from(node: Node3D, space: Node3D) -> Transform3D:
	var found := Transform3D.IDENTITY
	var step: Node = node
	while step != null and step != space:
		if step is Node3D:
			found = (step as Node3D).transform * found
		step = step.get_parent()
	return found


## Tells every kit on this Cog how things are.
static func tell(cog: Node, key: String, value: Variant) -> void:
	for kit: Node in cog.find_children(NODE, "", true, false) if cog != null else []:
		kit.set(key, value)


func _take(head: Node3D, tank: Node3D, broom: Node3D) -> void:
	_stache = head.find_child("Mustache", true, false) as Node3D
	_tank = tank
	_bag = tank.find_child("Bag", true, false) as Node3D
	_broom = broom
	if _stache != null:
		_stache_home = _stache.transform


## Whoever it is that has this head on, and says things.
func _speaker() -> Node:
	if not is_instance_valid(_who):
		_who = self
		while _who != null and not _who is StreetCog:
			_who = _who.get_parent()
	return _who


func _process(delta: float) -> void:
	_clock += delta
	_shown = move_toward(_shown, full, delta * 1.6)
	var who := _speaker()
	var talks := who != null and String(who.get_meta("chat_line", "")) != "" and Time.get_ticks_msec() < int(who.get_meta("chat_until", 0))
	if is_instance_valid(_stache):
		var sweep := sin(_clock * (13.0 if talks else 1.4)) * (1.0 if talks else 0.12)
		var turn := Basis(Vector3.BACK, sweep * 0.16) * Basis(Vector3.UP, sweep * 0.2) * Basis(Vector3.RIGHT, -sneeze * 1.1)
		_stache.transform = Transform3D(_stache_home.basis * turn, _stache_home.origin + Vector3(sweep * 0.1, sneeze * 0.05, absf(sweep) * 0.02))
	if is_instance_valid(_bag):
		var fat := 1.0 + _shown * 1.15
		var breath := sin(_clock * (3.0 + _shown * 9.0)) * 0.03 * (1.0 + _shown)
		_bag.scale = Vector3(fat + breath, 1.0 + _shown * 0.3 - breath, fat + breath)
		_bag.position.z = -1.62 - _shown * 0.5
	if is_instance_valid(_broom):
		_broom.visible = not away and _gripped(_broom.get_parent() as Node3D)


static func _gripped(hand: Node3D) -> bool:
	return hand != null and hand.basis.x.normalized().x < 0.995
