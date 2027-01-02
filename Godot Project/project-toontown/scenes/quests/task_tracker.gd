extends Control

## The picked ToonTask on a bright card at the bottom of the screen: what to do, how much
## of it is done, where, and a compass that points the way. It follows the task picked on
## the ToonTasks page. Until one is picked, that is the first task in the book.

const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _TRIPS := preload("res://scenes/cog_hq/facility_trips.gd")
const _LINKS := preload("res://scenes/places/tunnel_links.gd")
const _TITLES := preload("res://scenes/places/zone_title.gd")
const _PLACES := preload("res://scenes/places/hood_places.gd")
const _HQ := preload("res://scenes/interiors/toon_hq_door.gd")
const _DOOR := preload("res://scenes/interiors/shop_door.gd")
const _ARROW_TEX := preload("res://assets/gui/questmap/tt_t_gui_qst_arrow.png")


## The sizes here were picked on a window 974 pixels tall. Like the Laff
## meter, the tracker grows and shrinks with the window height from there.
const _REF_HEIGHT := 974.0
const _CARD := Vector2(440.0, 104.0)
const _BOTTOM_GAP := 14.0
const _ICONS := preload("res://scenes/quests/task_icons.gd")
const _BOSSES := preload("res://scenes/buildings/boss_places.gd")
const _HALL := preload("res://scenes/interiors/toon_hall_door.gd")
const _HATCH := preload("res://scenes/interiors/attic_hatch.gd")
const _REEL := preload("res://scenes/quests/task_reel.gd")
const _WATCH := preload("res://scenes/quests/shop_watch.gd")
const _PLAYS: Array[String] = preload("res://scenes/quests/taskline/task_parts.gd").PLAYS
## The middle of the round picture on the card.
const _HUB := Vector2(50.0, _CARD.y * 0.5 - 1.0)
const _BLUE := Color(0.24, 0.5, 0.95)
const _GREEN := Color(0.25, 0.7, 0.3)
const _ARRIVED := 10.0
# Stay aimed at a toon until you are standing with them. A shop floor is
# shorter than the distance that counts as arriving at a door.
const _BESIDE := 4.0
const _MISS := Vector3(INF, INF, INF)

## Where the bosses without a building on a street are, by their names in the Cog Gallery.
const _BOSS_ZONES: Dictionary = {
	"foreman": 11200, "supervisor": 12000, "clerk": 13000, "president": 10000, "warden": 14000,
	"vp": 11000, "cfo": 12000, "cj": 13000, "ceo": 10000, "crd": 14000,
}

var _tasks: ToonTasks
var _panel: Control
var _reel := _REEL.new()
var _reel_key: Array = []
var _shown: Array = []
var _facts: Dictionary = {}
var _spin := 0.0
var _pointing := false
var _hop := 0.0
var _fight_shown: Node
var _wait := 0.0
var _battle := false
var _view := Vector2.ZERO
var _goal := Vector3.ZERO
var _have := false
var _at_npc := false
var _tunnel_scene: Node
var _tunnels: Array[Node3D] = []
## Where each tunnel really opens, by the id of its node.
var _mouths: Dictionary = {}
var _npc_scene: Node
var _npc_id := -1
var _npc: Node3D
## How often in a row they were not here, and when to look for them again.
var _npc_misses := 0
var _npc_again := 0
var _hq_scene: Node
var _hq: Node3D
var _scale := -1.0
var _hq_doors: Array[Node3D] = []
## The door of the boss a Bounty is about, and the scene and boss it was looked up for.
var _den := _MISS
var _den_for: Array = []
## The way to a place several tunnels off, kept as [here, there, the next place].
var _way: Array[int] = [0, 0, 0]


func setup(tasks: ToonTasks) -> void:
	_tasks = tasks
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	_panel = Control.new()
	_panel.mouse_filter = MOUSE_FILTER_IGNORE
	_panel.visible = false
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_panel.draw.connect(_draw_card)
	add_child(_panel)
	_panel.add_child(_reel)
	_reel.place(_HUB, 54.0)
	_reel.filled.connect(_panel.queue_redraw)


func screen_rect() -> Rect2:
	return Rect2(_panel.position, _CARD * _panel.scale) if _panel.is_visible_in_tree() else Rect2()


func _process(delta: float) -> void:
	var view := get_viewport_rect().size
	if view != _view or not is_equal_approx(_scale, _ui_scale(view)):
		_place()
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.25
		_refresh()
	_aim()
	if _hop > 0.0:
		_hop = maxf(_hop - delta * 2.5, 0.0)
		_panel.scale = Vector2.ONE * _scale * (0.78 if _fight_shown != null else 1.0) * (1.0 + 0.08 * sin(_hop * PI))


## The battle this toon is in, when it is inside a Cog HQ facility. The card stays up there
## to show the Cogs that are about to count.
func _facility_fight() -> Node:
	var scene := get_tree().current_scene
	if scene == null or not _TRIPS.inside(scene.scene_file_path):
		return null
	var fight := scene.get_node_or_null("StreetFight")
	return fight if fight != null and bool(fight.call("in_my_fight")) else null


func hold_for_battle(held: bool) -> void:
	_battle = held
	if not held:
		_wait = 0.0
		return
	_have = false
	if _panel != null:
		_panel.visible = false


func _refresh() -> void:
	var book := get_parent().get_node_or_null("ShtickerBook") if get_parent() != null else null
	var open := book != null and book.has_method("is_open") and bool(book.call("is_open"))
	var fight := _facility_fight() if _battle else null
	if fight != _fight_shown:
		_fight_shown = fight
		_place()
	if (_battle and fight == null) or open or _tasks == null or not _UI.tracker_on():
		_panel.visible = false
		_have = false
		return
	var card := _tasks.tracked_card()
	_facts = _task_facts(card)
	_panel.visible = not _facts.is_empty()
	_have = false
	if _facts.is_empty():
		return
	var key := [card.get("id", 0), card.get("ready", false), card.get("more", {})]
	if key != _reel_key:
		_reel_key = key
		_reel.show_task(card)
		_panel.queue_redraw()
	var scene := get_tree().current_scene if fight == null else null
	if scene != null:
		var here := _TITLES.zone_of(scene.scene_file_path)
		var point := _goal_for(card, scene, here)
		if not is_inf(point.x):
			_goal = point
			_have = true
	var now := _facts.values()
	if now == _shown:
		return
	# A step of the same task makes the card hop.
	if _shown.size() == now.size() and _shown[0] == now[0] and [_shown[2], _shown[4], _shown[6]] != [now[2], now[4], now[6]]:
		_hop = 1.0
	_shown = now
	_place()


func _place() -> void:
	_view = get_viewport_rect().size
	_scale = _ui_scale(_view)
	var box := _CARD * _scale
	_panel.size = _CARD
	_panel.pivot_offset = Vector2.ZERO
	_panel.scale = Vector2.ONE * _scale
	var home := Vector2((_view.x - box.x) * 0.5, _view.y - box.y - _BOTTOM_GAP * _scale)
	if _fight_shown != null:
		# The gags need the bottom of the screen, so it sits smaller under the promotion card.
		_panel.scale *= 0.78
		box *= 0.78
		_panel.position = Vector2(_view.x - box.x - 4.0 * _scale, _view.y * 0.2 + _view.y * 0.17)
	else:
		_panel.position = _UI.moved("tasks", home, box, _view)
	_panel.queue_redraw()


static func _ui_scale(view: Vector2) -> float:
	return clampf(view.y / _REF_HEIGHT, 0.4, 4.0) * _UI.size_up() * _UI.words_up()


func _aim() -> void:
	var was := [_pointing, snappedf(_spin, 0.02)]
	_pointing = false
	if _have and _panel.visible:
		_find_way()
	# The arrow takes the picture's place while there is somewhere to walk.
	_reel.visible = not _pointing and _reel.ready_to_show()
	if was != [_pointing, snappedf(_spin, 0.02)]:
		_panel.queue_redraw()


func _find_way() -> void:
	var scene := get_tree().current_scene
	var body: Node3D = null
	if scene != null:
		body = scene.get_node_or_null("Player") as Node3D
	var cam := get_viewport().get_camera_3d()
	if body == null or cam == null:
		return
	var flat := Vector2(_goal.x - body.global_position.x, _goal.z - body.global_position.z)
	var arrived: float = _BESIDE if _at_npc else _ARRIVED
	if flat.length() < arrived:
		return
	var forward := -cam.global_basis.z
	var right := cam.global_basis.x
	var ahead := flat.dot(Vector2(forward.x, forward.z))
	var side := flat.dot(Vector2(right.x, right.z))
	if absf(ahead) + absf(side) < 0.001:
		return
	# The picture points right. Zero rotation is ahead, which is up the screen.
	_spin = atan2(side, ahead) - PI * 0.5
	_pointing = true


func _coming_words(coming: int) -> String:
	if int(_facts["goal"]) > 0:
		return "+%d in this battle!" % coming
	return "Win this battle to finish it!"


func _draw_card() -> void:
	if _facts.is_empty():
		return
	var the_ready := bool(_facts["ready"])
	var tint := _GREEN if the_ready else _BLUE
	_ART.card(_panel, Rect2(Vector2(30.0, 6.0), _CARD - Vector2(36.0, 14.0)), 24.0, tint, 5.0)
	var middle := 262.0
	var room := 306.0
	# The words keep the color picked on the options page, edged so that any color reads.
	var ink := _UI.done_color() if the_ready else _UI.progress_color()
	var ribbon := Rect2(96.0, 15.0, 328.0, 30.0)
	if the_ready:
		_ART.blob(_panel, ribbon, 14.0, Color(1.0, 0.96, 0.6), Color(1.0, 0.85, 0.3))
	else:
		_ART.blob(_panel, ribbon, 14.0, tint.lightened(0.12), tint.darkened(0.15))
	# The book or gear of its taskline has the right end of the ribbon.
	var mark_room := 30.0 if _facts["line"] != null else 0.0
	_ART.write(_panel, String(_facts["title"]), ribbon.get_center() - Vector2(mark_room * 0.5, 0.0), 21, room - mark_room, ink, Color.WHITE if ink.get_luminance() < 0.6 else tint.darkened(0.65), 6)
	var goal := int(_facts["goal"])
	var place: PackedStringArray = _facts["place"]
	var coming := int(_facts["coming"])
	var taken := String(_facts.get("taken", ""))
	if goal > 0 and not the_ready:
		var tube := Rect2(104.0, 51.0, 240.0, 14.0)
		_ART.bar(_panel, tube, float(_facts["done"]) / goal, float(coming) / goal, Color(1.0, 0.62, 0.12))
		_ART.write(_panel, "%d / %d" % [_facts["done"], goal], Vector2(386.0, 58.0), 19, 72.0, _ART.INK, Color.WHITE, 4)
		var under := " - ".join(place)
		if coming > 0:
			under = _coming_words(coming)
		elif taken != "":
			under = taken
		_ART.write(_panel, under, Vector2(middle, 78.0), 16, room, Color(0.85, 0.35, 0.0) if coming > 0 else _WATCH.RED if taken != "" else _ART.INK)
	elif coming > 0:
		_ART.write(_panel, _coming_words(coming), Vector2(middle, 66.0), 20, room, Color(0.85, 0.35, 0.0))
	elif taken != "" and not place.is_empty():
		_ART.write(_panel, place[0], Vector2(middle, 58.0), 18, room, _ART.INK)
		_ART.write(_panel, taken, Vector2(middle, 77.0), 16, room, _WATCH.RED)
	elif place.size() == 1:
		_ART.write(_panel, place[0], Vector2(middle, 66.0), 20, room, _ART.INK)
	else:
		for line: int in mini(place.size(), 2):
			_ART.write(_panel, place[line], Vector2(middle, 58.0 + line * 19.0), 18 if line == 0 else 15, room, _ART.INK)
	var hub := _HUB
	_ICONS.draw_line_mark(_panel, _facts["line"] as Texture2D, Vector2(ribbon.end.x - 19.0, ribbon.get_center().y), 27.0)
	if not _pointing:
		var picture := _facts["picture"] as Texture2D
		_ART.medal(_panel, hub, 44.0, tint.lightened(0.4), null if _reel.ready_to_show() else picture, 0.0 if picture != null else 0.3)
		if picture == null:
			_ART.write(_panel, "!", hub, 50, 60.0, _ART.GOLD.lightened(0.2), _ART.INK, 10)
		return
	_ART.medal(_panel, hub, 44.0, tint)
	for mark: int in 8:
		var way := Vector2.RIGHT.rotated(mark * PI / 4.0)
		_panel.draw_line(hub + way * 27.0, hub + way * 31.5, Color(1.0, 1.0, 1.0, 0.6), 2.5, true)
	_panel.draw_set_transform(hub, _spin)
	_panel.draw_texture_rect(_ARROW_TEX, Rect2(-24.0, -24.0, 48.0, 48.0), false)
	_panel.draw_set_transform(Vector2.ZERO)


## Where the tracked task wants the toon to walk. A task that can be done
## right here, or a friend or phone task, leaves the arrow hidden.
func _goal_for(card: Dictionary, scene: Node, here: int) -> Vector3:
	_at_npc = false
	var events := scene.get_node_or_null("TaskEvents")
	if events != null:
		var spot: Vector3 = events.call("point_for", int(card.get("id", 0)))
		if spot.is_finite():
			return spot
	var kind := String(card.get("kind", ""))
	var the_ready := bool(card.get("ready", false))
	if kind == "bounty":
		return _bounty_point(card, scene, here)
	if the_ready or kind == "visit" or kind == "deliver" or kind == "track":
		return _turn_in_point(card, scene, here)
	if kind == "trolley":
		var car := scene.find_child("trolley_car", true, false) as Node3D
		return car.global_position if car != null else _MISS
	if kind in ["friend", "phone"] or _PLAYS.has(kind):
		return _MISS
	if (card.get("zones", []) as Array).has(here):
		return _MISS
	var need_zone := int(card.get("zone", 0))
	var need_hood := int(card.get("hood", 0))
	if kind == "fish" and _fish_here(here, need_zone, need_hood):
		return _MISS
	if kind != "fish" and _task_here(here, need_zone, need_hood):
		return _MISS
	var dest := need_zone if need_zone != 0 else need_hood
	if dest == 0:
		return _nearest_street(scene, here)
	return _tunnel_toward(scene, here, dest)


## A Bounty leads to its boss. One that was won leads to the nearer one of the Bounty Board
## and Toon HQ.
func _bounty_point(card: Dictionary, scene: Node, here: int) -> Vector3:
	if bool(card["ready"]):
		var office := _turn_in_point(card, scene, here)
		var board := scene.get_node_or_null("BountyBoard") as Node3D
		if board == null:
			return office
		var player := _player_flat(scene)
		if office.is_finite() and _flat_gap(office, player) < _flat_gap(board.global_position, player):
			return office
		_at_npc = false
		return board.global_position
	var visit := scene.get_node_or_null("CogBuilding")
	if visit != null and bool(visit.call("inside")):
		return _MISS
	var boss := String(card["boss"])
	var home: Dictionary = _BOSSES.of(_BOSSES.place_of(boss))
	var zone := int(home.get("zone", _BOSS_ZONES.get(boss, 0)))
	if zone == 0 or here == 0:
		return _MISS
	if String(home.get("slug", "")) == _BOSSES.HALL and _PLACES.is_toon_hall(scene.scene_file_path):
		_at_npc = true
		return (scene as Node3D).to_global(_HATCH.FOOT)
	if here != zone:
		return _tunnel_toward(scene, here, _next_place(here, zone))
	if home.is_empty():
		return _MISS
	var key := [scene.get_instance_id(), boss]
	if key != _den_for and String(home.get("slug", "")) == _BOSSES.HALL:
		var hall := _HALL.find_building(scene)
		if hall == null:
			return _MISS
		_den_for = key
		_den = _HALL.outside_drop(hall, _HALL.find_exterior_door(hall))["point"]
	elif key != _den_for:
		var shop := _DOOR.find_for_zone(int(home["shop"]))
		if shop == null or not shop.is_inside_tree():
			return _MISS
		_den_for = key
		_den = _DOOR.outside_drop(shop, _DOOR.find_exterior_door(shop))["point"]
	return _den


## The next street or playground on the shortest way there.
func _next_place(here: int, there: int) -> int:
	here = _LINKS.branch_of(here)
	if _way[0] == here and _way[1] == there:
		return _way[2]
	# From the far end back, so each place that is found knows which way to go.
	var toward: Dictionary[int, int] = {there: there}
	var queue: Array[int] = [there]
	while not queue.is_empty() and not toward.has(here):
		var place: int = queue.pop_front()
		for near: int in _LINKS._EXITS.get(place, []):
			if not toward.has(near):
				toward[near] = place
				queue.append(near)
	_way = [here, there, toward.get(here, there)]
	return _way[2]


func _turn_in_point(card: Dictionary, scene: Node, here: int) -> Vector3:
	var npc_id := int(card.get("npc", 0))
	var npc := _npc_at(scene, npc_id)
	if npc != null:
		_at_npc = true
		return npc.global_position
	var turn := String(card.get("turn_in", ""))
	if turn == "hq" or npc_id == 0 or npc_id == 1000:
		if _PLACES.has_officers(scene.scene_file_path):
			var officer := _nearest_officer(scene)
			if officer == null:
				return _MISS
			_at_npc = true
			return officer.global_position
		# The landmark root sits at the playground origin. The doors are on the
		# building, and a toon in another zone has to be walked there tunnel by tunnel.
		var step := _LINKS.hq_step(here)
		if step == 0:
			return _MISS
		if _LINKS.branch_of(here) == step:
			return _hq_door_point(scene)
		return _tunnel_toward(scene, here, step)
	if turn.is_valid_int():
		var zone := int(turn)
		var building := _DOOR.find_for_zone(zone)
		if building != null and is_instance_valid(building):
			var door := _DOOR.find_exterior_door(building)
			if door != null:
				return door.global_position
			return building.global_position
		return _tunnel_toward(scene, here, _LINKS.branch_of(zone))
	return _MISS


func _task_here(here: int, need_zone: int, need_hood: int) -> bool:
	if not _on_street(here):
		return false
	if need_zone == 0 and need_hood == 0:
		return true
	if need_zone != 0:
		return here == need_zone or _LINKS.branch_of(here) == need_zone
	return _LINKS.hood_of(here) == need_hood


func _fish_here(here: int, need_zone: int, need_hood: int) -> bool:
	if here == 0:
		return false
	if need_zone == 0 and need_hood == 0:
		return true
	if need_zone != 0:
		return here == need_zone or _LINKS.branch_of(here) == need_zone
	return _LINKS.hood_of(here) == need_hood


func _on_street(here: int) -> bool:
	if here == 0:
		return false
	return _LINKS.branch_of(here) != _LINKS.hood_of(here)


func _npc_at(scene: Node, npc_id: int) -> Node3D:
	if npc_id == 0:
		return null
	if is_instance_valid(_npc_scene) and _npc_scene == scene and _npc_id == npc_id:
		if _npc != null and is_instance_valid(_npc):
			return _npc
		# Looking through the whole place takes a while, and most of the time they are not in it.
		if Time.get_ticks_msec() < _npc_again:
			return null
	else:
		_npc_misses = 0
	_npc_scene = scene
	_npc_id = npc_id
	_npc = null
	for node in scene.find_children("*", "StaticBody3D", true, false):
		if int(node.get_meta("npc_id", 0)) != npc_id:
			continue
		_npc = node as Node3D
		_npc_misses = 0
		return _npc
	_npc_misses += 1
	_npc_again = Time.get_ticks_msec() + mini(_npc_misses * 250, 3000)
	return null


## Any HQ officer can take the hand-in. The closest one is the one to walk to.
func _nearest_officer(scene: Node) -> Node3D:
	var player := scene.get_node_or_null("Player") as Node3D
	var best: Node3D = null
	var best_gap := INF
	for node in scene.find_children("Officer*", "StaticBody3D", true, false):
		var body := node as Node3D
		if player == null:
			return body
		var flat := Vector2(body.global_position.x - player.global_position.x, body.global_position.z - player.global_position.z)
		var gap := flat.length_squared()
		if gap < best_gap:
			best_gap = gap
			best = body
	return best


## The closer of the two outdoor doors. The DNA root is not that doorway.
func _hq_door_point(scene: Node) -> Vector3:
	var building := _hq_at(scene)
	if building == null:
		return _MISS
	var player := _player_flat(scene)
	var best := _MISS
	var best_gap := INF
	if _hq_doors.is_empty():
		for index in 2:
			var found := _HQ.find_exterior_door(building, index)
			if found != null:
				_hq_doors.append(found)
	for door: Node3D in _hq_doors:
		var gap := _flat_gap(door.global_position, player)
		if gap < best_gap:
			best = door.global_position
			best_gap = gap
	return best


func _hq_at(scene: Node) -> Node3D:
	if is_instance_valid(_hq_scene) and _hq_scene == scene:
		if _hq != null and is_instance_valid(_hq):
			return _hq
		return null
	_hq_scene = scene
	_hq_doors.clear()
	_hq = _HQ.find_building(scene)
	return _hq


func _tunnel_toward(scene: Node, here: int, dest: int) -> Vector3:
	var dest_branch := _LINKS.branch_of(dest)
	var dest_hood := _LINKS.hood_of(dest)
	if here != 0 and _LINKS.branch_of(here) == dest_branch:
		return _MISS
	var player := _player_flat(scene)
	var exact: Node3D = null
	var hood_hit: Node3D = null
	var exact_gap := INF
	var hood_gap := INF
	for link in _tunnels_of(scene):
		if not is_instance_valid(link):
			continue
		var zone := _tunnel_zone(String(link.name))
		if zone == 0:
			continue
		var gap := _flat_gap(_mouth(link), player)
		if _LINKS.branch_of(zone) == dest_branch and gap < exact_gap:
			exact = link
			exact_gap = gap
		elif _LINKS.hood_of(zone) == dest_hood and gap < hood_gap:
			hood_hit = link
			hood_gap = gap
	var chosen := exact if exact != null else hood_hit
	if chosen == null:
		chosen = _raw_shaft(scene, dest_branch)
	if chosen == null and dest_branch == 20000:
		var gate := scene.find_child("Gate_hideout_in", true, false) as Node3D
		if gate != null:
			return gate.global_position
	if chosen == null:
		# It is farther than the next tunnel, so the arrow leads there one tunnel at a time.
		var step := _LINKS.step_toward(here, dest) if here != 0 else 0
		if step != 0 and step != dest_branch:
			return _tunnel_toward(scene, here, step)
		return _MISS
	return _mouth(chosen)


## Cashbot and Lawbot keep the model's shaft name. Sellbot and Bossbot are
## renamed to linktunnel_ before this runs.
func _raw_shaft(scene: Node, dest_branch: int) -> Node3D:
	var file := scene.scene_file_path.get_file()
	var wanted := ""
	if file == "cashbot_trainyard.tscn" and dest_branch == 9200:
		wanted = "LinkTunnel1"
	elif file == "lawbot_courtyard.tscn" and dest_branch == 3300:
		wanted = "LinkTunnel1"
	if wanted.is_empty():
		return null
	return scene.find_child(wanted, true, false) as Node3D


func _nearest_street(scene: Node, here: int) -> Vector3:
	var hood := _LINKS.hood_of(here) if here != 0 else 0
	var player := _player_flat(scene)
	var best: Node3D = null
	var best_gap := INF
	for link in _tunnels_of(scene):
		if not is_instance_valid(link):
			continue
		var zone := _tunnel_zone(String(link.name))
		if zone == 0 or _LINKS.branch_of(zone) == _LINKS.hood_of(zone):
			continue
		if hood != 0 and _LINKS.hood_of(zone) != hood:
			continue
		var gap := _flat_gap(_mouth(link), player)
		if gap < best_gap:
			best = link
			best_gap = gap
	if best == null:
		return _MISS
	return _mouth(best)


func _tunnels_of(scene: Node) -> Array[Node3D]:
	if is_instance_valid(_tunnel_scene) and _tunnel_scene == scene:
		return _tunnels
	_tunnel_scene = scene
	_tunnels.clear()
	_mouths.clear()
	_gather_tunnels(scene)
	return _tunnels


func _gather_tunnels(node: Node) -> void:
	var node_name := String(node.name)
	if node is Node3D and node_name.begins_with("linktunnel_"):
		_tunnels.append(node as Node3D)
	for child in node.get_children():
		_gather_tunnels(child)


## A tunnel's own node can sit far from the tunnel, so the arrow aims at the mouth inside it.
func _mouth(link: Node3D) -> Vector3:
	var id := link.get_instance_id()
	if not _mouths.has(id):
		var origin := _LINKS.origin_under(link)
		_mouths[id] = origin.global_position if origin != null else link.global_position
	return _mouths[id]


func _tunnel_zone(node_name: String) -> int:
	var body := node_name.trim_prefix("linktunnel_")
	for part in body.split("_"):
		if part.is_valid_int():
			return int(part)
	return 0


func _player_flat(scene: Node) -> Vector2:
	var body := scene.get_node_or_null("Player") as Node3D
	if body == null:
		return Vector2.ZERO
	return Vector2(body.global_position.x, body.global_position.z)


func _flat_gap(point: Vector3, player: Vector2) -> float:
	return Vector2(point.x, point.z).distance_squared_to(player)


func _task_facts(card: Dictionary) -> Dictionary:
	var caption := String(card.get("caption", ""))
	if caption.is_empty():
		return {}
	var parts: PackedStringArray = []
	var building := String(card.get("building", ""))
	var location := String(card.get("location", ""))
	var the_ready := bool(card.get("ready", false))
	var goal := int(card.get("goal", 1))
	var counts := goal > 1 or bool(card.get("show_count", false))
	if String(card.get("kind", "")) == "bounty":
		return _bounty_facts(card)
	if the_ready:
		var who := String(card.get("return_name", ""))
		if who.is_empty():
			who = "an HQ Officer"
		parts.append("Return to " + who)
	else:
		var kind := String(card.get("kind", ""))
		var where := String(card.get("brief", card.get("where", "")))
		if bool(card.get("urgent", false)):
			parts.append(where)
		elif kind != "visit" and kind != "track" and not where.is_empty() and where != building:
			parts.append(where)
	# Where to hand it in only matters once the work is done, or when that is the task.
	if parts.is_empty() or the_ready or bool(card.get("urgent", false)):
		if not building.is_empty():
			parts.append(building)
		var area: PackedStringArray = []
		var street := _street_name(location)
		if not street.is_empty():
			area.append(street)
		var playground := _playground_name(location)
		if not playground.is_empty() and playground != "Any Neighborhood":
			area.append(playground)
		if the_ready and parts.size() > 1:
			area.insert(0, parts[1])
			parts.resize(1)
		if not area.is_empty():
			parts.append(", ".join(area))
	var held: Dictionary = _WATCH.look(card)
	return {
		"title": caption,
		"place": parts,
		"coming": int(_fight_shown.call("task_due", card)) if _fight_shown != null else 0,
		"picture": _ICONS.of(card),
		"line": _ICONS.line(card),
		"done": int(card.get("progress", 0)),
		"goal": goal if counts else 0,
		"ready": the_ready,
		"taken": _WATCH.brief(held) if not held.is_empty() else "",
	}


func _bounty_facts(card: Dictionary) -> Dictionary:
	var the_ready := bool(card["ready"])
	var place: PackedStringArray = [String(card["where"])]
	if the_ready:
		place = ["Return to a Bounty Board", "or an HQ Officer"]
	elif String(card["rule_words"]) != "":
		place.append(String(card["rule_words"]))
	return {
		"title": card["caption"], "place": place, "coming": 0, "picture": _ICONS.of(card), "done": 0, "goal": 0, "ready": the_ready,
	}


## Loopy Lane counts. "Playground" and "Any Street" do not.
func _street_name(location: String) -> String:
	var bits := location.split("\n", false)
	if bits.is_empty():
		return ""
	var street := String(bits[0])
	if street == "Playground" or street == "Any Street" or street == _playground_name(location):
		return ""
	return street


## The neighborhood, not the extra "Playground" street line.
func _playground_name(location: String) -> String:
	var bits := location.split("\n", false)
	for i in range(bits.size() - 1, -1, -1):
		var line := String(bits[i])
		if line != "Playground" and line != "Any Street":
			return line
	return ""
