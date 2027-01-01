extends Node

## DistributedFishingSpot for the local toon. Walk onto a shore spot, hold Cast,
## and drag down. The bob flies until it reaches the pond, then a moving target
## within 2.5 pulls the line. The saved rod picks the pole, the bait, and the catch.

signal finished

const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _LEVELS := preload("res://scenes/activities/activity_levels.gd")
const _TANK := preload("res://scenes/fishing/fish_tank.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _ROLL := preload("res://scenes/fishing/fish_roll.gd")
const _BINGO := preload("res://scenes/fishing/fish_bingo.gd")
const _RIPPLE_ART := preload("res://assets/props/fishing_ripples.png")
const _RIPPLE_COLS := 6
const _RIPPLE_ROWS := 4
const _RIPPLE_FRAMES := 24
const _DOCK := preload("res://scenes/fishing/fishing_dock.gd")
const _CATCH := preload("res://scenes/fishing/catch_card.gd")
const _CARD := preload("res://scenes/fishing/fishing_card.gd")
## How long a player has for each cast before they have to leave the pier.
const _CAST_TIME := 45.0
const _HIT := 2.5
## Fish this close to where the bob lands swim over to it.
const _SEEN := 6.0
const _POLES: PackedStringArray = [
	"res://assets/props/fishing_pole.glb",
	"res://assets/props/fishing_pole_bamboo.glb",
	"res://assets/props/fishing_pole_wood.glb",
	"res://assets/props/fishing_pole_steel.glb",
	"res://assets/props/fishing_pole_gold.glb",
]
const _BROKE := "You do not have any more jellybeans for bait! Ride the trolley or sell fish to the Pet Shop Clerks to earn more jellybeans."
const _FULL := "Your fish bucket is full. Go sell your fish to the Pet Shop Clerk and come back."
const _MISSED := "You didn't catch anything!"

var _rod := 0
var _actor: ToonActor
var _camera: Camera3D
var _spot: Node3D
var _from := Vector3.ZERO
var _from_heading := 0.0
var _stand := Vector3.ZERO
var _base_heading := 0.0
var _aim_heading := 0.0
var _water := 0.0
var _surface := 0.0
var _zone := 0
var _started := false
var _done := false
var _state := ""
var _time := 0.0
var _poled := false
var _pole_time := 0.0
var _power := 0.0
var _angle := 0.0
var _press := Vector2.ZERO
var _flight := 0.0
var _bite := 0.0
var _check := 1.0
var _bob_at := Vector3.ZERO
var _timer_left := _CAST_TIME
var _gui_up := false
var _modal_leave := false
var _posing := false
var _long_dur := 0.0
var _cast_from := 0.0
var _cast_clock := 0.0
var _queue: PackedStringArray = PackedStringArray()
var _queue_at := 0
const _LIQUIDS := preload("res://scenes/liquids/liquids.gd")
const _LOW_ENOUGH := 6.0
const _VIEWS: Array[Vector3] = [Vector3(18.0, 24.0, 43.0), Vector3(15.0, 21.0, 43.0), Vector3(12.0, 18.0, 43.0), Vector3(12.0, 15.0, 38.0)]

var _cam_from := Vector3.ZERO
var _cam_at := Vector3.ZERO
var _cam_look := Vector3.ZERO
var _pole: Node3D
var _bob: Node3D
var _ripples: MeshInstance3D
var _ripple_time := -1.0
var _line: MeshInstance3D
var _line_mesh: CylinderMesh
var _layer: CanvasLayer
var _bingo: Node
var _dock: _DOCK
var _cast_button: Control
var _exit_button: Control
var _help_button: Control
var _modal: _CARD
var _reward: _CATCH


func open(actor: ToonActor, camera: Camera3D, spot: Node3D, feet: Vector3, heading: float) -> void:
	_actor = actor
	_camera = camera
	_spot = spot
	_from = feet
	_from_heading = heading
	_stand = spot.global_position
	_base_heading = float(spot.get_meta("heading"))
	_aim_heading = _base_heading
	_water = float(spot.get_meta("water"))
	_zone = int(spot.get_meta("zone"))
	if is_inside_tree():
		_begin()


func _ready() -> void:
	_build()
	if _actor != null:
		_begin()


func _begin() -> void:
	if _started or _actor == null or _spot == null:
		return
	_started = true
	_rod = _TANK.rod()
	if _bingo != null:
		_bingo.call("open", _zone)
	_surface = _surface_y()
	_long_dur = _actor.action_length("castlong") / 4.0
	_state = "approach"
	_time = 0.0
	if _camera != null:
		_cam_from = _camera.global_position
		var forward := _forward(_base_heading)
		var place := camera_place(_camera, _stand, forward, _surface)
		_cam_at = _stand - forward * place.x + Vector3(0.0, place.y, 0.0)
		_cam_look = _cam_at + forward * 10.0 + Vector3(0.0, -10.0 * tan(deg_to_rad(place.z)), 0.0)
	_play("run", true)


func _process(delta: float) -> void:
	if _done or _actor == null or not is_instance_valid(_actor):
		return
	_time += delta
	if _gui_up:
		_timer_left = maxf(_timer_left - delta, 0.0)
		_dock.show_time(_timer_left, _CAST_TIME)
		# A cast that is already in the air gets to land first.
		if _timer_left <= 0.0 and _state != "cast" and _state != "flight":
			_begin_leave()
	_tick_ripples(delta)
	if _state == "approach":
		_approach(delta)
	elif _state == "aim":
		_drag()
	elif _state == "cast":
		_cast_wind(delta)
	elif _state == "flight":
		_fly(delta)
	elif _state == "bite":
		_bobbing(delta)
	elif _state == "reward":
		_reel()
	elif _state == "leave":
		_leaving(delta)
	if _posing:
		_share()
		return
	_actor.set_locomotion(0.0, false, false, delta)
	_share()


func _approach(delta: float) -> void:
	var walk := clampf(_time / 1.0, 0.0, 1.0)
	_stand_at(_from.lerp(_stand, walk))
	var heading := rad_to_deg(lerp_angle(deg_to_rad(_from_heading), deg_to_rad(_base_heading), walk))
	_aim(heading)
	var glide := clampf(_time / 1.5, 0.0, 1.0)
	_glide_camera(glide * glide * (3.0 - 2.0 * glide))
	if _time >= 1.0 and not _poled:
		_poled = true
		_pole_time = 0.0
		_attach_pole()
		_play("pole", false)
	if not _poled:
		return
	_pole_time += delta
	if _pole != null:
		_pole.scale = Vector3.ONE * lerpf(0.01, 1.0, clampf(_pole_time / 0.5, 0.0, 1.0))
	if _actor.action_length("pole") <= 0.0 or _actor.gesture_finished():
		_state = "wait"
		_play("pole-neutral", true)
		_show_gui()


func _drag() -> void:
	var mouse := _mouse()
	var delta_x := mouse.x - _press.x
	var delta_y := mouse.y - _press.y
	if delta_y >= 0.0:
		if _power <= 0.0:
			_angle = 0.0
			_dock.aim(0.0)
		return
	var dist := sqrt(delta_x * delta_x + delta_y * delta_y)
	var pulled := dist / 0.5
	_power = clampf(absf(pulled), 0.0, 1.0)
	_angle = rad_to_deg(atan(delta_x / delta_y))
	if _power < 0.25:
		_angle = _angle * pow(_power * 4.0, 3.0)
	var clamped := absf(_angle) > 50.0
	_angle = clampf(_angle, -50.0, 50.0)
	# angleNP.setH(-angle). Dragging right is a negative angle and a turn to the right.
	_aim_heading = _base_heading - _angle
	_aim(_aim_heading)
	_dock.aim(_power, _angle, clamped)
	if _long_dur > 0.0:
		_posing = true
		_actor.pose_action("castlong", (0.2 + _power * 0.7) * 4.0)


func _cast_wind(delta: float) -> void:
	_cast_clock += delta
	var wait := 1.2 - _cast_from
	if _long_dur > 0.0:
		_posing = true
		_actor.pose_action("castlong", minf(_cast_from + _cast_clock, _long_dur) * 4.0)
	if _cast_clock < wait:
		return
	_posing = false
	_actor.end_action("castlong")
	_actor.end_action("cast")
	_play("cast", false)
	_flight = 0.0
	_state = "flight"
	_show_bob()


func _fly(delta: float) -> void:
	_flight += delta
	var speed := _power * 25.0
	var pitch := deg_to_rad(_power * 30.0)
	var along := speed * cos(pitch) * _flight
	var rise := speed * sin(pitch) * _flight - 16.1 * _flight * _flight
	var pos := _stand + _forward(_aim_heading) * (3.0 + along) + Vector3(0.0, 8.5 + rise, 0.0)
	_bob.global_position = pos
	_draw_line()
	if pos.y <= _surface:
		_bob_at = Vector3(pos.x, _surface, pos.z)
		_bob.global_position = _bob_at
		_bite = 0.0
		_check = 1.0
		_state = "bite"
		_splash(_bob_at)
		_play_ripples(_bob_at)
		_lure_fish()
		_play("fish-neutral", true)


func _bobbing(delta: float) -> void:
	_bite += delta
	_bob_at.y = _surface + sin(_bite * 1.8) * 0.08
	_bob.global_position = _bob_at
	_draw_line()
	_check -= delta
	if _check > 0.0:
		return
	_check = 0.5
	if _over_target():
		_catch()


func _reel() -> void:
	_draw_line()
	if _queue_at >= _queue.size():
		return
	if not _actor.gesture_finished():
		return
	_queue_at += 1
	if _queue_at == 1:
		_hide_bob()
	if _queue_at >= _queue.size():
		_play("pole-neutral", true)
		return
	_play(_queue[_queue_at], false)


func _leaving(_delta: float) -> void:
	if _pole != null:
		var shrink := clampf(_time / 0.5, 0.0, 1.0)
		_pole.scale = Vector3.ONE * lerpf(1.0, 0.01, shrink)
	if _actor.action_length("fish-end") <= 0.0 or _actor.gesture_finished():
		_finish()


func _input(event: InputEvent) -> void:
	if _done or _cast_button == null:
		return
	if not (event is InputEventMouseButton):
		return
	var mouse := event as InputEventMouseButton
	if mouse.button_index != MOUSE_BUTTON_LEFT and mouse.button_index != MOUSE_BUTTON_RIGHT:
		return
	if mouse.pressed:
		# waiting, the throw, the bob in the water, and the catch dialog can all start another cast.
		var casting := _state == "wait" or _state == "cast" or _state == "flight" or _state == "bite" or _state == "reward"
		if casting and _cast_button.get_global_rect().has_point(mouse.position):
			_reward.put_away()
			_press_cast()
			get_viewport().set_input_as_handled()
	elif _state == "aim":
		_release_cast()
		get_viewport().set_input_as_handled()


func _press_cast() -> void:
	_reward.put_away()
	_modal.visible = false
	# A second press pulls the line in and starts the aim over.
	_hide_bob()
	if _TANK.count() >= _TANK.max_count():
		_show_modal(_FULL)
		return
	if _BEANS.spendable() < _ROLL.cast_cost(_rod):
		_show_modal(_BROKE)
		return
	_state = "aim"
	_power = 0.0
	_angle = 0.0
	_press = _mouse()
	_dock.aim(0.0)
	_play("pole-neutral", true)


func _release_cast() -> void:
	_posing = false
	_actor.end_action("castlong")
	_dock.rest()
	if _power <= 0.0 and _TANK.collected() == 0:
		_state = "wait"
		_show_lesson(true)
		_play("pole-neutral", true)
		return
	if not _BEANS.take_beans(_ROLL.cast_cost(_rod)):
		_state = "wait"
		_show_modal(_BROKE)
		_play("pole-neutral", true)
		return
	_refresh_jar()
	_timer_left = _CAST_TIME
	_cast_from = 0.7 + (1.0 - _power) * 0.3
	_cast_clock = 0.0
	_aim_heading = _base_heading - _angle
	_aim(_aim_heading)
	_state = "cast"


func _catch() -> void:
	_modal.visible = false
	# A fish caught at the very end still gets looked at.
	_timer_left = maxf(_timer_left, 5.0)
	var caught: Dictionary = _ROLL.roll(_zone, _rod)
	var code := int(caught["code"])
	var genus := -1
	var species := 99
	if code == 2:
		genus = int(caught["genus"])
		species = int(caught["species"])
		var tasks := ToonTasks.live()
		var items: PackedStringArray = []
		if tasks != null:
			items = tasks.note_fish(_zone, genus, species)
		(load("res://scenes/achievements/achievements.gd") as GDScript).call("note", "caught")
		var weight := int(caught["weight"])
		var kind := _TANK.catch_code(genus, species, weight)
		if _TANK.add_fish(genus, species, weight):
			var news := "New Species!" if kind == 9 else ("New Record!" if kind == 10 else "")
			_reward.show_fish(genus, _TANK.species_name(genus, species), _TANK.weight_line(weight), _TANK.bean_value(genus, species, weight), news)
			_learn(_LEVELS.fish_lines(_TANK.rarity(genus, species), kind))
			_reward.show_item(items)
		elif items.is_empty():
			_reward.show_words("Bucket Full!", _FULL)
		else:
			_reward.show_item_only(items)
	elif code == 3:
		var beans := int(caught["beans"]) * int(_HOLIDAYS.bean_scale("fish"))
		beans = _BEANS.earn(beans)
		_refresh_jar()
		_reward.show_beans(beans)
	elif code == 4:
		_reward.show_boot()
		(load("res://scenes/achievements/achievements.gd") as GDScript).call("note", "boot")
	else:
		_reward.show_words("Nothing Bit!", _MISSED)
	_dock.show_fish(_TANK.count(), _TANK.max_count())
	if _bingo != null and (code == 2 or code == 4):
		_bingo.call("note_catch", genus, species)
	_state = "reward"
	_queue = PackedStringArray(["reel", "reel-neutral", "fish-again"])
	_queue_at = 0
	_play("reel", false)


## The card says what the catch was worth. A new level gets a card of its own.
func _learn(lines: Array) -> void:
	var gained := _LEVELS.earn(_LEVELS.FISHING, lines, false)
	_reward.show_experience(int(gained.get("gained", 0)))


func _show_gui() -> void:
	_gui_up = true
	_timer_left = _CAST_TIME
	_layer.visible = true
	_refresh_jar()
	_dock.show_fish(_TANK.count(), _TANK.max_count())
	_dock.show_time(_timer_left, _CAST_TIME)
	_layout()
	if _TANK.collected() == 0 and _TANK.count() == 0:
		_show_lesson(false)


## The only messages that end the turn: nowhere to put a fish, or nothing to bait with.
func _show_modal(message: String) -> void:
	_modal_leave = true
	_modal.tell("Bucket Full!" if message == _FULL else "Out of Jellybeans!", message, message == _FULL)
	_state = "modal"


func _show_lesson(again: bool) -> void:
	_modal_leave = false
	_modal.teach(_rod, again)
	_state = "modal"


## The lesson again, at any time. A line in the water stays there, and the clock keeps going.
func _help_pressed() -> void:
	if _state == "modal" or _state == "leave" or _state == "aim":
		return
	if _modal.visible:
		_modal.visible = false
		return
	_close_reward()
	_modal_leave = false
	_modal.teach(_rod, false)


func _close_modal() -> void:
	_modal.visible = false
	if _state != "modal":
		return
	if _modal_leave:
		_begin_leave()
		return
	# Reading the lesson does not use up the time to cast.
	_timer_left = _CAST_TIME
	_state = "wait"
	_play("pole-neutral", true)


func _bingo_paid(amount: int) -> void:
	_BEANS.earn(amount)
	_refresh_jar()


func _close_reward() -> void:
	_reward.put_away()
	if _state == "reward":
		_state = "wait"
		_play("pole-neutral", true)


func _begin_leave() -> void:
	if _state == "leave":
		return
	_reward.put_away()
	_modal.visible = false
	_layer.visible = false
	_gui_up = false
	_hide_bob()
	_posing = false
	_time = 0.0
	_state = "leave"
	_play("fish-end", false)


func _finish() -> void:
	if _done:
		return
	_done = true
	if _actor != null and is_instance_valid(_actor):
		if _actor.has_meta("fish_anim"):
			_actor.remove_meta("fish_anim")
		_actor.end_action("cast")
		_actor.end_action("castlong")
		_actor.clear_gesture()
	if _pole != null and is_instance_valid(_pole):
		_pole.queue_free()
	if _bob != null and is_instance_valid(_bob):
		_bob.queue_free()
	if _line != null and is_instance_valid(_line):
		_line.queue_free()
	if _ripples != null and is_instance_valid(_ripples):
		_ripples.queue_free()
	finished.emit()
	queue_free()


func _attach_pole() -> void:
	_pole = Node3D.new()
	_pole.name = "FishingPole"
	var packed := load(_POLES[_rod]) as PackedScene
	if packed == null:
		packed = load(_POLES[0]) as PackedScene
	if packed != null:
		_pole.add_child(packed.instantiate())
	else:
		var stick := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.03
		mesh.bottom_radius = 0.05
		mesh.height = 3.2
		stick.mesh = mesh
		stick.position = Vector3(0.0, 1.6, 0.0)
		_pole.add_child(stick)
	var hand := _actor.find_child("def_joint_right_hold", true, false) as Node3D
	if hand == null:
		_actor.add_child(_pole)
	else:
		hand.add_child(_pole)
	_pole.scale = Vector3.ONE * 0.01


func _show_bob() -> void:
	if _bob == null:
		_bob = Node3D.new()
		_bob.name = "FishingBob"
		var packed := load("res://assets/props/fishing_bob.glb") as PackedScene
		if packed != null:
			var model := packed.instantiate()
			_bob.add_child(model)
			_bob.scale = Vector3.ONE * 1.5
		else:
			var mesh_node := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = 0.16
			sphere.height = 0.32
			mesh_node.mesh = sphere
			_bob.add_child(mesh_node)
		_world().add_child(_bob)
		_line = MeshInstance3D.new()
		_line_mesh = CylinderMesh.new()
		_line_mesh.top_radius = 0.015
		_line_mesh.bottom_radius = 0.015
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = Color(1, 1, 1, 0.4)
		_line.material_override = material
		_line.mesh = _line_mesh
		_world().add_child(_line)
		_ripples = MeshInstance3D.new()
		var card := QuadMesh.new()
		# The shore lives in the pond's Z-up space. A Y-facing card stands
		# up behind the bob, so the ring lies flat the way the model does.
		card.orientation = PlaneMesh.FACE_Z
		card.size = Vector2(4.0, 4.0)
		_ripples.mesh = card
		var ring := StandardMaterial3D.new()
		ring.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ring.albedo_texture = _RIPPLE_ART
		ring.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		ring.cull_mode = BaseMaterial3D.CULL_DISABLED
		ring.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		ring.render_priority = 1
		ring.uv1_scale = Vector3(1.0 / _RIPPLE_COLS, 1.0 / _RIPPLE_ROWS, 1.0)
		_ripples.material_override = ring
		_ripples.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ripples.visible = false
		_world().add_child(_ripples)
	_bob.visible = true
	_line.visible = true


func _hide_bob() -> void:
	if _bob != null:
		_bob.visible = false
	if _line != null:
		_line.visible = false
	_show_ripples(false)


func _show_ripples(show: bool) -> void:
	if not show:
		_ripple_time = -1.0
	if _ripples != null:
		_ripples.visible = show


func _play_ripples(at: Vector3) -> void:
	if _ripples == null:
		return
	_ripples.global_position = Vector3(at.x, _surface + 0.025, at.z)
	_ripples.scale = Vector3.ONE
	_ripple_time = 0.0
	_ripples.visible = true
	var material := _ripples.material_override as StandardMaterial3D
	if material != null:
		material.uv1_offset = Vector3.ZERO


func _tick_ripples(delta: float) -> void:
	if _ripples == null or _ripple_time < 0.0:
		return
	_ripple_time += delta
	var frame := int(_ripple_time * 24.0)
	if frame >= _RIPPLE_FRAMES:
		_show_ripples(false)
		return
	var material := _ripples.material_override as StandardMaterial3D
	if material == null:
		return
	material.uv1_offset = Vector3(
		float(frame % _RIPPLE_COLS) / float(_RIPPLE_COLS),
		float(frame / _RIPPLE_COLS) / float(_RIPPLE_ROWS),
		0.0
	)


func _draw_line() -> void:
	if _line == null or _bob == null or not _bob.visible:
		return
	var start := _line_from()
	var stop := _bob.global_position
	var delta := stop - start
	var length := delta.length()
	if length < 0.05:
		_line.visible = false
		return
	_line.visible = true
	_line_mesh.height = length
	var axis := delta / length
	var side := axis.cross(Vector3.UP)
	if side.length() < 0.001:
		side = Vector3.RIGHT
	side = side.normalized()
	var normal := side.cross(axis).normalized()
	_line.global_transform = Transform3D(Basis(side, axis, normal), (start + stop) * 0.5)


func _line_from() -> Vector3:
	if _pole != null:
		var tip := _pole.find_child("*attach*", true, false) as Node3D
		if tip != null:
			return tip.global_position
	var hand := _actor.find_child("def_joint_right_hold", true, false) as Node3D
	if hand != null:
		return hand.global_position
	return _stand + Vector3(0.0, 2.5, 0.0)


func _splash(at: Vector3) -> void:
	var paths: PackedStringArray = PackedStringArray([
		"res://assets/audio/sfx/TT_splash1.ogg",
		"res://assets/audio/sfx/TT_splash2.ogg",
	])
	var stream := load(paths[randi() % paths.size()]) as AudioStream
	if stream == null:
		return
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = linear_to_db(0.8)
	player.position = at
	_world().add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


## Only the nearest fish come, so one throw does not empty the rest of the pond.
func _lure_fish() -> void:
	if _LIQUIDS.pool_at(Vector3(_bob_at.x, _surface - 0.5, _bob_at.z)).is_empty():
		return
	var spots: Node = null
	var here: Node = _spot
	while here != null and spots == null:
		spots = here.find_child("FishingSpots", true, false)
		here = here.get_parent()
	if spots == null:
		return
	var nearest: Node3D = null
	var gap := _SEEN
	for child: Node in spots.get_children():
		var target := child as Node3D
		if target != null and target.global_position.distance_to(_bob_at) < gap:
			gap = target.global_position.distance_to(_bob_at)
			nearest = target
	if nearest != null and nearest.has_method("lure"):
		nearest.call("lure", _bob_at)


func _over_target() -> bool:
	var here: Node = _spot
	while here != null:
		var spots := here.find_child("FishingSpots", true, false) as Node
		if spots != null:
			for child in spots.get_children():
				var target := child as Node3D
				if target != null and target.global_position.distance_to(_bob_at) < _HIT:
					return true
			return false
		here = here.get_parent()
	return false


func _surface_y() -> float:
	var here: Node = _spot
	while here != null:
		var spots := here.find_child("FishingSpots", true, false) as Node
		if spots != null:
			for child in spots.get_children():
				var target := child as Node3D
				if target != null:
					return target.global_position.y
		here = here.get_parent()
	return _water


func _world() -> Node:
	return _spot.get_parent()


func _share() -> void:
	if _actor == null or not is_instance_valid(_actor):
		return
	var anim := "pole-neutral"
	var pose := -1.0
	if _state == "approach":
		anim = "pole" if _poled else "run"
	elif _state == "aim" or _state == "cast":
		anim = "castlong"
		var along := (0.2 + _power * 0.7) * 4.0
		if _state == "cast":
			along = minf(_cast_from + _cast_clock, _long_dur) * 4.0
		pose = along
	elif _state == "flight" or _state == "bite":
		anim = "fish-neutral"
	elif _state == "reward":
		anim = "pole-neutral"
		if _queue_at >= 0 and _queue_at < _queue.size():
			anim = _queue[_queue_at]
	elif _state == "leave":
		anim = "fish-end"
	_actor.set_meta("fish_anim", anim)
	_actor.set_meta("fish_pose", pose)
	_actor.set_meta("fish_rod", _rod)


func _play(suffix: String, loop: bool) -> void:
	_posing = false
	if _actor.action_length(suffix) <= 0.0 and suffix != "run":
		_actor.clear_gesture()
		return
	_actor.play_gesture(suffix, 1.0, loop)


func _aim(heading: float) -> void:
	var host := get_parent()
	if host != null and host.has_method("aim_fishing"):
		host.call("aim_fishing", heading)


func _stand_at(at: Vector3) -> void:
	var host := get_parent()
	if host != null and host.has_method("stand_fishing"):
		host.call("stand_fishing", at)


func _refresh_jar() -> void:
	_dock.show_beans(_BEANS.spendable(), _BEANS.pouch_limit())
	var host := get_parent()
	if host != null and host.has_method("refresh_fishing_jar"):
		host.call("refresh_fishing_jar")


## How far behind the toon the camera goes, how high, and how far down it looks. The
## original's 12, 15 and 38 showed little but the water at the end of the dock, so that
## is only used where a roof or a tree hides more of the pond from all the others.
static func camera_place(camera: Camera3D, stand: Vector3, forward: Vector3, surface: float) -> Vector3:
	var things := _drawn_things(camera, stand, forward, surface)
	var best: Vector3 = _VIEWS[0]
	var fewest := 1000
	for place: Vector3 in _VIEWS:
		var hidden := _hidden_from(things, stand - forward * place.x + Vector3(0.0, place.y, 0.0), stand, forward, surface)
		if hidden < fewest:
			fewest = hidden
			best = place
		if hidden == 0:
			break
	return best


## What is drawn between the highest view and the water, as [mesh, into it, out of it].
## The solids are no help here: treetops have none, and some docks have unseen fences.
static func _drawn_things(camera: Camera3D, stand: Vector3, forward: Vector3, surface: float) -> Array:
	var found: Array = []
	var far: Vector3 = _VIEWS[0]
	var room := AABB(stand - forward * far.x + Vector3(0.0, far.y, 0.0), Vector3.ZERO)
	room = room.expand(stand + forward * 12.0).grow(8.0)
	var low := maxf(surface, stand.y) + _LOW_ENOUGH
	var scene := camera.get_tree().current_scene
	if scene == null:
		return found
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		if piece.mesh == null or piece.skin != null or not piece.is_visible_in_tree():
			continue
		var box := piece.global_transform * piece.get_aabb()
		if box.end.y < low or not box.intersects(room):
			continue
		var faces := piece.mesh.generate_triangle_mesh()
		if faces != null:
			found.append([faces, piece.global_transform.affine_inverse(), piece.global_transform])
	return found


## How much of the water a cast can reach is hidden from `eye`. The toon counts for a lot.
static func _hidden_from(things: Array, eye: Vector3, stand: Vector3, forward: Vector3, surface: float) -> int:
	var hidden := 0
	if _is_behind(things, eye, stand + Vector3(0.0, 3.0, 0.0), maxf(surface, stand.y) + _LOW_ENOUGH):
		hidden += 20
	for turn: int in range(-40, 41, 10):
		for reach: float in [10.0, 16.0, 22.0, 28.0]:
			var spot := stand + forward.rotated(Vector3.UP, deg_to_rad(float(turn))) * reach
			if _is_behind(things, eye, Vector3(spot.x, surface + 0.5, spot.z), maxf(surface, stand.y) + _LOW_ENOUGH):
				hidden += 1
	return hidden


## Docks and banks are low enough to look over, so only what is above `low` counts.
static func _is_behind(things: Array, eye: Vector3, point: Vector3, low: float) -> bool:
	for thing: Array in things:
		var into: Transform3D = thing[1]
		var met: Dictionary = (thing[0] as TriangleMesh).intersect_segment(into * eye, into * point)
		if not met.is_empty() and ((thing[2] as Transform3D) * (met["position"] as Vector3)).y > low:
			return true
	return false


func _glide_camera(weight: float) -> void:
	if _camera == null:
		return
	_camera.global_position = _cam_from.lerp(_cam_at, weight)
	_camera.look_at(_cam_look, Vector3.UP)


func _forward(heading: float) -> Vector3:
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	upright = upright.rotated(Vector3.UP, deg_to_rad(heading))
	return upright * Vector3(0, 1, 0)


func _mouse() -> Vector2:
	var view := get_viewport().get_visible_rect().size
	var point := get_viewport().get_mouse_position()
	return Vector2(point.x / view.x * 2.0 - 1.0, 1.0 - point.y / view.y * 2.0)


func _build() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "FishingGui"
	_layer.visible = false
	add_child(_layer)
	var root := Control.new()
	root.name = "CastGui"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(root)
	_dock = _DOCK.new()
	_dock.name = "Dock"
	_dock.help.connect(_help_pressed)
	_dock.exit.connect(_begin_leave)
	root.add_child(_dock)
	_cast_button = _dock.cast_button
	_exit_button = _dock.exit_button
	_help_button = _dock.help_button
	_reward = _CATCH.new()
	_reward.name = "Catch"
	_reward.closed.connect(_close_reward)
	root.add_child(_reward)
	_bingo = _BINGO.new()
	_bingo.name = "FishBingo"
	_bingo.connect("marked", _close_reward)
	_bingo.connect("paid", _bingo_paid)
	_bingo.call("open", _zone)
	root.add_child(_bingo)
	# The how-to and the messages go over everything else.
	_modal = _CARD.new()
	_modal.name = "HowTo"
	_modal.visible = false
	_modal.closed.connect(_close_modal)
	root.add_child(_modal)
	var view := get_viewport()
	if not view.size_changed.is_connected(_layout):
		view.size_changed.connect(_layout)


func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	_raise_cards()
	_dock.arrange(view)
	_modal.arrange(view)
	_reward.arrange(view)


## The catch card and the messages go over the chat box in Handheld Mode, where
## both are larger and would meet.
func _raise_cards() -> void:
	if _UI.size_up() <= 1.0 or _layer.get_node_or_null("Cards") != null:
		return
	var cards := CanvasLayer.new()
	cards.name = "Cards"
	cards.layer = _layer.layer + 1
	_layer.add_child(cards)
	_modal.reparent(cards, false)
	_reward.reparent(cards, false)
