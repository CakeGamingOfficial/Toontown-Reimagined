extends Control

## Watches for new achievements and activity levels, and shows each one on a card that slides in under the top of
## the screen. It waits until the Toon is out of a battle, and while a question or the book is open. The Shticker Book owns it.

const _LIST := preload("res://scenes/achievements/achievements.gd")
const _PICTURE := preload("res://scenes/achievements/achievement_art.gd")
const _LEVELS := preload("res://scenes/activities/activity_levels.gd")
const _LEVEL_ART := preload("res://scenes/activities/level_art.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _SOUND := preload("res://assets/audio/sfx/GUI_achievement.ogg")
const _EVERY := 2.0
const _STAY := 4.5
const _SLIDE := 0.35
## More than this at once, and they share one card.
const _MOST := 3

var tasks: ToonTasks
var loadout: ToonLoadout
var _next := _EVERY
var _queue: Array[Dictionary] = []
var _shown := {}
## A card to drag around while the pieces of the screen are being moved.
var _sample := false
var _age := 0.0
var _area := Rect2()
var _voice := AudioStreamPlayer.new()


func _init() -> void:
	name = "AchievementPop"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 30
	_voice.stream = _SOUND
	_voice.volume_db = -6.0
	add_child(_voice)


func _busy() -> bool:
	var scene := get_tree().current_scene
	var toon := scene.get_node_or_null("PlaygroundToon") if scene != null else null
	return toon == null or bool(toon.get("_battle_hold"))


## A question near the top of the screen, or the open book, would be under the card.
func _covering() -> bool:
	var book := get_parent() as ShtickerBook
	var friends := book.get_parent().get_node_or_null("FriendsList") as FriendsList if book != null else null
	return (book != null and book.is_open()) or (friends != null and friends.asking())


func _process(delta: float) -> void:
	visible = not _covering()
	if not visible:
		return
	var wanted := _UI.moving and _UI.moving_page == 1
	if wanted or _sample:
		_sample = wanted
		queue_redraw()
		return
	if not _shown.is_empty():
		_age += delta
		if _age > _STAY + _SLIDE * 2.0:
			_shown = {}
		queue_redraw()
	_next -= delta
	if _next > 0.0:
		return
	_next = _EVERY
	if tasks == null or loadout == null or not tasks.book_ready() or _busy():
		return
	var fresh := _LIST.look(tasks, loadout)
	if fresh.size() > _MOST:
		_queue.append({"title": "%d Achievements!" % fresh.size(), "words": "See them all in your Shticker Book", "art": "res://assets/gui/quests/icons/laff.png", "tint": _ART.GOLD})
	else:
		_queue.append_array(fresh)
	_LEVELS.settle()
	for news: Dictionary in _LEVELS.take_news():
		var laff := int(news["laff"])
		_queue.push_front({"head": "Level Up!", "title": "%s Level %d" % [_LEVELS.NAMES[news["which"]], news["level"]], "words": "+%d Laff Point%s!" % [laff, "" if laff == 1 else "s"] if laff > 0 else "See your levels in the Shticker Book", "art": (_LEVEL_ART.PICTURES[news["which"]] as Texture2D).resource_path, "tint": _LEVEL_ART.TINTS[news["which"]]})
	if _shown.is_empty() and not _queue.is_empty():
		_shown = _queue.pop_front()
		_age = 0.0
		_voice.play()


## Where the card is, for Move Screen Items. Empty when there is none.
func screen_rect() -> Rect2:
	return get_global_transform() * _area if is_visible_in_tree() and _sample else Rect2()


## Off the edge of the screen closest to where the card sits, which is the top until it is moved.
func _off_screen(area: Rect2, gap: float) -> Vector2:
	var above := Vector2(area.position.x, -area.size.y - gap)
	if not _UI.was_moved("achievements"):
		return above
	var ways: Array[Vector2] = [above, Vector2(area.position.x, size.y + gap), Vector2(-area.size.x - gap, area.position.y), Vector2(size.x + gap, area.position.y)]
	ways.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(area.position) < b.distance_to(area.position))
	return ways[0]


## In the middle, but under a message from the game and to the left of an open Friends list.
func _seat(box: Vector2, k: float) -> Vector2:
	var hud := get_parent().get_parent()
	var spot := Vector2((size.x - box.x) * 0.5, size.y * 0.15)
	# A card that was moved stays right where it was put.
	if _sample or _UI.was_moved("achievements"):
		return _UI.moved("achievements", spot, box, size)
	var note := hud.get_node_or_null("GameNotice") as Control
	if note != null and note.visible:
		spot.y = maxf(spot.y, note.position.y + note.size.y + 12.0 * k)
	# A fish that was just caught is looked at in the middle, so this goes beside it.
	for fish: Control in get_tree().get_nodes_in_group("catch_card"):
		if fish.is_visible_in_tree():
			spot.x = maxf(fish.position.x - box.x - 24.0 * k, 12.0 * k)
	var friends := hud.get_node_or_null("FriendsList") as FriendsList
	if friends != null:
		spot = friends.clear_spot(Rect2(spot, box), 12.0 * k)
	return spot


func _draw() -> void:
	if _shown.is_empty() and not _sample:
		return
	var card := _shown if not _shown.is_empty() else {"title": "Your Achievements", "words": "New ones will show up here", "art": "res://assets/gui/quests/icons/laff.png", "tint": _ART.GOLD}
	var k := clampf(size.y / 640.0, 0.7, 2.5)
	var box := Vector2(330.0, 84.0) * k
	var in_view := minf(smoothstep(0.0, _SLIDE, _age), 1.0 - smoothstep(_STAY + _SLIDE, _STAY + _SLIDE * 2.0, _age))
	var area := Rect2(_seat(box, k), box)
	if not _sample:
		area.position = _off_screen(area, 20.0 * k).lerp(area.position, in_view)
	_area = area
	var tint: Color = card["tint"]
	_ART.card(self, area, 18.0 * k, _ART.GOLD, 5.0 * k)
	var hub := area.position + Vector2(46.0, 42.0) * k
	_ART.medal(self, hub, 31.0 * k, tint.lightened(0.35), null, 0.0)
	_PICTURE.draw(self, String(card["art"]), hub, 42.0 * k)
	var left := area.position.x + 88.0 * k
	var wide := box.x - 104.0 * k
	var y := area.position.y
	_ART.write(self, String(card.get("head", "Rare Achievement Earned!" if bool(card.get("rare", false)) else "Achievement Earned!")), Vector2(left, y + 19.0 * k), int(14.0 * k), wide, Color(0.85, 0.4, 0.05), Color.TRANSPARENT, 0, 0.0)
	_ART.write(self, String(card["title"]), Vector2(left, y + 41.0 * k), int(22.0 * k), wide, _ART.INK, Color.TRANSPARENT, 0, 0.0)
	_ART.write(self, String(card["words"]), Vector2(left, y + 63.0 * k), int(14.0 * k), wide, Color(_ART.INK, 0.8), Color.TRANSPARENT, 0, 0.0)
