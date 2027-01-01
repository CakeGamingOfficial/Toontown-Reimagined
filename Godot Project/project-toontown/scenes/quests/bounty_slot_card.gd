extends "res://scenes/quests/task_slot_card.gd"

## One of the three Bounties along the bottom of the ToonTasks page. They are picked at a
## Bounty Board, so this only shows them: who is wanted, the challenge of a weekly one, what it
## pays in jellybeans and Bounty Badges, and how long it lasts. A click follows it with the
## arrow. The words come from ToonTasks.bounty_card.

const _BOUNTIES := preload("res://scenes/quests/bounties.gd")
const _BOUNTY_TINTS: Dictionary = {
	"b_day": Color(0.92, 0.4, 0.2),
	"b_week": Color(0.08, 0.62, 0.66),
	"b_mega": Color(0.58, 0.34, 0.86),
}

var _state := ""


func show_bounty(card: Dictionary, tracked: bool) -> void:
	_slot = String(card["slot"])
	_task = card
	_state = String(card["state"])
	_tracked = tracked and _state != "done"
	# There is no room on the card for the whole challenge, or for where the boss is.
	if _state in ["going", "rest"]:
		tooltip_text = "\n".join(PackedStringArray([card["where"], card["rule_sentence"]])).strip_edges()


func layout(card: Vector2) -> void:
	size = card
	queue_redraw()


func _time_left() -> int:
	return _BOUNTIES.time_left(_slot)


func _gui_input(event: InputEvent) -> void:
	if _state in ["going", "ready", "rest"]:
		super(event)


func _draw() -> void:
	var tall := size.y
	if tall < 20.0:
		return
	var the_ready := _state == "ready"
	var tint: Color = _GREEN if the_ready else _BOUNTY_TINTS[_slot]
	var edge := tall * 0.036
	var area := Rect2(Vector2.ONE * edge, size - Vector2.ONE * edge * 2.0)
	if _tracked:
		_ART.blob(self, area.grow(edge * 0.85), tall * 0.13, _ART.GOLD.lightened(0.3), Color(1.0, 0.65, 0.1))
	_ART.card(self, area, tall * 0.12, tint, edge)
	var band := Rect2(area.position + Vector2.ONE * edge, Vector2(area.size.x - edge * 2.0, tall * 0.23))
	_ART.blob(self, band, tall * 0.09, tint.lightened(0.3), tint.darkened(0.1))
	var picked := _state in ["going", "rest"]
	var name_room := band.size.x * (0.66 if picked else 0.92)
	var edge_px := maxi(int(tall * 0.05), 3)
	_ART.write(self, String(_task["headline"]), Vector2(band.position.x + band.size.x * 0.04, band.get_center().y), int(tall * 0.175), name_room, Color.WHITE, _ART.INK, edge_px, 0.0, ToonGui.sign_font())
	if picked:
		_ART.write(self, _wait_words() + " left", Vector2(band.end.x - tall * 0.06, band.get_center().y), int(tall * 0.125), band.size.x * 0.27, Color.WHITE, _ART.INK, edge_px, 1.0)
	var r := tall * 0.27
	var hub := Vector2(tall * 0.42, tall * 0.625)
	var middle := (tall * 0.76 + size.x - edge * 2.0) * 0.5
	var room := size.x - edge * 3.0 - tall * 0.78
	match _state:
		"locked":
			_ART.medal(self, hub, r, _GREY)
			_draw_lock(hub, r * 0.45)
			_lines(String(_task["words"]), Vector2(middle, tall * 0.63), int(tall * 0.125), room)
			return
		"empty":
			_ART.medal(self, hub, r, tint)
			_ART.write(self, "?", hub, int(tall * 0.4), size.x, Color.WHITE, _ART.INK, maxi(int(tall * 0.055), 3))
			_ART.write(self, String(_task["words"]), Vector2(middle, tall * 0.52), int(tall * 0.17), room, _ART.INK)
			_ART.write(self, "At any Bounty Board", Vector2(middle, tall * 0.74), int(tall * 0.125), room, _ART.INK)
			return
		"done":
			_ART.medal(self, hub, r, _GREEN)
			_draw_check(hub, r * 0.52)
			_ART.write(self, "All done!", Vector2(middle, tall * 0.5), int(tall * 0.17), room, _GREEN.darkened(0.3))
			_ART.write(self, "New Bounty in " + _wait_words(), Vector2(middle, tall * 0.74), int(tall * 0.125), room, _ART.INK)
			return
	_ART.medal(self, hub, r, tint.lightened(0.5), null, 0.0)
	var face := _ICONS.boss(String(_task["boss"]))
	if face != null:
		var shape := face.get_size()
		var fit := shape * (r * 1.5 / maxf(maxf(shape.x, shape.y), 1.0))
		draw_texture_rect(face, Rect2(hub - fit * 0.5, fit), false)
	var words := String(_task["words"])
	var under := String(_task["rule_words"])
	var ink := tint.darkened(0.5)
	if the_ready:
		words = String(_task["name"])
		under = "Bounty Board or HQ Officer"
		_draw_caught(hub, r)
	elif _state == "rest":
		words = "Win the challenge for the rest!"
	elif under == "":
		under = String(_task["where"])
		ink = _ART.INK
	# Held up by the hotkey the card is very flat, so the words use what height there is.
	var grow := 1.18 if tall < size.x * 0.33 else 1.0
	_ART.fit(self, words, Vector2(middle, tall * 0.42), int(tall * 0.145 * grow), room, _ART.INK)
	_ART.fit(self, under, Vector2(middle, tall * 0.61), int(tall * 0.125 * grow), room, ink)
	var strip := tall * 0.155 * grow
	var beans := Rect2(tall * 0.92, tall * 0.825 - strip * 0.5, tall * 0.62, strip)
	_RIBBON.draw(self, beans, "jellybeans", str(int(_task["prize"])))
	var many := int(_task["badges"])
	if _ICONS.badge() != null:
		_RIBBON.draw(self, Rect2(beans.end.x + tall * 0.36, beans.position.y, tall * 0.36, strip), "Bounty Badges", str(many))
	else:
		_ART.write(self, "%d Badge%s" % [many, "" if many == 1 else "s"], Vector2(beans.end.x + tall * 0.48, beans.get_center().y), int(strip * 0.85), tall * 0.6, _ART.INK)


## A stamp across the boss's face.
func _draw_caught(hub: Vector2, r: float) -> void:
	draw_set_transform(hub + Vector2(0.0, r * 0.25), deg_to_rad(-14.0))
	var tag := Rect2(-r * 1.08, -r * 0.3, r * 2.16, r * 0.6)
	_ART.shape(self, tag, r * 0.14, Color(1.0, 0.98, 0.9), Color(1.0, 0.93, 0.8), Color(0.86, 0.15, 0.15), r * 0.09)
	_ART.write(self, "CAUGHT!", Vector2.ZERO, int(r * 0.48), r * 1.9, Color(0.86, 0.15, 0.15), Color.TRANSPARENT, 0, 0.5, ToonGui.sign_font())
	draw_set_transform(Vector2.ZERO)
