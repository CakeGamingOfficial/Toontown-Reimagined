extends RefCounted

## What a facility's boss wears on top of its Cog. The cloth is painted on like the
## waiter's. The band of a hat is cut to the head it sits on, so one hat fits every
## head in a department, and only its height and tilt are set by hand.

const SUPERVISOR := "supervisor"
const FOREMAN := "foreman"
const CLERK := "clerk"
const PRESIDENT := "president"
const WARDEN := "warden"
## The mini-bosses of the taskline, each with a head of its own.
const GROUNDBREAKER := "groundbreaker"
const METRONOME := "metronome"
const CRITIC := "critic"
const AUDITOR := "night_auditor"
const LAWBOT := "abominable_lawbot"
const MANAGER := "branch_manager"
const MASTERMIND := "mastermind"
## The Silly Meter's. He is on no street, so he has no department's story to him.
const BLANKET := "wet_blanket"
## The first of the three who keep the keys of the Broom Closet, in Cog Nation.
const PRESSURE := "pressure_point"
## The second of them.
const SWEEP := "clean_sweep"
## And the last of them.
const LOCKOUT := "lockout"
## A Cog he has swept together out of dust.
const DUSTY := "dusty"
const _SHADE := preload("res://scenes/cogs/cog_shade.gdshader")
const _KIT := preload("res://scenes/cogs/sweep_kit.gd")
const _LOCK_KIT := preload("res://scenes/cogs/lock_kit.gd")
const _CLOTH: Dictionary = {
	LOCKOUT: {
		"torso": "res://assets/cogs/cloth/lockout_blazer.png",
		"arms": "res://assets/cogs/cloth/lockout_sleeve.png",
		"legs": "res://assets/cogs/cloth/lockout_leg.png",
	},
	SWEEP: {
		"torso": "res://assets/cogs/cloth/clean_sweep_blazer.png",
		"arms": "res://assets/cogs/cloth/clean_sweep_sleeve.png",
		"legs": "res://assets/cogs/cloth/clean_sweep_leg.png",
	},
	PRESSURE: {
		"torso": "res://assets/cogs/cloth/pressure_point_blazer.png",
		"arms": "res://assets/cogs/cloth/pressure_point_sleeve.png",
		"legs": "res://assets/cogs/cloth/pressure_point_leg.png",
	},
	BLANKET: {
		"torso": "res://assets/cogs/cloth/wet_blanket_blazer.png",
		"arms": "res://assets/cogs/cloth/wet_blanket_sleeve.png",
		"legs": "res://assets/cogs/cloth/wet_blanket_leg.png",
	},
	SUPERVISOR: {
		"torso": "res://assets/cogs/cloth/supervisor_blazer.png",
		"arms": "res://assets/cogs/cloth/supervisor_sleeve.png",
	},
	# The stripes go straight round, so each body shape has its own vest.
	FOREMAN: {
		"torso_a": "res://assets/cogs/cloth/foreman_vest_a.png",
		"torso_b": "res://assets/cogs/cloth/foreman_vest_b.png",
		"torso_c": "res://assets/cogs/cloth/foreman_vest_c.png",
	},
	CLERK: {
		"torso": "res://assets/cogs/cloth/clerk_shirt.png",
		"arms": "res://assets/cogs/cloth/clerk_sleeve.png",
	},
	PRESIDENT: {
		"torso": "res://assets/cogs/cloth/president_blazer.png",
		"arms": "res://assets/cogs/cloth/president_sleeve.png",
	},
	WARDEN: {
		"torso": "res://assets/cogs/cloth/warden_coat.png",
		"arms": "res://assets/cogs/cloth/warden_sleeve.png",
		"legs": "res://assets/cogs/cloth/warden_leg.png",
	},
	GROUNDBREAKER: {
		"torso": "res://assets/cogs/cloth/groundbreaker_blazer.png",
		"arms": "res://assets/cogs/cloth/groundbreaker_sleeve.png",
		"legs": "res://assets/cogs/cloth/groundbreaker_leg.png",
	},
	METRONOME: {
		"torso": "res://assets/cogs/cloth/metronome_blazer.png",
		"arms": "res://assets/cogs/cloth/metronome_sleeve.png",
		"legs": "res://assets/cogs/cloth/metronome_leg.png",
	},
	CRITIC: {
		"torso": "res://assets/cogs/cloth/critic_blazer.png",
		"arms": "res://assets/cogs/cloth/critic_sleeve.png",
		"legs": "res://assets/cogs/cloth/critic_leg.png",
	},
	AUDITOR: {
		"torso": "res://assets/cogs/cloth/night_auditor_blazer.png",
		"arms": "res://assets/cogs/cloth/night_auditor_sleeve.png",
		"legs": "res://assets/cogs/cloth/night_auditor_leg.png",
	},
	LAWBOT: {
		"torso": "res://assets/cogs/cloth/abominable_lawbot_blazer.png",
		"arms": "res://assets/cogs/cloth/abominable_lawbot_sleeve.png",
		"legs": "res://assets/cogs/cloth/abominable_lawbot_leg.png",
	},
	MANAGER: {
		"torso": "res://assets/cogs/cloth/branch_manager_blazer.png",
		"arms": "res://assets/cogs/cloth/branch_manager_sleeve.png",
		"legs": "res://assets/cogs/cloth/branch_manager_leg.png",
	},
	MASTERMIND: {
		"torso": "res://assets/cogs/cloth/mastermind_coat.png",
		"arms": "res://assets/cogs/cloth/mastermind_sleeve.png",
		"legs": "res://assets/cogs/cloth/mastermind_leg.png",
	},
}
const _GRIP := Basis(Vector3(-0.15, -0.96, -0.24), Vector3(-0.73, 0.27, -0.63), Vector3(0.67, 0.08, -0.74))
## The Critic's fountain pen, as a part of him.
const PEN := "OutfitPen"
## The middle of his fist, along the line his fingers curl around. The nib comes out by his thumb.
const PEN_AT := Vector3(-0.25, -0.35, -0.16)
const DENIED := "res://assets/cogs/props/denied_stamp.png"
const COIN := "res://assets/cogs/props/mint_coin.png"
const GOLD := Color(0.93, 0.68, 0.16)

## Where the visor sits: how far forward and how high on the head joint, how many
## degrees it leans back, how long the brim is and how much it dips. The last number
## is where the head stops for the band, which the Loan Shark's snout runs past.
const _VISOR: Dictionary = {
	"sc": [0.0, 1.2, 6.0, 0.5, 0.62, 9.0],
	"pp": [0.0, 2.55, 6.0, 0.42, 0.62, 9.0],
	"tw": [0.0, 0.7, 14.0, 0.46, 0.6, 9.0],
	"bc": [0.0, 1.5, 4.0, 0.34, 0.62, 9.0],
	"nc": [0.0, 1.72, 14.0, 0.62, 0.5, 9.0],
	"mb": [0.0, 1.16, 4.0, 0.6, 0.62, 9.0],
	"ls": [-0.3, 0.98, 24.0, 0.62, -0.12, 0.12],
	"rb": [0.0, 1.47, 8.0, 0.56, 0.6, 9.0],
}
const _COINS := 15

## Where the hard hat sits: how high its rim is on the head joint, how many degrees it
## leans back and how long the peak is.
const _HARD_HAT: Dictionary = {
	"cc": [1.1, 4.0, 0.42],
	"tm": [1.64, 8.0, 0.4],
	"nd": [1.62, 14.0, 0.42],
	"gh": [1.17, 8.0, 0.5],
	"ms": [1.72, 6.0, 0.3],
	"tf": [1.56, 8.0, 0.42],
	"m": [1.56, 8.0, 0.42],
	"mh": [1.37, 8.0, 0.46],
}
## Where the golf cap sits: how high its band is on the head joint, how many degrees it
## leans back, how far the crown puffs out past the band, how tall it is and how long the
## peak is. The Downsizer's covers the little hat he already has.
const _GOLF_CAP: Dictionary = {
	"ym": [1.2, 8.0, 1.12, 0.62, 0.4],
	"ds": [1.5, 4.0, 1.75, 0.52, 0.26],
	"hh": [0.7, 6.0, 1.2, 0.42, 0.36],
	"cr": [0.7, 8.0, 1.22, 0.44, 0.34],
	"tbc": [1.42, 6.0, 1.7, 0.72, 0.36],
}
const _PLAID := "res://assets/cogs/cloth/president_plaid.png"
## Where each pair of goggles sits on the head joint: the middle of the face from side to
## side, how high, how many degrees the face is turned, how far each eye is from the
## middle, how big the glass is and how far forward. The last two are how far across the
## strap may look for the head. Trial and Error has a pair for each head.
const _GOGGLES: Dictionary = {
	"mt": [[0.0, 0.965, 0.0, 0.325, 0.27, 1.0, -9.0, 9.0]],
	"rd": [[0.0, 0.514, 0.0, 0.275, 0.19, 0.78, -9.0, 9.0]],
	"te": [[0.72, 0.6, 40.0, 0.255, 0.2, 0.62, 0.18, 9.0], [-0.53, 0.51, -30.0, 0.25, 0.2, 0.75, -9.0, 0.25]],
	"ts": [[0.0, 0.68, 0.0, 0.265, 0.21, 0.76, -9.0, 9.0]],
	"tk": [[0.0, 0.84, 0.0, 0.285, 0.215, 0.87, -9.0, 9.0]],
	"cl": [[0.0, 0.65, 0.0, 0.3, 0.22, 0.94, -9.0, 9.0]],
}
## The Mastermind's strap stops at the plates on his ears, and Classified's at the round ones
## under his hat.
const _STRAP_ENDS: Dictionary = {
	"mt": Vector3(0.84, 0.36, 0.965),
	"cl": Vector3(0.86, 0.3, 0.65),
}
const RUBBER := Color(0.3, 0.82, 0.78)
const HAT_YELLOW := Color(1.0, 0.8, 0.08)


static func cloth(outfit: String, part: String, body: String = "") -> Texture2D:
	var rack: Dictionary = _CLOTH.get(outfit, {})
	var path := String(rack.get(part, rack.get("%s_%s" % [part, body], "")))
	return load(path) as Texture2D if path != "" and ResourceLoader.exists(path) else null


## Which picture in the heads folder shows this Cog's face.
static func face(outfit: String, code: String) -> String:
	return outfit if outfit in [GROUNDBREAKER, METRONOME, CRITIC, AUDITOR, LAWBOT, MANAGER, BLANKET, PRESSURE, SWEEP, LOCKOUT] else code


## Takes the Cog's own head off and puts another on the same joint, where +Y is forward
## and +Z is up. A head's file has +Y up and faces +Z.
static func _swap_head(actor: Node3D, path: String, size: float) -> void:
	var joint := actor.find_child("joint_head", true, false) as Node3D
	var packed := load(path) as PackedScene
	if joint == null or packed == null or joint.has_node("OutfitHead"):
		return
	for old: Node in joint.find_children("*", "MeshInstance3D", true, false):
		(old as MeshInstance3D).visible = false
	var head := packed.instantiate() as Node3D
	head.name = "OutfitHead"
	joint.add_child(head)
	head.basis = Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)).scaled(Vector3.ONE * size)
	for item: Node in head.find_children("*", "MeshInstance3D", true, false):
		var piece := item as MeshInstance3D
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for index: int in piece.mesh.get_surface_count():
			var skin := piece.mesh.surface_get_material(index) as BaseMaterial3D
			if skin != null:
				var paint := _paint(Color.WHITE, skin.albedo_texture)
				# The parts of these three without a picture are colored in the model.
				if skin.vertex_color_use_as_albedo and (path.ends_with(PRESSURE + ".glb") or path.ends_with(SWEEP + ".glb") or path.ends_with(LOCKOUT + ".glb")):
					paint.set_shader_parameter("use_vertex_color", 1.0)
				piece.set_surface_override_material(index, paint)


## The Metronome's arm swings in front of the dial on his head.
static func _add_arm(actor: Node3D) -> void:
	var head := actor.find_child("OutfitHead", true, false) as Node3D
	var packed := load("res://assets/cogs/heads/metronome_arm.glb") as PackedScene
	if head == null or packed == null or head.has_node("TickingArm"):
		return
	var arm := (load("res://scenes/cogs/ticking_arm.gd") as GDScript).new() as Node3D
	arm.name = "TickingArm"
	head.add_child(arm)
	arm.position = Vector3(0.0, 1.42, 0.58)
	arm.set("lean", -0.15)
	var model := packed.instantiate() as Node3D
	arm.add_child(model)
	for item: Node in model.find_children("*", "MeshInstance3D", true, false):
		var piece := item as MeshInstance3D
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for index: int in piece.mesh.get_surface_count():
			var skin := piece.mesh.surface_get_material(index) as BaseMaterial3D
			if skin != null:
				piece.set_surface_override_material(index, _paint(Color.WHITE, skin.albedo_texture))


## Gray from his hat to his shoes, with some fluff left on his head.
static func _add_dust(actor: Node3D) -> void:
	for item: Node in actor.find_children("*", "MeshInstance3D", true, false):
		var piece := item as MeshInstance3D
		for index: int in piece.mesh.get_surface_count() if piece.mesh != null else 0:
			var skin := piece.get_surface_override_material(index) as ShaderMaterial
			if skin != null:
				skin.set_shader_parameter("dusty", 0.9)
	var joint := actor.find_child("joint_head", true, false) as Node3D
	var packed := load("res://assets/cog_nation/sweep_fluff.glb") as PackedScene
	if joint == null or packed == null or joint.has_node("OutfitFluff"):
		return
	var top := 0.0
	for item: Node in joint.find_children("*", "MeshInstance3D", true, false):
		if (item as MeshInstance3D).visible and item.get_parent() == joint:
			var box := (item as MeshInstance3D).transform * (item as MeshInstance3D).get_aabb()
			top = maxf(top, box.end.z)
	var fluff := packed.instantiate() as Node3D
	fluff.name = "OutfitFluff"
	joint.add_child(fluff)
	fluff.transform = Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)).scaled(Vector3.ONE * 0.55), Vector3(0.12, -0.05, maxf(top, 0.8) - 0.14))


## The pieces that are not painted on. The suit has to be standing in its first
## pose, before any animation has moved it.
static func add_pieces(actor: Node3D, outfit: String, code: String) -> void:
	if outfit == GROUNDBREAKER:
		_swap_head(actor, "res://assets/cogs/heads/groundbreaker.glb", 1.0)
	if outfit == METRONOME:
		_swap_head(actor, "res://assets/cogs/heads/metronome.glb", 0.86)
		_add_arm(actor)
	if outfit == AUDITOR:
		_swap_head(actor, "res://assets/cogs/heads/night_auditor.glb", 1.3)
	if outfit == LAWBOT:
		_swap_head(actor, "res://assets/cogs/heads/abominable_lawbot.glb", 1.3)
	if outfit == MANAGER:
		_swap_head(actor, "res://assets/cogs/heads/branch_manager.glb", 1.3)
	if outfit == BLANKET:
		_swap_head(actor, "res://assets/cogs/heads/wet_blanket.glb", 1.3)
	if outfit == PRESSURE:
		_swap_head(actor, "res://assets/cogs/heads/pressure_point.glb", 1.3)
		(load("res://scenes/cogs/boiler_gauge.gd") as GDScript).call("fit", actor, actor.find_child("OutfitHead", true, false))
	if outfit == SWEEP:
		_swap_head(actor, "res://assets/cogs/heads/clean_sweep.glb", 1.3)
		_add_rubber_gloves(actor, _KIT.RUBBER)
		_KIT.fit(actor, actor.find_child("OutfitHead", true, false) as Node3D)
	if outfit == LOCKOUT:
		_swap_head(actor, "res://assets/cogs/heads/lockout.glb", 1.3)
		_LOCK_KIT.fit(actor, actor.find_child("OutfitHead", true, false) as Node3D)
	if outfit == DUSTY:
		_add_dust(actor)
	if outfit == CRITIC:
		_swap_head(actor, "res://assets/cogs/heads/critic.glb", 1.45)
		_add_pen(actor)
	if outfit == FOREMAN:
		_add_hard_hat(actor, code)
	if outfit == CLERK:
		_add_stamp(actor)
	if outfit == PRESIDENT:
		_add_golf_cap(actor, code)
		_add_glove(actor)
	if outfit == WARDEN:
		_add_goggles(actor, code)
		_add_keys(actor)
		_add_rubber_gloves(actor)
	if outfit != SUPERVISOR:
		return
	var head := actor.find_child("joint_head", true, false) as Node3D
	# The body that blows up is given the standing head, with the visor already on it.
	if head != null and _VISOR.has(code) and not head.has_node("OutfitVisor"):
		var at: Array = _VISOR[code]
		var visor := _visor(_triangles(head, head), Vector3(0.0, float(at[0]), float(at[1])), float(at[2]), float(at[3]), float(at[4]), float(at[5]))
		if visor != null:
			head.add_child(visor)
	var badge := actor.find_child("joint_attachMeter", true, false) as Node3D
	var torso := actor.find_child("torso", true, false) as Node3D
	if badge != null and torso != null:
		badge.add_child(_chain(actor, badge, torso))


## The Clerk's giant rubber stamp hangs from his right fist. _GRIP is how that joint is
## turned while he stands, so the stamp hangs upright and swings with his arm.
static func _add_stamp(actor: Node3D) -> void:
	var hand := actor.find_child("joint_Rhold", true, false) as Node3D
	# The defeat clip never moves that joint, so the stamp would hang in the air.
	if hand == null or hand.has_node("OutfitStamp") or actor.name == &"LoseActor":
		return
	var stamp := Node3D.new()
	stamp.name = "OutfitStamp"
	var wood := _paint(Color(0.62, 0.36, 0.16))
	var dark := _paint(Color(0.42, 0.22, 0.09))
	_round_part(stamp, 0.2, 0.2, 0.34, 0.36, wood)
	_round_part(stamp, 0.11, 0.13, 0.62, -0.02, wood)
	_round_part(stamp, 0.24, 0.3, 0.12, -0.36, dark)
	_block_part(stamp, Vector3(1.15, 0.26, 0.62), -0.54, wood)
	_block_part(stamp, Vector3(1.05, 0.1, 0.54), -0.71, _paint(Color(0.2, 0.2, 0.22)))
	_block_part(stamp, Vector3(0.98, 0.05, 0.48), -0.78, _paint(Color(0.86, 0.1, 0.1)))
	hand.add_child(stamp)
	stamp.basis = _GRIP.orthonormalized().transposed().scaled(Vector3.ONE * 1.3)


## The Critic carries a pen as long as his arm, right through his fist.
static func _add_pen(actor: Node3D) -> void:
	var hand := actor.find_child("joint_Rhold", true, false) as Node3D
	var packed := load("res://assets/buildings/boss/critic_pen.glb") as PackedScene
	if hand == null or packed == null or hand.has_node(PEN) or actor.name == &"LoseActor":
		return
	var pen := packed.instantiate() as Node3D
	pen.name = PEN
	hand.add_child(pen)
	pen.basis = Basis.from_scale(Vector3.ONE * 0.5)
	pen.position = PEN_AT
	pen.visible = gripped(hand)


## Some clips never move that joint. It then sits out beside him with nothing holding it.
static func gripped(hand: Node3D) -> bool:
	return hand.basis.x.normalized().x < 0.995


static func _round_part(host: Node3D, top: float, low: float, tall: float, high: float, paint: Material) -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = top
	shape.bottom_radius = low
	shape.height = tall
	shape.radial_segments = 20
	shape.rings = 0
	_solid(host, shape, high, paint)


static func _block_part(host: Node3D, size: Vector3, high: float, paint: Material) -> void:
	var shape := BoxMesh.new()
	shape.size = size
	_solid(host, shape, high, paint)


static func _solid(host: Node3D, shape: PrimitiveMesh, high: float, paint: Material) -> void:
	var piece := MeshInstance3D.new()
	shape.material = paint
	piece.mesh = shape
	piece.position.y = high
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(piece)


## One white glove, on the hand that holds the club still. The two hands are separate
## surfaces on the tall body, and the first is his left.
static func _add_glove(actor: Node3D) -> void:
	var hands := actor.find_child("hands", true, false) as MeshInstance3D
	if hands == null or hands.mesh == null or hands.mesh.get_surface_count() < 2:
		return
	var glove := hands.get_surface_override_material(0) as ShaderMaterial
	if glove != null and glove != hands.get_surface_override_material(1):
		glove.set_shader_parameter("albedo_color", Color(1.0, 1.0, 1.0))


static func _add_rubber_gloves(actor: Node3D, color := RUBBER) -> void:
	var hands := actor.find_child("hands", true, false) as MeshInstance3D
	if hands == null or hands.mesh == null:
		return
	for index: int in hands.mesh.get_surface_count():
		var glove := hands.get_surface_override_material(index) as ShaderMaterial
		if glove != null:
			glove.set_shader_parameter("albedo_color", color)


## On a head joint +Y is forward and +Z is up.
static func _add_goggles(actor: Node3D, code: String) -> void:
	var head := actor.find_child("joint_head", true, false) as Node3D
	if head == null or not _GOGGLES.has(code) or head.has_node("OutfitGoggles"):
		return
	var shape := _triangles(head, head)
	var goggles := Node3D.new()
	goggles.name = "OutfitGoggles"
	head.add_child(goggles)
	for pair: Array in _GOGGLES[code]:
		_goggle_pair(goggles, shape, pair, _STRAP_ENDS.get(code, Vector3.ZERO))


static func _goggle_pair(goggles: Node3D, shape: PackedVector3Array, at: Array, ear: Vector3) -> void:
	var size := float(at[4])
	var gap := float(at[3])
	var the_face := Node3D.new()
	the_face.position = Vector3(float(at[0]), 0.0, float(at[1]))
	the_face.rotation.z = -deg_to_rad(float(at[2]))
	goggles.add_child(the_face)
	var frame := _paint(Color(0.93, 0.66, 0.2))
	var rubber := _paint(Color(0.13, 0.13, 0.16))
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.45, 1.0, 0.75, 0.16)
	var shine := StandardMaterial3D.new()
	shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shine.albedo_color = Color(1.0, 1.0, 1.0, 0.7)
	for side: float in [-1.0, 1.0]:
		var eye := Node3D.new()
		eye.position = Vector3(gap * side, float(at[5]), 0.0)
		the_face.add_child(eye)
		_ring_part(eye, size, size + 0.07, 0.0, frame)
		# A soft cup runs from the frame back to the face.
		var cup := CylinderMesh.new()
		cup.top_radius = size + 0.035
		cup.bottom_radius = size + 0.05
		cup.height = 0.3
		cup.radial_segments = 28
		cup.rings = 0
		cup.cap_top = false
		cup.cap_bottom = false
		_solid(eye, cup, -0.16, rubber)
		var pane := CylinderMesh.new()
		pane.top_radius = size
		pane.bottom_radius = size
		pane.height = 0.01
		pane.radial_segments = 28
		pane.rings = 0
		_solid(eye, pane, 0.0, glass)
		for streak: int in 2:
			var card := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(size * (0.14 if streak == 0 else 0.07), 0.004, size * 0.62)
			box.material = shine
			card.mesh = box
			card.position = Vector3(size * (0.42 - 0.24 * float(streak)), 0.012, size * 0.34)
			card.rotation.y = 0.7
			eye.add_child(card)
		if ear == Vector3.ZERO:
			continue
		# The strap goes from the frame to the ear.
		var from := Vector3(side * (gap + size * 0.95), float(at[5]) - 0.14, float(at[1]))
		var to := Vector3(ear.x * side, ear.y, ear.z)
		var strap := SurfaceTool.new()
		strap.begin(Mesh.PRIMITIVE_TRIANGLES)
		var half := Vector3(0.0, 0.0, 0.085)
		_four(strap, from - half, to - half, to + half, from + half)
		_part(goggles, strap, rubber)
	var bridge := MeshInstance3D.new()
	var bar := BoxMesh.new()
	bar.size = Vector3(maxf(gap * 2.0 - size * 2.0, 0.05), 0.09, 0.1)
	bar.material = frame
	bridge.mesh = bar
	bridge.position = Vector3(0.0, float(at[5]) + 0.03, size * 0.3)
	the_face.add_child(bridge)
	if ear == Vector3.ZERO:
		_strap_round(goggles, the_face, shape, at, rubber)


## The strap goes round the back of the head, from one side of the frame to the other.
static func _strap_round(goggles: Node3D, the_face: Node3D, shape: PackedVector3Array, at: Array, paint: Material) -> void:
	var high := float(at[1])
	var flat := PackedVector2Array()
	for index: int in range(0, shape.size(), 3):
		for edge: int in 3:
			var from := shape[index + edge]
			var to := shape[index + (edge + 1) % 3]
			if (from.z - high) * (to.z - high) < 0.0:
				var met := from.lerp(to, (high - from.z) / (to.z - from.z))
				if met.x > float(at[6]) and met.x < float(at[7]):
					flat.append(Vector2(met.x, met.y))
	if flat.size() < 3:
		return
	var wide := float(at[3]) + float(at[4])
	for side: float in [-1.0, 1.0]:
		var join := the_face.transform * Vector3(wide * side, float(at[5]) - 0.2, 0.0)
		flat.append(Vector2(join.x, join.y))
	var ring := _round_off(Geometry2D.convex_hull(flat))
	var into := the_face.transform.affine_inverse()
	var strap := SurfaceTool.new()
	strap.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := Vector3(0.0, 0.0, 0.07)
	for index: int in ring.size():
		var a := Vector3(ring[index].x, ring[index].y, high)
		var b := Vector3(ring[(index + 1) % ring.size()].x, ring[(index + 1) % ring.size()].y, high)
		var middle := into * ((a + b) * 0.5)
		# Nothing crosses the glass.
		if middle.y > 0.0 and absf(middle.x) < wide * 0.94:
			continue
		_four(strap, a - half, b - half, b + half, a + half)
	_part(goggles, strap, paint)


static func _ring_part(host: Node3D, inner: float, outer: float, high: float, paint: Material) -> void:
	var shape := TorusMesh.new()
	shape.inner_radius = inner
	shape.outer_radius = outer
	shape.rings = 28
	shape.ring_segments = 10
	_solid(host, shape, high, paint)


## A big ring of keys, hooked on the front of his coat. A standing Cog faces along -Z.
static func _add_keys(actor: Node3D) -> void:
	var badge := actor.find_child("joint_attachMeter", true, false) as Node3D
	var torso := actor.find_child("torso", true, false) as Node3D
	if badge == null or torso == null or badge.has_node("OutfitKeys"):
		return
	var front := _triangles(torso, actor)
	var low := Vector3.INF
	var high := -Vector3.INF
	for corner: Vector3 in front:
		low = low.min(corner)
		high = high.max(corner)
	var tall := high.y - low.y
	var from := Vector3((low.x + high.x) * 0.5 + tall * 0.115, low.y + tall * 0.44, low.z - 2.0)
	var best := INF
	for step: int in range(0, front.size(), 3):
		var met: Variant = Geometry3D.ray_intersects_triangle(from, Vector3.BACK, front[step], front[step + 1], front[step + 2])
		if met is Vector3:
			best = minf(best, (met as Vector3).z)
	if best == INF:
		return
	var keys := Node3D.new()
	keys.name = "OutfitKeys"
	badge.add_child(keys)
	keys.transform = _within(badge, actor).affine_inverse() * Transform3D(Basis.from_scale(Vector3.ONE * tall * 0.32), Vector3(from.x, from.y, best - tall * 0.03))
	var steel := _paint(Color(0.72, 0.75, 0.8))
	var ring := Node3D.new()
	ring.rotation.x = PI * 0.5
	ring.position.y = -0.24
	keys.add_child(ring)
	_ring_part(ring, 0.21, 0.27, 0.0, steel)
	var metals: Array[Color] = [GOLD, Color(0.8, 0.83, 0.88), Color(0.78, 0.44, 0.24), GOLD]
	for index: int in metals.size():
		var key := Node3D.new()
		var turn := -0.62 + 0.41 * float(index)
		key.position = Vector3(sin(turn) * 0.24, -0.24 - cos(turn) * 0.24, -0.03 * float(index % 2))
		key.rotation.z = turn * 0.75
		keys.add_child(key)
		var metal := _paint(metals[index])
		var bow := Node3D.new()
		bow.rotation.x = PI * 0.5
		bow.position.y = -0.06
		key.add_child(bow)
		_ring_part(bow, 0.055, 0.125, 0.0, metal)
		_block_part(key, Vector3(0.055, 0.5, 0.05), -0.4, metal)
		for tooth: int in 2:
			var bit := Node3D.new()
			bit.position.x = 0.065
			key.add_child(bit)
			_block_part(bit, Vector3(0.1, 0.055, 0.05), -0.49 - 0.11 * float(tooth), metal)


static func _add_golf_cap(actor: Node3D, code: String) -> void:
	var head := actor.find_child("joint_head", true, false) as Node3D
	if head == null or not _GOLF_CAP.has(code) or head.has_node("OutfitCap"):
		return
	var at: Array = _GOLF_CAP[code]
	head.add_child(_golf_cap(_triangles(head, head), float(at[0]), float(at[1]), float(at[2]), float(at[3]), float(at[4])))


static func _golf_cap(head: PackedVector3Array, high: float, lean: float, puff: float, tall: float, peak: float) -> Node3D:
	var up := Vector3(0.0, -sin(deg_to_rad(lean)), cos(deg_to_rad(lean)))
	var ahead := Vector3(0.0, cos(deg_to_rad(lean)), sin(deg_to_rad(lean)))
	var low := Vector2.INF
	var top := -Vector2.INF
	for index: int in range(0, head.size(), 3):
		for edge: int in 3:
			var from := head[index + edge] - Vector3(0.0, 0.0, high)
			var to := head[index + (edge + 1) % 3] - Vector3(0.0, 0.0, high)
			var one := from.dot(up)
			var two := to.dot(up)
			if one * two < 0.0:
				var met := from.lerp(to, one / (one - two))
				var flat := Vector2(met.x, met.dot(ahead))
				low = low.min(flat)
				top = top.max(flat)
	var middle := (low + top) * 0.5
	var half := (top - low) * 0.5 * 1.1 + Vector2.ONE * 0.03
	var place := func(turn: float, out: float, lift: float) -> Vector3:
		# The crown sags a little toward the peak.
		var spot := middle + Vector2(sin(turn) * half.x, cos(turn) * half.y) * out + Vector2(0.0, lift * 0.18)
		return Vector3(spot.x, 0.0, high) + ahead * spot.y + up * lift
	var crown := SurfaceTool.new()
	crown.begin(Mesh.PRIMITIVE_TRIANGLES)
	var band := SurfaceTool.new()
	band.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side: Array[Vector2] = [Vector2(1.0, 0.16), Vector2(puff, 0.3), Vector2(puff * 1.03, 0.46), Vector2(puff * 0.94, 0.66), Vector2(puff * 0.7, 0.86), Vector2(puff * 0.36, 0.97), Vector2(0.001, 1.0)]
	var wide := maxf(half.x, half.y) * puff
	var turns := 32
	for index: int in turns:
		var a := TAU * float(index) / float(turns)
		var b := TAU * float(index + 1) / float(turns)
		_four(band, place.call(a, 1.02, -0.02), place.call(b, 1.02, -0.02), place.call(b, 1.02, tall * 0.18), place.call(a, 1.02, tall * 0.18))
		for step: int in side.size() - 1:
			var spots: Array[Vector3] = [place.call(a, side[step].x, side[step].y * tall), place.call(b, side[step].x, side[step].y * tall), place.call(b, side[step + 1].x, side[step + 1].y * tall), place.call(a, side[step + 1].x, side[step + 1].y * tall)]
			var facing := (spots[1] - spots[0]).cross(spots[3] - spots[0]).normalized()
			for corner: int in [0, 1, 2, 0, 2, 3]:
				var spot := spots[corner]
				crown.set_normal(facing)
				crown.set_uv(Vector2(0.5 + spot.x / wide * 0.46, clampf(0.5 - (spot.dot(ahead) - middle.y) / wide * 0.3 - (spot - Vector3(0.0, 0.0, high)).dot(up) * 0.25, 0.02, 0.98)))
				crown.add_vertex(spot)
		var reach_a := peak * maxf(cos(a), 0.0)
		var reach_b := peak * maxf(cos(b), 0.0)
		if reach_a > 0.0 or reach_b > 0.0:
			var ends: Array[Vector3] = []
			for pair: Array in [[a, reach_a], [b, reach_b]]:
				var edge: Vector3 = place.call(float(pair[0]), 1.02, 0.03)
				ends.append(edge)
				ends.append(edge + ahead * float(pair[1]) * 1.25 + Vector3(sin(float(pair[0])) * float(pair[1]) * 0.35, 0.0, 0.0) - up * float(pair[1]) * 0.3)
			_four(band, ends[0], ends[2], ends[3], ends[1])
			_four(band, ends[1] - up * 0.05, ends[3] - up * 0.05, ends[3], ends[1])
	var cap := Node3D.new()
	cap.name = "OutfitCap"
	_part(cap, crown, _paint(Color.WHITE, load(_PLAID) as Texture2D))
	_part(cap, band, _paint(Color(0.15, 0.36, 0.25)))
	var knob := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = tall * 0.17
	ball.height = ball.radius * 2.0
	ball.radial_segments = 14
	ball.rings = 7
	ball.material = _paint(Color(0.72, 0.15, 0.14))
	knob.mesh = ball
	knob.position = place.call(0.0, 0.0, tall * 1.08)
	cap.add_child(knob)
	return cap


static func _add_hard_hat(actor: Node3D, code: String) -> void:
	var head := actor.find_child("joint_head", true, false) as Node3D
	if head == null or not _HARD_HAT.has(code) or head.has_node("OutfitHat"):
		return
	var at: Array = _HARD_HAT[code]
	var hat := _hard_hat(_triangles(head, head), float(at[0]), float(at[1]), float(at[2]))
	if hat != null:
		head.add_child(hat)


## A gold coin that faces along its own +Z.
static func coin(size: float) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.name = "Coin"
	var disc := CylinderMesh.new()
	disc.top_radius = size
	disc.bottom_radius = size
	disc.height = size * 0.24
	disc.radial_segments = 18
	disc.rings = 0
	disc.material = _paint(GOLD)
	made.mesh = disc
	made.rotation.x = PI * 0.5
	for side: float in [1.0, -1.0]:
		var the_face := MeshInstance3D.new()
		var card := QuadMesh.new()
		card.size = Vector2.ONE * size * 2.0
		card.material = _paint(Color.WHITE, load(COIN) as Texture2D)
		the_face.mesh = card
		the_face.position.y = size * 0.13 * side
		the_face.rotation = Vector3(-PI * 0.5 * side, 0.0, 0.0)
		made.add_child(the_face)
	var turned := MeshInstance3D.new()
	turned.name = "Coin"
	turned.add_child(made)
	return turned


static func _paint(color: Color, picture: Texture2D = null) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = _SHADE
	paint.set_shader_parameter("albedo_color", color)
	paint.set_shader_parameter("use_albedo_texture", 1.0 if picture != null else 0.0)
	if picture != null:
		paint.set_shader_parameter("albedo_texture", picture)
		paint.set_shader_parameter("cutout", 0.5)
	return paint


static func _triangles(node: Node3D, space: Node3D) -> PackedVector3Array:
	var found := PackedVector3Array()
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for item: Node in meshes:
		var piece := item as MeshInstance3D
		if piece.mesh == null:
			continue
		var into := _within(piece, space)
		for corner: Vector3 in piece.mesh.get_faces():
			found.append(into * corner)
	return found


## Where a node is, seen from another. Neither has to be in the scene yet.
static func _within(node: Node3D, space: Node3D) -> Transform3D:
	return _stack(space).affine_inverse() * _stack(node)


static func _stack(node: Node3D) -> Transform3D:
	var total := Transform3D.IDENTITY
	var step: Node = node
	while step is Node3D:
		total = (step as Node3D).transform * total
		step = step.get_parent()
	return total


## On a head joint +Y is forward and +Z is up.
static func _visor(head: PackedVector3Array, at: Vector3, lean: float, brim: float, dip: float, stop: float) -> Node3D:
	var up := Vector3(0.0, -sin(deg_to_rad(lean)), cos(deg_to_rad(lean)))
	var ahead := Vector3(0.0, cos(deg_to_rad(lean)), sin(deg_to_rad(lean)))
	var flat := PackedVector2Array()
	for index: int in range(0, head.size(), 3):
		for edge: int in 3:
			var from := head[index + edge]
			var to := head[index + (edge + 1) % 3]
			var above := (from - at).dot(up)
			var below := (to - at).dot(up)
			if above * below < 0.0:
				var met := from.lerp(to, above / (above - below)) - at
				flat.append(Vector2(met.x, minf(met.dot(ahead), stop)))
	if flat.size() < 3:
		return null
	var ring := _round_off(Geometry2D.convex_hull(flat))
	var middle := Vector2.ZERO
	for spot: Vector2 in ring:
		middle += spot / float(ring.size())
	var wide := 0.0
	for spot: Vector2 in ring:
		wide = maxf(wide, absf(spot.x - middle.x))
	var tall := clampf(wide * 0.2, 0.07, 0.16)
	var place := func(spot: Vector2, high: float) -> Vector3:
		return at + Vector3(spot.x, 0.0, 0.0) + ahead * spot.y + up * high
	var band := SurfaceTool.new()
	band.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shade := SurfaceTool.new()
	shade.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edge_trim := SurfaceTool.new()
	edge_trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in ring.size():
		var a := ring[index]
		var b := ring[(index + 1) % ring.size()]
		var inner_a := a + (middle - a) * 0.12
		var inner_b := b + (middle - b) * 0.12
		_four(band, place.call(a, -tall * 0.5), place.call(b, -tall * 0.5), place.call(b, tall * 0.5), place.call(a, tall * 0.5))
		_four(band, place.call(a, tall * 0.5), place.call(b, tall * 0.5), place.call(inner_b, tall * 0.5), place.call(inner_a, tall * 0.5))
		var reach_a := _reach(a - middle, brim)
		var reach_b := _reach(b - middle, brim)
		if reach_a <= 0.0 and reach_b <= 0.0:
			continue
		var out_a := a + _out(a - middle) * reach_a
		var out_b := b + _out(b - middle) * reach_b
		var low_a := -tall * 0.3 - reach_a * dip
		var low_b := -tall * 0.3 - reach_b * dip
		_four(shade, place.call(a, -tall * 0.3), place.call(b, -tall * 0.3), place.call(out_b, low_b), place.call(out_a, low_a))
		_four(edge_trim, place.call(out_a, low_a - 0.02), place.call(out_b, low_b - 0.02), place.call(out_b, low_b + 0.025), place.call(out_a, low_a + 0.025))
	var hat := Node3D.new()
	hat.name = "OutfitVisor"
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.albedo_color = Color(0.1, 0.78, 0.3, 0.72)
	_part(hat, band, _paint(Color(0.1, 0.1, 0.12)))
	_part(hat, shade, glass)
	_part(hat, edge_trim, _paint(Color(0.05, 0.42, 0.16)))
	return hat


## The rim goes round everything above it, and the crown is as tall as the head needs.
static func _hard_hat(head: PackedVector3Array, high: float, lean: float, peak: float) -> Node3D:
	var up := Vector3(0.0, -sin(deg_to_rad(lean)), cos(deg_to_rad(lean)))
	var ahead := Vector3(0.0, cos(deg_to_rad(lean)), sin(deg_to_rad(lean)))
	var at := Vector3(0.0, 0.0, high)
	var flat := PackedVector2Array()
	var above: Array[Vector3] = []
	for index: int in range(0, head.size(), 3):
		for edge: int in 3:
			var from := head[index + edge] - at
			var to := head[index + (edge + 1) % 3] - at
			var one := from.dot(up)
			var two := to.dot(up)
			if one > 0.0:
				above.append(Vector3(from.x, from.dot(ahead), one))
				flat.append(Vector2(from.x, from.dot(ahead)))
			if one * two < 0.0:
				var met := from.lerp(to, one / (one - two))
				flat.append(Vector2(met.x, met.dot(ahead)))
	if flat.size() < 3:
		return null
	var ring := _round_off(Geometry2D.convex_hull(flat))
	var middle := Vector2.ZERO
	for spot: Vector2 in ring:
		middle += spot / float(ring.size())
	var wide := 0.0
	for index: int in ring.size():
		ring[index] = middle + (ring[index] - middle) * 1.06
		wide = maxf(wide, absf(ring[index].x - middle.x))
	var tall := wide * 0.75
	for spot: Vector3 in above:
		var way := Vector2(spot.x, spot.y) - middle
		var room := 0.001
		for corner: Vector2 in ring:
			if way.length() > 0.001 and absf(corner.angle_to_point(middle) - (middle + way).angle_to_point(middle)) < 0.09:
				room = maxf(room, (corner - middle).length())
		var part := clampf(way.length() / room, 0.0, 0.95) if room > 0.01 else 0.0
		tall = maxf(tall, spot.z / pow(1.0 - pow(part, 3.0), 1.0 / 3.0) + 0.04)
	var place := func(spot: Vector2, lift: float) -> Vector3:
		return at + Vector3(spot.x, 0.0, 0.0) + ahead * spot.y + up * lift
	var shell := SurfaceTool.new()
	shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	var under := SurfaceTool.new()
	under.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 8
	for index: int in ring.size():
		var a := ring[index] - middle
		var b := ring[(index + 1) % ring.size()] - middle
		for step: int in steps:
			var low := _dome(float(step) / float(steps))
			var top := _dome(float(step + 1) / float(steps))
			_four(shell, place.call(middle + a * low.x, tall * low.y), place.call(middle + b * low.x, tall * low.y), place.call(middle + b * top.x, tall * top.y), place.call(middle + a * top.x, tall * top.y))
		var lip := wide * 0.13
		var out_a := middle + a + _out_flat(a) * (lip + _reach(a, peak))
		var out_b := middle + b + _out_flat(b) * (lip + _reach(b, peak))
		var drop_a := -_reach(a, peak) * 0.28 - 0.02
		var drop_b := -_reach(b, peak) * 0.28 - 0.02
		_four(shell, place.call(out_a, drop_a), place.call(out_b, drop_b), place.call(middle + b * 0.98, 0.05), place.call(middle + a * 0.98, 0.05))
		_four(shell, place.call(out_a, drop_a - 0.05), place.call(out_b, drop_b - 0.05), place.call(out_b, drop_b), place.call(out_a, drop_a))
		_four(under, place.call(middle + a * 0.98, -0.02), place.call(middle + b * 0.98, -0.02), place.call(out_b, drop_b - 0.05), place.call(out_a, drop_a - 0.05))
	# Three ribs run over the top from front to back.
	for side: int in [-1, 0, 1]:
		var across := wide * 0.3 * float(side)
		var thick := wide * (0.075 if side == 0 else 0.05)
		var line: Array[Vector3] = []
		for step: int in 17:
			var way := float(step) / 16.0 * 2.0 - 1.0
			var long := _far(ring, middle, Vector2(0.0, 1.0 if way >= 0.0 else -1.0))
			var spot := Vector2(across, long * 0.9 * way)
			var full := _far(ring, middle, spot) if spot.length() > 0.001 else 1.0
			var part := clampf(spot.length() / full, 0.0, 0.99)
			line.append(Vector3(spot.x, spot.y, tall * pow(1.0 - pow(part, 3.0), 1.0 / 3.0)))
		for step: int in line.size() - 1:
			var p := line[step]
			var q := line[step + 1]
			var rise := wide * 0.07
			var spots: Array[Vector3] = []
			for end: Vector3 in [p, q]:
				for shift: Vector2 in [Vector2(-thick, -0.02), Vector2(-thick * 0.7, rise), Vector2(thick * 0.7, rise), Vector2(thick, -0.02)]:
					spots.append(place.call(middle + Vector2(end.x + shift.x, end.y), end.z + shift.y))
			for edge: int in 3:
				_four(shell, spots[edge], spots[edge + 4], spots[edge + 5], spots[edge + 1])
	var hat := Node3D.new()
	hat.name = "OutfitHat"
	var yellow := StandardMaterial3D.new()
	yellow.albedo_color = HAT_YELLOW
	yellow.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Cogs carry their shading in their paint, so the hat does too.
	yellow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	yellow.vertex_color_use_as_albedo = true
	_part(hat, shell, yellow)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.5, 0.36, 0.03)
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	_part(hat, under, dark)
	return hat


## How far out and how high the crown is, from its rim to its top.
static func _dome(along: float) -> Vector2:
	var turn := along * PI * 0.5
	return Vector2(pow(cos(turn), 2.0 / 3.0), pow(sin(turn), 2.0 / 3.0))


static func _out_flat(way: Vector2) -> Vector2:
	return way.normalized() if way.y < 0.0 else _out(way)


static func _far(ring: PackedVector2Array, middle: Vector2, way: Vector2) -> float:
	var best := 0.001
	var close := INF
	for corner: Vector2 in ring:
		var off := absf((corner - middle).angle_to(way))
		if off < close:
			close = off
			best = (corner - middle).length()
	return best


## A little bigger than the head, with the corners taken off.
static func _round_off(hull: PackedVector2Array) -> PackedVector2Array:
	var middle := Vector2.ZERO
	for spot: Vector2 in hull:
		middle += spot / float(hull.size())
	var ring := PackedVector2Array()
	for step: int in 40:
		var way := Vector2.from_angle(TAU * float(step) / 40.0)
		var far := 0.0
		for index: int in hull.size() - 1:
			var met: Variant = Geometry2D.segment_intersects_segment(middle, middle + way * 20.0, hull[index], hull[index + 1])
			if met is Vector2:
				far = maxf(far, middle.distance_to(met))
		ring.append(middle + way * (far + 0.035))
	return ring


static func _out(way: Vector2) -> Vector2:
	return (way.normalized() + Vector2(0.0, 0.8)).normalized()


## The brim is longest in front and gone by the temples.
static func _reach(way: Vector2, brim: float) -> float:
	var off := absf(way.angle_to(Vector2(0.0, 1.0))) / deg_to_rad(82.0)
	return brim * sqrt(1.0 - off * off) if off < 1.0 else 0.0


static func _four(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var facing := (b - a).cross(d - a).normalized()
	var shade := clampf(0.82 + facing.y * 0.18 + facing.x * 0.08, 0.6, 1.0)
	tool.set_color(Color(shade, shade, shade))
	for corner: Vector3 in [a, b, c, a, c, d]:
		tool.set_normal(facing)
		tool.add_vertex(corner)


static func _part(host: Node3D, tool: SurfaceTool, paint: Material) -> void:
	var piece := MeshInstance3D.new()
	piece.mesh = tool.commit()
	piece.material_override = paint
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(piece)


## Coins from shoulder to shoulder, each laid on the front of the suit. The big one
## hangs in the middle. A standing Cog faces along -Z.
static func _chain(actor: Node3D, badge: Node3D, torso: Node3D) -> Node3D:
	var chain := Node3D.new()
	chain.name = "OutfitChain"
	var front := _triangles(torso, actor)
	var low := Vector3.INF
	var high := -Vector3.INF
	for corner: Vector3 in front:
		low = low.min(corner)
		high = high.max(corner)
	var tall := high.y - low.y
	var wide := tall * 0.3
	var size := tall * 0.052
	var into := _within(badge, actor).affine_inverse()
	for index: int in _COINS:
		var along := float(index) / float(_COINS - 1) * 2.0 - 1.0
		var big := index == _COINS / 2
		var from := Vector3((low.x + high.x) * 0.5 + along * wide, high.y - tall * (0.16 + 0.34 * (1.0 - along * along)) - (size if big else 0.0), low.z - 2.0)
		var best := INF
		var facing := Vector3.FORWARD
		for step: int in range(0, front.size(), 3):
			var met: Variant = Geometry3D.ray_intersects_triangle(from, Vector3.BACK, front[step], front[step + 1], front[step + 2])
			if met is Vector3 and (met as Vector3).z < best:
				best = (met as Vector3).z
				facing = (front[step + 1] - front[step]).cross(front[step + 2] - front[step]).normalized()
		if best == INF:
			continue
		if facing.z > 0.0:
			facing = -facing
		facing = (facing + Vector3.FORWARD).normalized()
		var piece := coin(size * (2.0 if big else 1.0))
		piece.transform = into * Transform3D(Basis.looking_at(-facing, Vector3.UP), Vector3(from.x, from.y, best) + facing * size * 0.35)
		chain.add_child(piece)
	return chain
