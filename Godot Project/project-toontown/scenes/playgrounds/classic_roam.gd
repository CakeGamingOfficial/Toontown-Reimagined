extends Node3D

## One classic character walking the original playground route.
## The route is a row from classic_routes.json. Panda Z-up points are
## already stored as Godot (x, height, -y).

const _ACTOR := preload("res://scenes/chars/classic_actor.gd")
const _ROUTES := "res://assets/chars/classic_routes.json"
const _CHATTER := "res://assets/chars/classic_chatter.json"
## DistributedCCharBase collision sphere. Chatty lasts 120s, and they
## lose interest 50s after you arrive or last speak.
const _NEAR := 8.0
const _CHATTY := 120.0
const _INTEREST := 50.0

## How far across each character is, for the solid post a toon bumps into.
const _GIRTH := {"chip": 0.6, "dale": 0.6, "pluto": 0.8}
const _GIRTH_USUAL := 0.9
## Every character's solid body. The ray that finds the ground skips them all.
static var _solids: Array[RID] = []

## Anything this far over a character is a roof, not a step up.
const _HEADROOM := 4.0

var route: Dictionary = {}
var _solid: AnimatableBody3D

var _actor: Node3D
var _rng := RandomNumberGenerator.new()
var _node := "a"
var _points: Array[Vector3] = []
var _step := 0
var _moving := false
var _wait := 2.0
var _anim := 0.0
var _idle := "wait"
var _walk := "walk"
var _wave := ""
var _wave_left := 0.0
var _speed := 4.0
## Dale runs rings around Chip, who does the walking. One ring takes thirteen feet of it.
const _RING := 13.0
const _ON_A_BRIDGE := 2.0
var _follows := ""
var _orbit := 0.0
var _turn := 0.0
var _lead_was := Vector3.INF
var _bob := false
var _tagged := false
var _pack: Dictionary = {}
var _echo := false
var _talking := false
var _held := false
var _leaving := false
var _heard := false
var _greeted := false
var _next_line := 0.0
var _chat_for := 0.0
var _interest := 0.0
var _leave := 0.0
var _last_cat := ""
var _last_msg := -1


static func place(host: Node3D) -> void:
	var file := host.scene_file_path.get_file()
	if not FileAccess.file_exists(_ROUTES):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(_ROUTES))
	if typeof(parsed) != TYPE_ARRAY:
		return
	var rows: Array = parsed
	for item in rows:
		var row: Dictionary = item
		if String(row.get("scene", "")) != file:
			continue
		var roam := (load("res://scenes/playgrounds/classic_roam.gd") as GDScript).new() as Node3D
		roam.name = String(row.get("name", "Character"))
		roam.route = row
		host.add_child(roam)


func _ready() -> void:
	if route.is_empty():
		return
	_rng.randomize()
	_idle = String(route.get("idle", "wait"))
	_walk = String(route.get("walk", "walk"))
	_wave = String(route.get("wave", ""))
	_speed = float(route.get("speed", 4.0))
	_follows = String(route.get("follows", ""))
	_orbit = float(route.get("orbit", 0.0))
	_bob = route.get("bob", false) == true
	_load_lines()
	_actor = _ACTOR.new() as Node3D
	_actor.name = String(route.get("name", "Character"))
	_actor.set("model_path", String(route.get("model", "")))
	_actor.set("clip_prefix", String(route.get("prefix", "")))
	_actor.set("idle_name", _idle)
	_actor.set("walk_name", _walk)
	_actor.set("model_yaw", float(route.get("model_yaw", 0.0)))
	add_child(_actor)
	global_position = _plant(_spot("a") + Vector3(_orbit, 0.0, 0.0))
	_wait = _rng.randf_range(1.0, 5.0)
	_make_solid()


## A post around the character, so a toon walks around instead of through. It
## has flat ends: a round one would let a toon step up onto it.
func _make_solid() -> void:
	var who := String(route.get("id", ""))
	var girth := float(_GIRTH.get(who, _GIRTH_USUAL))
	var tall := maxf(_name_lift() - 0.5, 1.5)
	_solid = AnimatableBody3D.new()
	_solid.name = "Solid"
	_solid.sync_to_physics = false
	_solid.collision_layer = 1
	_solid.collision_mask = 0
	_add_post(girth, tall, Vector3.ZERO)
	if who == "pluto":
		# He is longer than he is wide, and his head is out in front.
		_add_post(0.7, tall, Vector3(0.0, 0.0, -1.5))
	add_child(_solid)
	_solids.append(_solid.get_rid())


func _add_post(girth: float, tall: float, at: Vector3) -> void:
	var post := CylinderShape3D.new()
	post.radius = girth
	post.height = tall
	var shape := CollisionShape3D.new()
	shape.shape = post
	shape.position = at + Vector3(0.0, tall * 0.5, 0.0)
	_solid.add_child(shape)


func _exit_tree() -> void:
	if _solid != null:
		_solids.erase(_solid.get_rid())


func _process(delta: float) -> void:
	_ensure_nametag()
	_watch_chat()
	if _actor == null or not _actor.has_method("pose"):
		return
	_anim += delta
	if _held:
		_actor.call("pose", _idle, _anim, 1.0, true)
		_face_toon()
		_hop()
		return
	if _talking:
		var shown := _idle
		var looping := true
		if _wave_left > 0.0 and _wave != "":
			shown = _wave
			looping = false
			_wave_left -= delta
		_actor.call("pose", shown, _anim, 1.0, looping)
		_blather(delta)
		_hop()
		return
	if _follows != "":
		_run_rings(delta)
		return
	if not _moving:
		_actor.call("pose", _idle, _anim, 1.0, true)
		if _wants_chat() and _player_near():
			_begin_chat()
		else:
			_wait -= delta
			if _wait <= 0.0:
				_begin_walk()
		_hop()
		return
	_actor.call("pose", _walk, _anim, 1.0, true)
	if _step >= _points.size():
		_arrive()
		return
	var target := _points[_step]
	var flat := target - global_position
	flat.y = 0.0
	var distance := flat.length()
	if distance < 0.2:
		global_position = _plant(target)
		_step += 1
		if _step >= _points.size():
			_arrive()
		return
	var step_len := minf(_speed * delta, distance)
	var dir := flat / distance
	var next := global_position + dir * step_len
	global_position = _plant(next)
	look_at(global_position + dir, Vector3.UP)
	_hop()


## CharFollowChipState.orbitChip. He circles closer in on a bridge, to stay off its rails.
func _run_rings(delta: float) -> void:
	var lead := get_parent().get_node_or_null(_follows) as Node3D
	if lead == null or lead.get("_moving") != true:
		_lead_was = Vector3.INF
		_actor.call("pose", _idle, _anim, 1.0, true)
		_hop()
		return
	var here := lead.global_position
	if _lead_was == Vector3.INF:
		_lead_was = here
		var away := global_position - here
		_turn = atan2(-away.z, away.x)
		_orbit = Vector2(away.x, away.z).length()
	_turn += Vector2(here.x - _lead_was.x, here.z - _lead_was.z).length() / _RING * TAU
	_lead_was = here
	var room := float(route.get("orbit", 3.0))
	var narrow: Array = route.get("narrow", [])
	for spot: Array in narrow:
		if _vec(spot).distance_to(here) < 14.0:
			room = _ON_A_BRIDGE
	_orbit = move_toward(_orbit, room, delta * 2.0)
	var next := here + Vector3(cos(_turn), 0.0, -sin(_turn)) * _orbit
	global_position = _plant(next)
	look_at(global_position + Vector3(-sin(_turn), 0.0, -cos(_turn)), Vector3.UP)
	_actor.call("pose", _walk, _anim, 1.0, true)
	_hop()


func _ensure_nametag() -> void:
	if _tagged:
		return
	var host := get_parent()
	if host == null:
		return
	var toon := host.find_child("PlaygroundToon", true, false)
	if toon == null:
		return
	var board := toon.find_child("Nametags", true, false)
	if board == null or not board.has_method("add") or board.get("layer") == null:
		return
	set_meta("nametag_lift", _name_lift())
	board.call("add", self, String(route.get("name", "Character")), "npc")
	_tagged = true


func _name_lift() -> float:
	var top := -1.0
	for node in find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh == null or mesh.mesh == null:
			continue
		var box := mesh.global_transform * mesh.get_aabb()
		top = maxf(top, box.position.y + box.size.y)
	if top < 0.0:
		return 5.0
	return top - global_position.y + 0.5


func _load_lines() -> void:
	if not FileAccess.file_exists(_CHATTER):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_CHATTER))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var all: Dictionary = parsed
	var key := String(route.get("id", ""))
	if not all.has(key) or typeof(all[key]) != TYPE_DICTIONARY:
		return
	_pack = all[key]
	_echo = _pack.get("echo", false) == true


func _wants_chat() -> bool:
	if _echo or _pack.is_empty():
		return false
	var greet: Array = _pack.get("greet", [])
	return not greet.is_empty()


func _begin_chat() -> void:
	_talking = true
	_moving = false
	_leaving = false
	_greeted = false
	_chat_for = 0.0
	_interest = 0.0
	_next_line = 0.0
	_last_cat = ""
	_last_msg = -1
	_wave_left = 0.0
	if _wave != "" and _actor != null and _actor.has_method("clip_length"):
		_wave_left = float(_actor.call("clip_length", _wave))
	_hold_pal()


func _end_chat(then_walk: bool) -> void:
	_talking = false
	_leaving = false
	_release_pal()
	if then_walk:
		_begin_walk()
		return
	set_meta("chat_line", "")
	set_meta("chat_until", 0)
	_wait = _rng.randf_range(3.0, 15.0)


func _blather(delta: float) -> void:
	if _leaving:
		_leave -= delta
		if _leave <= 0.0:
			_end_chat(true)
		return
	_chat_for += delta
	_interest += delta
	if not _player_near():
		_end_chat(false)
		return
	if _interest >= _INTEREST:
		_say_category("bye", false)
		_leaving = true
		_leave = 1.0
		return
	if _chat_for >= _CHATTY:
		_end_chat(true)
		return
	_face_toon()
	_next_line -= delta
	if _next_line > 0.0:
		return
	var category := "comment"
	if not _greeted:
		category = "greet"
		_greeted = true
	_say_category(category, true)
	_next_line = 8.0 + _rng.randf() * 4.0


func _say_category(category: String, face: bool) -> void:
	_speak(category, _pick(category), face, true)


func _pick(category: String) -> int:
	var rows: Array = _pack.get(category, [])
	if rows.is_empty():
		return -1
	if rows.size() == 1:
		return 0
	var choice := _rng.randi_range(0, rows.size() - 1)
	if category == _last_cat and choice == _last_msg:
		choice = (choice + 1) % rows.size()
	_last_cat = category
	_last_msg = choice
	return choice


func _speak(category: String, index: int, face: bool, relay: bool) -> void:
	var rows: Array = _pack.get(category, [])
	if index < 0 or index >= rows.size():
		return
	var line := String(rows[index]).replace("%", _toon_name())
	var hold := clampf(float(line.length()) * 0.06, 4.5, 7.5)
	set_meta("chat_line", line)
	set_meta("chat_kind", "")
	set_meta("chat_until", Time.get_ticks_msec() + int(hold * 1000.0))
	ToonSpeech.note_npc(self, line)
	if face:
		_face_toon()
	if not relay:
		return
	var pal := _pal()
	if pal != null and pal.has_method("echo_line"):
		pal.call("echo_line", category, index)


func echo_line(category: String, index: int) -> void:
	_speak(category, index, true, false)


func hold_chat() -> void:
	_held = true
	_moving = false


func release_chat() -> void:
	_held = false
	_wait = _rng.randf_range(1.0, 3.0)


func _hold_pal() -> void:
	var pal := _pal()
	if pal != null and pal.has_method("hold_chat"):
		pal.call("hold_chat")


func _release_pal() -> void:
	var pal := _pal()
	if pal != null and pal.has_method("release_chat"):
		pal.call("release_chat")


func _pal() -> Node:
	var pal_name := String(_pack.get("pair", ""))
	if pal_name == "":
		return null
	var host := get_parent()
	if host == null:
		return null
	return host.find_child(pal_name, false, false)


func _watch_chat() -> void:
	if _heard:
		return
	var host := get_parent()
	if host == null:
		return
	var toon := host.find_child("PlaygroundToon", true, false)
	if toon == null:
		return
	var chat := toon.find_child("SpeedChat", true, false)
	if chat == null or not chat.has_signal("phrase_said"):
		return
	chat.connect("phrase_said", _on_player_spoke)
	_heard = true


func _on_player_spoke(_text: String) -> void:
	if _player_near():
		_interest = 0.0


func _player_near() -> bool:
	var body := _toon_body()
	if body == null:
		return false
	var offset := body.global_position - global_position
	offset.y = 0.0
	return offset.length() <= _NEAR


func _face_toon() -> void:
	var body := _toon_body()
	if body == null:
		return
	var aim := body.global_position - global_position
	aim.y = 0.0
	if aim.length_squared() < 0.04:
		return
	look_at(global_position + aim.normalized(), Vector3.UP)


func _toon_name() -> String:
	var body := _toon_body()
	if body == null or String(body.name) == "":
		return "Toon"
	return ToonActor.name_of(body)


func _toon_body() -> Node3D:
	var host := get_parent()
	if host == null:
		return null
	var toon := host.find_child("PlaygroundToon", true, false)
	if toon == null or not toon.has_method("local_toon"):
		return null
	var body: Variant = toon.call("local_toon")
	if typeof(body) != TYPE_OBJECT or not is_instance_valid(body) or not (body is Node3D):
		return null
	return body as Node3D


func _hop() -> void:
	if not _bob or _actor == null:
		return
	var lift := 0.0
	if _moving:
		lift = absf(sin(_anim * 9.0)) * 0.12
	_actor.position.y = lift


func _begin_walk() -> void:
	var links_all: Dictionary = route["links"]
	var links: Array = links_all[_node]
	if links.is_empty():
		_wait = 3.0
		return
	var dest := String(links[_rng.randi_range(0, links.size() - 1)])
	_points = _route(_node, dest)
	_step = 1
	_node = dest
	_moving = true
	_anim = 0.0


func _arrive() -> void:
	_moving = false
	_points.clear()
	_step = 0
	_anim = 0.0
	if _wants_chat() and _player_near():
		_begin_chat()
		return
	_wait = _rng.randf_range(3.0, 15.0)


func _route(from_name: String, to_name: String) -> Array[Vector3]:
	var points: Array[Vector3] = []
	points.append(_spot(from_name))
	var forward_key := from_name + ">" + to_name
	var back_key := to_name + ">" + from_name
	var vias: Dictionary = route["vias"]
	if vias.has(forward_key):
		var via: Array = vias[forward_key]
		for point in via:
			points.append(_vec(point))
	elif vias.has(back_key):
		var via_back: Array = vias[back_key]
		var index := via_back.size() - 1
		while index >= 0:
			points.append(_vec(via_back[index]))
			index -= 1
	points.append(_spot(to_name))
	return points


func _spot(node_name: String) -> Vector3:
	var nodes: Dictionary = route["nodes"]
	return _vec(nodes[node_name])


func _vec(raw) -> Vector3:
	var values: Array = raw
	return Vector3(float(values[0]), float(values[1]), float(values[2]))


func _plant(pos: Vector3) -> Vector3:
	var world := get_world_3d()
	if world == null:
		return pos
	var space := world.direct_space_state
	if space == null:
		return pos
	var query := PhysicsRayQueryParameters3D.create(pos + Vector3(0.0, 20.0, 0.0), pos + Vector3(0.0, -30.0, 0.0))
	query.collide_with_areas = false
	query.exclude = _solids
	var hit := space.intersect_ray(query)
	if not hit.is_empty() and hit.collider is CharacterBody3D:
		# A Toon in the way is not ground to climb onto.
		query.exclude = _solids + [hit.rid as RID]
		hit = space.intersect_ray(query)
	if hit.is_empty():
		return pos
	if (hit.position as Vector3).y > pos.y + _HEADROOM:
		# A roof, such as the gazebo's. The ground is the floor under it.
		query.from = pos + Vector3(0.0, _HEADROOM, 0.0)
		var under := space.intersect_ray(query)
		if not under.is_empty():
			hit = under
	var landed: Vector3 = hit.position
	landed.y += 0.05
	return landed
