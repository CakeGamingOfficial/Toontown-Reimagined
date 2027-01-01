extends Node3D

## Everything in the Critic's theater that is not one of the fighters: the Cogs in the seats, the
## Toons in the boxes on the wall, the scoreboard over the elevator, the giant gavel, and the
## bad reviews that stick to the Toons. The rules of the fight are in tough_crowd.gd.
##
## It stands in the middle of the room. cog_building.gd tells it about the fight every frame, and
## street_fight.gd calls tell() and throw_gags() through the "theater_show" group.

const _CROWD := preload("res://scenes/battle/tough_crowd.gd")
const _PLACES := preload("res://scenes/buildings/boss_places.gd")
const _SHOP := preload("res://scenes/interiors/shop_door.gd")
const _LOOKS := preload("res://scenes/toons/npc_looks.gd")
const _AHEAD := preload("res://scenes/battle/load_ahead.gd")
const _OUTFITS := preload("res://scenes/cogs/cog_outfits.gd")
const _MENU := preload("res://scenes/battle/battle_menu.gd")
const _PROPS := "res://assets/buildings/boss/critic_%s.glb"
## Made for this room: every seat full of Cogs laughing, and only a few of them.
const _LAUGH := "res://assets/buildings/boss/critic_laugh.ogg"
const _CHUCKLE := "res://assets/buildings/boss/critic_chuckle.ogg"
const _SWITCH := "res://assets/cog_hq/audio/CHQ_FACT_switch_pressed.ogg"
const _CONE_TALL := 24.0
const _SFX := "res://assets/audio/sfx/"
## The top of a cushion and the front of its backrest, from where seat_at() says the seat is.
const _CUSHION := 2.85
const _REST := 0.35
## The room between two armrests, with a little elbow over each.
const _CHAIR := 4.7
const _HOUSE := preload("res://scenes/battle/house_lights.gdshader")
## The scoreboard: its five stars, and the plate with the act on it.
const _BOARD := Vector3(0.0, 22.8, -34.1)
const _STAR_GAP := 3.08
const _STAR_SIZE := 2.5
const _PLATE := Vector3(0.0, 19.45, -34.0)
## Shopkeepers of Tenor Terrace and the streets next to it, one for each box.
const _BOXES: Array[Vector3] = [Vector3(32.5, 17.3, 25.0), Vector3(32.5, 17.3, 12.0), Vector3(32.5, 17.3, -1.0)]
const _FANS: Array[int] = [4803, 4804, 4807, 4809, 4817, 4819, 4821, 4827, 4603, 4604, 4705]
## The gavel hangs over the Cogs and comes down on the Toons.
const _GAVEL_TALL := 7.6
const _READY_LEAN := -0.35
## When he holds up his pen in the scene before the finale, and when it breaks.
const _PEN_UP := 5.6
const _PEN_SNAPS := 7.0

var _said: Dictionary = {}
var _pen: Array[Node3D] = []
var _seats: Dictionary = {}
var _queue: Array = []
var _timing: Dictionary = {}
var _fans: Array[ToonActor] = []
var _stars: Array[Node3D] = []
var _lit := 0
var _plate: Label3D = null
var _notes: Dictionary = {}
var _gavel: Node3D = null
var _swing := -1.0
var _cheer := 0.0
var _laughed := false
var _house: ShaderMaterial = null
var _sheet: MeshInstance3D = null
var _down := 0.0
## His opening scene: how far along it is, and who the spotlight looks for.
var _scene := 0.0
var _star: Node3D = null
var _stage := 1.0
var _beam := 0.0
## 1 when every light in the room is out, and how wide the lights on the Toons are.
var _dancers: Array[Vector3] = []
var _black := 0.0
var _out := false
var _spot_wide := 0.0
var _cones: Array[MeshInstance3D] = []
var _beam_at := Vector3(-14.0, 6.0, -20.0)
var _clock := 0.0
var _fight: Dictionary = {}
var _guests: Dictionary = {}
var _actor_of := Callable()
## Where the Toons and the Cogs stand, for the gavel.
var _toons_at := Vector3.ZERO
var _cogs_at := Vector3.ZERO


func _ready() -> void:
	add_to_group("theater_show")
	for index: int in _CROWD.MOST_STARS:
		var star := (load(_PROPS % "star") as PackedScene).instantiate() as Node3D
		add_child(star)
		star.position = _BOARD + Vector3((index - 2) * _STAR_GAP, 0.0, 0.0)
		star.visible = false
		_stars.append(star)
	_plate = Label3D.new()
	_plate.font = ToonGui.suit_font()
	_plate.font_size = 96
	_plate.pixel_size = 0.0145
	_plate.modulate = Color(0.24, 0.08, 0.24)
	_plate.outline_size = 0
	_plate.position = _PLATE
	_plate.text = "NOW SHOWING"
	add_child(_plate)
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	_house = ShaderMaterial.new()
	_house.shader = _HOUSE
	# It goes over the room and under everything that is see-through, like the name tags.
	_house.render_priority = Material.RENDER_PRIORITY_MIN
	quad.material = _house
	_sheet = MeshInstance3D.new()
	_sheet.mesh = quad
	_sheet.extra_cull_margin = 16384.0
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sheet.visible = false
	add_child(_sheet)


## Decides who sits where. The number of the visit picks them, so everybody sees the same crowd.
func fill(run: Dictionary, timing: Dictionary) -> void:
	_timing = timing
	for cog: Dictionary in (run.get("plan", {}) as Dictionary).get("reserves", []):
		if cog.has("seat"):
			_guests[int(cog["seat"])] = cog
	var chance := RandomNumberGenerator.new()
	# The number comes with the fight, so everyone in it sees the same crowd, and no two nights are
	# alike.
	chance.seed = int((run.get("plan", {}) as Dictionary).get("crowd", int(run.get("id", 0)) * 7919 + 13))
	var kinds := CogCatalog.cog_rows()
	var last := ""
	for seat: int in _PLACES.SEATS:
		var pick: Dictionary = kinds[chance.randi() % kinds.size()]
		while String(pick["code"]) == last:
			pick = kinds[chance.randi() % kinds.size()]
		last = String(pick["code"])
		_queue.append([seat, _guests.get(seat, pick)])
	var fans := _FANS.duplicate()
	for index: int in _BOXES.size():
		var zone: int = fans.pop_at(chance.randi() % fans.size())
		_queue.append([-1 - index, zone])
		# They sit down after the Cogs. Their clothes are read while the Cogs find their seats.
		for path: String in _LOOKS.files(_fan_key(zone)):
			_AHEAD.ask(path)


## A crowd that never sat down lets go of the clothes that were read for it.
func _exit_tree() -> void:
	for next: Array in _queue:
		if int(next[0]) < 0:
			for path: String in _LOOKS.files(_fan_key(int(next[1]))):
				_AHEAD.take(path)
	_queue.clear()


## The shopkeeper of this shop, on the list of what everybody wears.
static func _fan_key(zone: int) -> String:
	var people: Array = _SHOP.record(zone).get("npcs", [])
	return "" if people.is_empty() else str(int(people[0].get("id", 0)))


## Where the Cog in this seat is right now. or_else is for when there is nobody in it.
func spot_of(seat: int, or_else: Vector3) -> Vector3:
	var cog := _seats.get(seat) as Node3D
	return cog.get_meta("home") if is_instance_valid(cog) else or_else


## How big he is drawn in his seat. The big ones are squeezed in.
func size_of(seat: int) -> float:
	var cog := _seats.get(seat) as Node3D
	return cog.scale.x if is_instance_valid(cog) else 0.0


func watch(fight: Dictionary, delta: float) -> void:
	_clock += delta
	_cheer = maxf(_cheer - delta, 0.0)
	_fight = fight
	_seat_next()
	_show_seats()
	_pose_fans()
	_pose_board(delta)
	_pose_notes()
	_pose_gavel(delta)
	_dim(delta)


## The lights go down when the show starts, come up for the intermission, and go down again
## for the finale.
func _dim(delta: float) -> void:
	var state := String(_fight.get("state", ""))
	var show := _CROWD.show_of(_fight)
	var dark := state in ["input", "movie", "reserves"] and not show.is_empty() and int(show["stage"]) != _CROWD.BREAK
	var opening := state == "faceoff" and is_instance_valid(_star)
	if opening:
		dark = _scene > 0.5
		_find_star(delta)
	var bows := state == "reward"
	if state in ["faceoff", "input"]:
		_out = false
	_out = _out or bows
	# After the dance the fight is gone, and the lights come back up for the prizes.
	var gone := _out and state != ""
	_black = move_toward(_black, 1.0 if gone else 0.0, delta / (0.12 if gone else 1.2))
	dark = dark or gone or _black > 0.0
	if gone:
		_down = 1.0
	_light_toons(bows, delta)
	_house.set_shader_parameter("black", _black)
	_stage = move_toward(_stage, 0.0 if opening else 1.0, delta / 1.2 if _down > 0.0 else 1.0)
	_beam = move_toward(_beam, 7.5 if opening else 0.0, delta * 9.0)
	_house.set_shader_parameter("stage", _stage)
	_house.set_shader_parameter("beam", Vector4(_beam_at.x, _beam_at.y, _beam_at.z, _beam))
	_down = move_toward(_down, 1.0 if dark else 0.0, delta / 1.6)
	_sheet.visible = _down > 0.0
	_house.set_shader_parameter("down", smoothstep(0.0, 1.0, _down))
	_house.set_shader_parameter("middle", global_position)


## He is gone, and so is the light. With other Cogs still in the fight, the show goes on.
func blackout() -> void:
	var left: Array = _fight.get("reserves", [])
	if not _out and left.is_empty() and not _fight.get("cogs", []).any(func(cog: Dictionary) -> bool: return int(cog.get("hp", 0)) > 0):
		_out = true
		_sound(_SWITCH)


## One spotlight on every Toon that dances, with the beam coming down from the ceiling.
func _light_toons(bows: bool, delta: float) -> void:
	if bows and _spot_wide <= 0.0:
		_sound(_SWITCH)
		_cheer = 4.0
	_spot_wide = move_toward(_spot_wide, 3.6 if bows else 0.0, delta * (26.0 if bows else 6.0))
	var spots: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	var used := 0
	if bows:
		_dancers.clear()
		for toon: Dictionary in _fight.get("toons", []):
			var row: Array = toon.get("slot", [])
			if row.size() >= 3 and not bool(toon.get("running", false)) and int(toon.get("hp", 1)) > 0:
				_dancers.append(to_local(Vector3(float(row[0]), float(row[1]), float(row[2]))))
	for at: Vector3 in _dancers.slice(0, 4):
		if _spot_wide <= 0.0:
			break
		spots[used] = Vector4(at.x, at.y, at.z, _spot_wide)
		if used >= _cones.size():
			_cones.append(_new_cone())
		var cone := _cones[used]
		cone.visible = true
		cone.position = at + Vector3.UP * _CONE_TALL * 0.5
		cone.scale = Vector3(_spot_wide, 1.0, _spot_wide)
		used += 1
	for index: int in range(used, _cones.size()):
		_cones[index].visible = false
	_house.set_shader_parameter("spots", spots)


func _new_cone() -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = 0.12
	shape.bottom_radius = 0.95
	shape.height = _CONE_TALL
	shape.radial_segments = 40
	shape.cap_top = false
	shape.cap_bottom = false
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	light.cull_mode = BaseMaterial3D.CULL_DISABLED
	light.albedo_color = Color(1.0, 0.94, 0.72, 0.09)
	light.disable_fog = true
	shape.material = light
	var cone := MeshInstance3D.new()
	cone.mesh = shape
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cone)
	return cone


## The spotlight looks around the room, runs along the seats, finds him at his desk, and stays on him.
func _find_star(delta: float) -> void:
	var goal := to_local(_star.global_position) + Vector3.UP * 6.0
	if _scene < 2.4:
		goal = Vector3(-20.0 + _scene * 14.0, 7.0 + sin(_scene * 3.0) * 3.0, -27.0)
	elif _scene < 4.2:
		goal = Vector3(27.0, 5.5, 26.0 - (_scene - 2.4) * 17.0)
	_beam_at = _beam_at.lerp(goal, 1.0 - exp(-delta * 6.0))


# His scenes

## Before the finale he holds up his pen and breaks it in half.
func play_scene(cog: Node3D, act_two: bool, elapsed: float) -> void:
	if not act_two:
		_star = cog
		_scene = elapsed
		if elapsed > 2.4 and _first("welcome"):
			_cheer = 1.6
			_sound(_SFX + "KART_Applause_2.ogg")
		if elapsed > 8.0 and _first("joke"):
			_cheer = 0.8
			_sound(_CHUCKLE)
		return
	if elapsed > 3.0 and _first("loved"):
		_cheer = 2.6
		_sound(_SFX + "KART_Applause_4.ogg")
	var own := cog.find_child(_OUTFITS.PEN, true, false) as Node3D
	var since := elapsed - _PEN_SNAPS
	if elapsed < _PEN_UP or own == null:
		return
	if since <= 0.0:
		# He holds it up in his fist, squeezes it harder and harder, and it shakes.
		own.position = _OUTFITS.PEN_AT + Vector3(sin(elapsed * 71.0), sin(elapsed * 83.0), sin(elapsed * 67.0)) * 0.05 * clampf((elapsed - _PEN_UP - 0.5) / 0.6, 0.0, 1.0)
		return
	if _pen.is_empty():
		var whole := own.global_transform
		hide_pen(cog, true)
		cog.set_meta("pen_broken", true)
		for index: int in 2:
			var half := take(self, "pen", 0.5)
			half.visible = true
			_pen.append(half)
			half.set_meta("from", whole.origin + whole.basis.y.normalized() * float(index * 2 - 1) * 0.6)
			half.set_meta("turn", whole.basis.orthonormalized())
	if _first("snap"):
		_sound("res://assets/audio/battle/SA_rubber_stamp.ogg")
	for index: int in 2:
		var half := _pen[index]
		if since > 2.0:
			half.visible = false
			continue
		# Both halves are the whole pen at half its length.
		var side := float(index * 2 - 1)
		var from: Vector3 = half.get_meta("from")
		var way := Basis(Vector3.UP, cog.global_rotation.y) * Vector3(side * 5.0, 6.0, -2.0)
		half.global_transform = Transform3D((Basis.from_euler(Vector3(since * 9.0, 0.0, side * since * 12.0)) * (half.get_meta("turn") as Basis)) * Basis.from_scale(Vector3(0.5, 0.26, 0.5)), from + way * since + Vector3.DOWN * 11.0 * since * since)


func _first(id: String) -> bool:
	if _said.has(id):
		return false
	_said[id] = true
	return true


# The crowd

## One a frame. The first of each kind takes a moment to load.
func _seat_next() -> void:
	if _queue.is_empty():
		return
	var next: Array = _queue.pop_front()
	var seat := int(next[0])
	if seat < 0:
		_add_fan(-1 - seat, int(next[1]))
		return
	var row := (next[1] as Dictionary).duplicate()
	row["level"] = int(row.get("level", 1))
	var cog := StreetCog.new()
	add_child(cog)
	cog.present(row, _timing)
	cog.call("_release_nametag")
	cog.set_process(false)
	cog.set_meta("in_fight", false)
	cog.rotation.y = deg_to_rad(_PLACES.SEAT_FACES)
	cog.global_position = to_global(_PLACES.seat_at(seat))
	cog.set("_detail", 2)
	cog.play_attack("sit", 0.0)
	_settle(cog, seat)
	cog.set_meta("home", cog.global_position)
	_seats[seat] = cog


## Every kind of Cog is a different size. His back goes against the backrest, and a small one
## is lifted up until he is on the cushion.
func _settle(cog: Node3D, seat: int) -> void:
	var coat := cog.find_child("torso", true, false) as MeshInstance3D
	var at := _PLACES.seat_at(seat)
	if coat == null:
		return
	# The big ones have to squeeze.
	var span := _width(cog)
	if span > _CHAIR:
		cog.scale *= _CHAIR / span
	var box := global_transform.affine_inverse() * coat.global_transform * coat.get_aabb()
	cog.position.x += minf(at.x + _REST - box.end.x, 0.0)
	cog.position.y += maxf(at.y + _CUSHION - box.position.y, 0.0)


## How much of the row he takes up, from elbow to elbow.
func _width(cog: Node3D) -> float:
	var into := global_transform.affine_inverse()
	var low := INF
	var high := -INF
	for part: Node in cog.find_children("*", "MeshInstance3D", true, false):
		var mesh := part as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var box := into * mesh.global_transform * mesh.get_aabb()
		low = minf(low, box.position.z)
		high = maxf(high, box.end.z)
	return maxf(high - low, 0.0)


func _show_seats() -> void:
	var gone: Array[int] = []
	if not _fight.is_empty():
		var waiting: Array[int] = []
		for cog: Dictionary in _fight.get("reserves", []):
			waiting.append(int(cog.get("seat", -1)))
		for seat: int in _guests:
			if not seat in waiting:
				gone.append(seat)
	for seat: int in _seats:
		var cog := _seats[seat] as StreetCog
		cog.visible = not seat in gone
		# The whole row bounces in its seats when it likes something.
		var hop := absf(sin(_clock * 9.0 + seat * 1.7)) * minf(_cheer, 1.0) * 0.45
		cog.global_position = (cog.get_meta("home") as Vector3) + Vector3.UP * hop


func _add_fan(box: int, zone: int) -> void:
	var people: Array = _SHOP.record(zone).get("npcs", [])
	if people.is_empty() or (people[0]["dna"] as Array).size() < 14:
		return
	var dna: Array = people[0]["dna"]
	var style := ToonStyle.new()
	style.first_name = String(people[0].get("name", ""))
	style.head = String(dna[0])
	style.torso = String(dna[1])
	style.legs = String(dna[2])
	style.gender = String(dna[3])
	style.arm_color = int(dna[4])
	style.glove_color = int(dna[5])
	style.leg_color = int(dna[6])
	style.head_color = int(dna[7])
	style.top_tex = int(dna[8])
	style.top_color = int(dna[9])
	style.bot_tex = int(dna[12])
	style.bot_color = int(dna[13])
	var fan := ToonActor.new()
	add_child(fan)
	var key := _fan_key(zone)
	var ready_clothes: Array[Resource] = []
	for path: String in _LOOKS.files(key):
		ready_clothes.append(_AHEAD.take(path))
	_LOOKS.show(fan, style, key)
	fan.position = _BOXES[box]
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	fan.basis = upright.rotated(Vector3.UP, deg_to_rad(_PLACES.SEAT_FACES)).scaled(Vector3.ONE * fan.basis.get_scale().x)
	_fans.append(fan)


func _pose_fans() -> void:
	for index: int in _fans.size():
		_fans[index].pose_synced_loop("applause" if _cheer > 0.0 else "neutral")


# The scoreboard

func _pose_board(delta: float) -> void:
	var show := _CROWD.show_of(_fight)
	if not show.is_empty() and String(_fight.get("state", "")) != "movie":
		_light(int(show["stars"]))
	if not show.is_empty():
		match int(show["stage"]):
			_CROWD.ACTS: _plate.text = "ACT %d OF %d" % [int(show["act"]), _CROWD.ACT_COUNT]
			_CROWD.BREAK: _plate.text = "INTERMISSION"
			_CROWD.FINALE: _plate.text = "GRAND FINALE"
	for index: int in _stars.size():
		var star := _stars[index]
		if not star.visible:
			continue
		var size := move_toward(star.scale.x, _STAR_SIZE, delta * 6.0)
		star.scale = Vector3.ONE * size
		star.rotation.y = sin(_clock * 2.0 + index) * 0.14


func _light(count: int) -> void:
	if count == _lit:
		return
	for index: int in _stars.size():
		if index < count and index >= _lit:
			# It comes in too big and shrinks into its place.
			_stars[index].scale = Vector3.ONE * (_STAR_SIZE * 1.8)
		_stars[index].visible = index < count
	_lit = count


# What happens in the movie

func tell(beat: Dictionary, actor_of: Callable) -> void:
	_actor_of = actor_of
	if bool(beat.get("cheered", false)):
		_drop_note(int(beat.get("toon_id", 0)), true)
	match String(beat.get("kind", "")):
		"score":
			_light(int(beat.get("stars", 0)))
			var rating := int(beat.get("rating", 1))
			_cheer = 0.4 + rating * 0.5
			if rating > 2:
				_sound(_SFX + "KART_Applause_%d.ogg" % clampi(rating - 1, 1, 4))
			else:
				# A bad score is the only joke a Cog gets.
				_sound(_LAUGH if rating == 1 else _CHUCKLE)
		"review":
			_stick_note(int(beat.get("toon", 0)))
		"wind_up":
			_raise_gavel()
		"verdict":
			_swing = maxf(_swing, 0.0)
		"overruled":
			_cheer = 2.5
			_sound(_SFX + "KART_Applause_4.ogg")
			_drop_gavel()


## Starts the gavel, so that it lands when the verdict does.
func swing_gavel() -> void:
	_laughed = false
	_raise_gavel()
	_swing = 0.0


## The sheet he wrote sticks to the Toon until somebody cheers them up.
func _stick_note(peer: int) -> void:
	_drop_note(peer, false)
	var note := (load(_PROPS % "review") as PackedScene).instantiate() as Node3D
	add_child(note)
	_notes[str(peer)] = note
	_pose_notes()


func _drop_note(peer: int, torn: bool) -> void:
	var note := _notes.get(str(peer)) as Node3D
	_notes.erase(str(peer))
	if not is_instance_valid(note):
		return
	if torn:
		_sound("res://assets/audio/battle/AA_heal_happydance.ogg")
	var away := create_tween()
	away.tween_property(note, "position", note.position + Vector3(0.0, 5.0, 0.0), 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	away.parallel().tween_property(note, "rotation:z", 7.0, 0.6)
	away.parallel().tween_property(note, "scale", Vector3.ONE * 0.02, 0.6)
	away.tween_callback(note.queue_free)


func _pose_notes() -> void:
	var quiet := String(_fight.get("state", "")) != "movie"
	for peer: String in _notes.keys():
		var actor: ToonActor = _actor_of.call(int(peer)) if _actor_of.is_valid() else null
		var note := _notes[peer] as Node3D
		if quiet and not _CROWD.marked(_fight, int(peer)):
			_drop_note(int(peer), false)
			continue
		note.visible = actor != null and is_instance_valid(actor) and actor.is_visible_in_tree()
		if not note.visible:
			continue
		# On their back, which is the side the players see for most of the fight.
		var back := actor.global_basis.y.normalized()
		back.y = 0.0
		back = -back.normalized() if back.length() > 0.1 else Vector3.BACK
		var turn := Basis(Vector3.UP, atan2(back.x, back.z)) * Basis(Vector3.BACK, 0.1 + sin(_clock * 3.0) * 0.05)
		note.global_transform = Transform3D(turn.scaled(Vector3.ONE * 0.5), actor.global_position + Vector3.UP * 1.75 + back * 0.75)


# The gavel

## Where the two sides stand, so it hits the right spot.
func aim_gavel(toons: Vector3, cogs: Vector3) -> void:
	_toons_at = toons
	_cogs_at = cogs


func _raise_gavel() -> void:
	if _gavel != null:
		return
	_gavel = (load(_PROPS % "gavel") as PackedScene).instantiate() as Node3D
	add_child(_gavel)
	_gavel.set_meta("age", 0.0)
	_swing = -1.0
	_sound("res://assets/audio/battle/incoming_whistleALT.ogg")


func _drop_gavel() -> void:
	if _gavel == null:
		return
	var old := _gavel
	_gavel = null
	_swing = -1.0
	var away := create_tween()
	away.tween_property(old, "position", old.position + Vector3(0.0, 26.0, 0.0), 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	away.tween_callback(old.queue_free)


func _pose_gavel(delta: float) -> void:
	var boss := _CROWD.critic(_fight)
	var state := String(_fight.get("state", ""))
	# He was beaten, or somebody joined late and missed it coming in.
	if _gavel != null and (boss.is_empty() and state != "movie" or state == "input" and not _CROWD.rules(boss)):
		_drop_gavel()
	elif _gavel == null and state == "input" and _CROWD.rules(boss):
		_raise_gavel()
	if _gavel == null:
		return
	var age := float(_gavel.get_meta("age")) + delta
	_gavel.set_meta("age", age)
	if _swing >= 0.0:
		_swing += delta
	var ahead := _toons_at - _cogs_at
	ahead.y = 0.0
	ahead = ahead.normalized() if ahead.length() > 0.1 else Vector3.BACK
	var hub := _cogs_at - ahead * 5.0 + Vector3.UP * 9.5
	var target := _toons_at + Vector3.UP * 0.8
	var size := hub.distance_to(target) / _GAVEL_TALL
	var low := acos(clampf((target - hub).normalized().y, -1.0, 1.0))
	var lean := _READY_LEAN + sin(_clock * 2.2) * 0.04
	if _swing >= 0.0:
		# Back a little, down hard, and a bounce.
		var pull := smoothstep(0.0, _CROWD.HIT_AT - 0.5, _swing) * 0.45
		var fall := clampf((_swing - _CROWD.HIT_AT + 0.32) / 0.32, 0.0, 1.0)
		lean = lerpf(_READY_LEAN - pull, low, fall * fall * fall)
		var since := _swing - _CROWD.HIT_AT
		if since > 0.0:
			if not _laughed:
				_laughed = true
				_cheer = 2.4
				_sound(_LAUGH)
			lean = low - absf(sin(since * 9.0)) * 0.16 * exp(-since * 3.5)
		if since > 1.5:
			_drop_gavel()
			return
	var arrive := 1.0 - pow(1.0 - clampf(age / 0.7, 0.0, 1.0), 3.0)
	var side := Vector3.UP.cross(ahead)
	_gavel.global_transform = Transform3D((Basis(side, lean) * Basis(Vector3.UP, atan2(side.x, side.z))).scaled(Vector3.ONE * size), hub + Vector3.UP * (1.0 - arrive) * 24.0)


# Gags from the crowd

## gifts is what street_fights.gd gave back. The Toons in the boxes throw one at a time, and
## before the finale everyone gets a whole shower of them.
func throw_gags(gifts: Dictionary, actor_of: Callable) -> void:
	_actor_of = actor_of
	var crowd := String(gifts.get("why", "")) == "crowd"
	_cheer = maxf(_cheer, 2.2)
	_sound(_SFX + "KART_Applause_%d.ogg" % (2 if crowd else 4))
	for peer: String in gifts["rows"]:
		var actor: ToonActor = actor_of.call(int(peer))
		if actor == null:
			continue
		var count := 0
		for gift: Array in gifts["rows"][peer]:
			if count >= 9:
				break
			_throw(int(gift[0]), int(gift[1]), actor, _BOXES[(count + int(peer)) % _BOXES.size()], count * 0.14)
			count += 1


func _throw(track: int, level: int, actor: ToonActor, from: Vector3, wait: float) -> void:
	var gag := Sprite3D.new()
	gag.texture = _MENU.icon_for(track, level)
	gag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	gag.shaded = false
	gag.pixel_size = 2.6 / maxf(float(gag.texture.get_width()), 1.0)
	gag.visible = false
	add_child(gag)
	gag.position = from
	var to := to_local(actor.global_position) + Vector3.UP * 2.6
	var fly := create_tween()
	fly.tween_interval(wait + 0.01)
	fly.tween_callback(gag.show)
	fly.tween_method(func(along: float) -> void: gag.position = from.lerp(to, along) + Vector3.UP * sin(along * PI) * 7.0, 0.0, 1.0, 1.1)
	fly.tween_callback(func() -> void: _sound("res://assets/audio/battle/AA_drop_trigger_box.ogg"))
	fly.tween_property(gag, "scale", Vector3.ONE * 0.01, 0.2)
	fly.tween_callback(gag.queue_free)


func _sound(path: String) -> void:
	var stream := load(path) as AudioStream if ResourceLoader.exists(path) else null
	if stream == null:
		return
	var player := ToonAudio.effect_player()
	player.stream = stream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


# What he holds

## Puts one of the theater's props in the Critic's right hand, standing up straight. Gives back
## the prop, which has to be moved along with hold() on every frame.
static func take(host: Node, prop: String, size: float) -> Node3D:
	var held := (load(_PROPS % prop) as PackedScene).instantiate() as Node3D
	host.add_child(held)
	held.scale = Vector3.ONE * size
	held.set_meta("size", size)
	held.visible = false
	return held


## tip turns the prop away from straight up, towards where he looks.
static func hold(cog: Node3D, held: Node3D, tip: float, twist: float) -> void:
	var hand := cog.find_child("joint_Rhold", true, false) as Node3D
	if hand == null or not is_instance_valid(held):
		return
	held.visible = true
	var turn := Basis(Vector3.UP, cog.global_rotation.y + PI) * Basis(Vector3.RIGHT, tip) * Basis(Vector3.BACK, twist)
	held.global_transform = Transform3D(turn.scaled(Vector3.ONE * float(held.get_meta("size", 1.0))), hand.global_position)


## The pen he carries around goes away while he holds something else.
static func hide_pen(cog: Node3D, away: bool) -> void:
	if away or cog.has_meta("pen_broken"):
		cog.set_meta("pen_away", true)
	else:
		cog.remove_meta("pen_away")
	var pen := cog.find_child(_OUTFITS.PEN, true, false) as Node3D
	if pen != null:
		pen.visible = not cog.has_meta("pen_away") and _OUTFITS.gripped(pen.get_parent() as Node3D)
