extends Control

## The round picture on a ToonTask that several things would finish. It slowly slides through
## them: the gags this Toon can use, the Cogs, the departments, or the bosses this Toon has
## met. A task about one thing keeps its one picture.

signal filled

const _PARTS := preload("res://scenes/quests/taskline/task_parts.gd")
const _ODDS := preload("res://scenes/quests/taskline/street_odds.gd")
const _ICONS := preload("res://scenes/quests/task_icons.gd")
const _FACES := preload("res://scenes/cogs/cog_faces.gd")
## Kinds that can be about certain Cogs, and kinds that can be about certain gags.
const _COGS: Array[String] = ["cog", "skelecog", "revive", "v3", "laser", "waiter", "hit", "damage", "follow", "listen"]
const _GAGS: Array[String] = ["exp", "use", "hit", "damage", "aim", "win", "heal", "cog", "skelecog", "revive", "v3", "laser", "waiter"]
## Seconds a picture stays, and seconds the next one takes to slide in.
const _HOLD := 2.2
const _SLIDE := 0.7
## Fades a picture out at the rim of its medal, so it never slides over the words.
const _ROUND := """shader_type canvas_item;
uniform float side = 40.0;
varying vec2 spot;
void vertex() {
	spot = VERTEX / side - vec2(0.5);
}
void fragment() {
	COLOR.a *= 1.0 - smoothstep(0.55, 0.61, length(spot));
}
"""
static var _shader: Shader

var _task: Dictionary = {}
var _holder := false
## What to show. A name in here is a Cog or boss whose picture may still have to be taken.
var _list: Array = []
var _pictures: Array[Texture2D] = []
var _turn := -1


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = false
	if _shader == null:
		_shader = Shader.new()
		_shader.code = _ROUND
	var mask := ShaderMaterial.new()
	mask.shader = _shader
	material = mask


## True when this task has pictures to show. The usual one has to stay away then. Pictures
## that are not ready yet send `filled` once they are. holder is for the right side of a
## poster, which shows who has the lost item.
func show_task(task: Dictionary, holder := false) -> bool:
	_task = task
	_holder = holder
	_list = wanted(task, holder)
	_pictures.clear()
	visible = false
	_fill()
	return ready_to_show()


func ready_to_show() -> bool:
	return not _pictures.is_empty()


## side is the size of the picture, around the middle of its medal.
func place(hub: Vector2, side: float) -> void:
	size = Vector2.ONE * side
	position = hub - size * 0.5
	(material as ShaderMaterial).set_shader_parameter("side", maxf(side, 1.0))
	queue_redraw()


## Everything that would count for what is left of this task, or nothing when that is only
## one thing. The gag itself is always worth showing, since a Cog says nothing about it.
static func wanted(task: Dictionary, holder := false, loadout: ToonLoadout = null) -> Array:
	var found: Array = []
	if task.is_empty() or bool(task.get("ready", false)):
		return found
	var about_gags := false
	var parts := _open_parts(task)
	if holder:
		parts = parts.slice(0, 1)
	for part: Dictionary in parts:
		# The picture would give the answer away.
		if bool(part.get("riddle", false)):
			return []
		var kind := String(part.get("kind", ""))
		if holder != (kind == "recover"):
			if not holder:
				_add(found, [_ICONS.PACKAGE])
			continue
		var mine := _cogs_for(part, kind)
		if kind in _GAGS:
			var tracks: Variant = _tracks_for(part, kind, task)
			if tracks != null:
				if loadout == null:
					loadout = ToonLoadout.in_play()
				var gags := _gags_for(tracks, loadout)
				about_gags = about_gags or not gags.is_empty()
				mine.append_array(gags)
		if kind == "miniboss" or kind == "megaboss":
			mine = CogGallery.met_bosses(kind == "megaboss")
		if mine.is_empty():
			var still := _ICONS.of({"kind": kind})
			mine = [still] if still != null else []
		_add(found, mine)
	return found if about_gags or (found.size() > 1 and not _one_thing(parts)) else []


## "Take Back a Sellbot Building" is about one thing, though it has two pictures. Every Field
## Office has the same picture, so those show their department too.
static func _one_thing(parts: Array) -> bool:
	var first: Dictionary = parts[0]
	if String(first["kind"]) == "field":
		return false
	for part: Dictionary in parts:
		if String(part.get("dept", "")).length() != 1 or part["dept"] != first.get("dept") or part["kind"] != first["kind"]:
			return false
	return true


static func _add(found: Array, more: Array) -> void:
	for one: Variant in more:
		if not found.has(one):
			found.append(one)


## The steps a Toon can work on now. An old-style task is one step by itself.
static func _open_parts(task: Dictionary) -> Array:
	if not task.has("parts"):
		return [task]
	var more := _PARTS.kept(task, task.get("more"))
	var open: Array = []
	for index: int in (task["parts"] as Array).size():
		# The first step of these only counts Cogs of any sort, for the ones that come after.
		if index == 0 and String(task.get("mode", "")) == _PARTS.COVER:
			continue
		if _PARTS.is_open(task, more, index):
			open.append(task["parts"][index])
	return open


## The heads of the Cogs a step names, or the emblems of its departments.
static func _cogs_for(part: Dictionary, kind: String) -> Array:
	var found: Array = []
	if not (kind in _COGS or kind in ["recover", "building", "field"]):
		return found
	for code: String in _ODDS.codes_of(part):
		found.append("cog_" + code)
	var depts := String(part.get("dept", ""))
	if not found.is_empty() or depts.is_empty():
		return found
	# A building, a Field Office or a Skelecog keeps its own picture beside the departments.
	if not kind in ["cog", "recover", "hit", "damage", "follow", "listen"]:
		found.append(_ICONS.of({"kind": kind}))
	for letter in depts:
		found.append(_ICONS.dept(letter))
	return found


## The gag tracks a step asks for. An empty list is any track, and null is no gags at all.
static func _tracks_for(part: Dictionary, kind: String, task: Dictionary) -> Variant:
	if kind == "heal":
		return [ToonLoadout.TOON_UP]
	if part.has("newest"):
		var newest: Variant = task.get("newest_track")
		if not newest is Callable:
			return null
		var track := int((newest as Callable).call())
		return [] if track < 0 else [track]
	var tracks: Array = []
	if part.has("then"):
		tracks.append(int(part["then"]))
	for key: String in ["tracks", "finish", "uses"]:
		for track: Variant in part.get(key, []):
			tracks.append(int(track))
	if part.has("only"):
		tracks.append(int(part["only"]))
	if tracks.is_empty() and int(part.get("gag_track", -1)) >= 0:
		tracks.append(int(part["gag_track"]))
	return tracks if not tracks.is_empty() or kind in ["exp", "use"] else null


## One track shows each gag the Toon has in it. Any track shows the best gag of each one,
## or it would take minutes to go around.
static func _gags_for(tracks: Array, loadout: ToonLoadout) -> Array:
	var found: Array = []
	var any := tracks.is_empty()
	for track: int in (range(ToonLoadout.TRACK_COUNT) if any else tracks):
		var mine: Array = []
		for level in ToonLoadout.LEVEL_COUNT:
			if loadout.gag_usable(track, level):
				mine.append(BattleMenu.icon_for(track, level))
		found.append_array(mine.slice(-1) if any else mine)
	return found


## Turns the list into pictures. All of them have to be ready, so none joins in halfway.
func _fill() -> void:
	var ready_now: Array[Texture2D] = []
	for one: Variant in _list:
		if one is Texture2D:
			ready_now.append(one)
			continue
		var face := _FACES.kept(one)
		if face != null:
			ready_now.append(face)
		elif not _FACES.missing(one):
			return
	_pictures = ready_now
	visible = not _pictures.is_empty()


## Every picture goes by the same clock, so a card and its poster show the same one.
func _process(_delta: float) -> void:
	if _list.is_empty() or not (get_parent() as CanvasItem).is_visible_in_tree():
		return
	if _pictures.is_empty():
		for one: Variant in _list:
			if one is String:
				_FACES.ask(one)
		_fill()
		if ready_to_show():
			filled.emit()
		return
	var now := Time.get_ticks_msec() / 1000.0
	var turn := floori(now / (_HOLD + _SLIDE))
	if turn != _turn:
		_turn = turn
		# A gag the Toon has just unlocked joins in on the next turn.
		var fresh := wanted(_task, _holder)
		if not fresh.is_empty():
			_list = fresh
			_fill_more()
		queue_redraw()
	elif _pictures.size() > 1 and fmod(now, _HOLD + _SLIDE) > _HOLD:
		queue_redraw()


## Somebody new on the list has their picture taken while the others keep going.
func _fill_more() -> void:
	for one: Variant in _list:
		if one is String:
			_FACES.ask(one)
	var shown := visible
	_fill()
	visible = shown


func _draw() -> void:
	if _pictures.is_empty():
		return
	var now := Time.get_ticks_msec() / 1000.0
	var at := floori(now / (_HOLD + _SLIDE)) % _pictures.size()
	var slid := smoothstep(_HOLD, _HOLD + _SLIDE, fmod(now, _HOLD + _SLIDE)) if _pictures.size() > 1 else 0.0
	_picture(_pictures[at], -slid, 1.0 - slid)
	if slid > 0.0:
		_picture(_pictures[(at + 1) % _pictures.size()], 1.0 - slid, slid)


## across is 0 in the middle, and 1 or -1 where a picture comes in or goes out.
func _picture(art: Texture2D, across: float, solid: float) -> void:
	var shape := art.get_size()
	var fit := shape * (size.x / maxf(maxf(shape.x, shape.y), 1.0)) * lerpf(0.7, 1.0, solid)
	var hub := size * 0.5 + Vector2(across * size.x * 0.62, 0.0)
	draw_texture_rect(art, Rect2(hub - fit * 0.5, fit), false, Color(1.0, 1.0, 1.0, solid))
