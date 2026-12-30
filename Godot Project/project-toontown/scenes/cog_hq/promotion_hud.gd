extends CanvasLayer

## The promotion card in the corner of every Cog HQ facility: how many merits, Cogbucks,
## notices, stock options or schematics the suit has, how many the next promotion takes,
## what this trip has paid, and what the Cogs beaten since then are going to pay. Point at
## it for all five departments.

const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _DISGUISE := preload("res://scenes/shticker/disguise_page.gd")
const _BADGES: Array[Texture2D] = [
	preload("res://assets/gui/cogs/CorpIcon.png"), preload("res://assets/gui/cogs/LegalIcon.png"),
	preload("res://assets/gui/cogs/MoneyIcon.png"), preload("res://assets/gui/cogs/SalesIcon.png"),
	preload("res://assets/gui/cogs/ProtoIcon.png"),
]
const _MONEY: PackedStringArray = ["Stock Options", "Jury Notices", "Cogbucks", "Merits", "Schematics"]
const _COLORS: Array[Color] = [
	Color(0.8, 0.45, 0.2), Color(0.25, 0.48, 0.92), Color(0.16, 0.66, 0.36),
	Color(0.85, 0.26, 0.45), Color(0.45, 0.45, 0.85),
]
const _FILES: Dictionary = {
	"sellbot_factory": 3, "cashbot_mint": 2, "lawbot_office": 1, "bossbot_course": 0,
	"protobot_blueprint": 4, "protobot_works": 4, "protobot_chamber": 4, "protobot_concept": 4,
}
const _INK := Color(0.16, 0.12, 0.3)
const _GOLD := Color(1.0, 0.8, 0.15)
const _TUBE := Rect2(16.0, 70.0, 218.0, 17.0)
const _SIZE := Vector2(250.0, 116.0)
const _ROW := 25.0
const _READ_EVERY := 0.25

var toon: Node
var dept := 0

var _card: Control
var _wait := 0.0
var _have := 0
var _need := 0
var _paid := 0
var _coming := 0
var _parts := Vector2i.ZERO
var _whole := false
var _open := false
var _shown := 0.0
var _hop := 0.0
var _rows: Array[Dictionary] = []


static func place(owner_toon: Node) -> void:
	var host := owner_toon.get_parent()
	if host == null or owner_toon.get_node_or_null("PromotionHud") != null:
		return
	var file := host.scene_file_path.get_file().get_basename()
	if not _FILES.has(file):
		return
	var card := (load("res://scenes/cog_hq/promotion_hud.gd") as GDScript).new() as CanvasLayer
	card.name = "PromotionHud"
	card.set("toon", owner_toon)
	card.set("dept", _FILES[file])
	owner_toon.add_child(card)


func _ready() -> void:
	layer = 2
	_card = Control.new()
	_card.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_card.mouse_filter = Control.MOUSE_FILTER_PASS
	_card.draw.connect(_draw_card)
	_card.mouse_entered.connect(_look.bind(true))
	_card.mouse_exited.connect(_look.bind(false))
	add_child(_card)
	_read()
	_shown = _have


func screen_rect() -> Rect2:
	if not visible:
		return Rect2()
	var grow := _card.get_viewport_rect().size.y / 720.0
	return Rect2(_card.position - Vector2(_card.size.x * (grow - 1.0), 0.0), _SIZE * grow)


func _look(over: bool) -> void:
	_open = over
	_read()


## The friends list and the Toon cards use the same corner, so this waits for them.
func _friends_out() -> bool:
	var hud := toon.call("_hud") as Node
	for called: String in ["FriendsList", "ToonAvatarPanel"]:
		var piece := hud.get_node_or_null(called) if hud != null else null
		if piece != null and bool(piece.call("showing")):
			return true
	return false


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_read()
	var book: Variant = toon.get("_book")
	visible = not bool(toon.get("_filming")) and not (is_instance_valid(book) and bool((book as Object).call("is_open"))) and not _friends_out()
	var view := _card.get_viewport_rect().size
	var grow := view.y / 720.0
	_hop = maxf(_hop - delta * 2.5, 0.0)
	var full := _SIZE + Vector2(0.0, _ROW * _rows.size() + 8.0 if _open else 0.0)
	_card.size = full
	_card.pivot_offset = Vector2(full.x, 0.0)
	_card.scale = Vector2.ONE * grow * (1.0 + 0.09 * sin(_hop * PI))
	# It grows from its top right corner, which is where the frame of the mover sits too.
	var shown_size := full * grow
	var home := Vector2(view.x - shown_size.x - 10.0 * grow, view.y * 0.2)
	_card.position = _UI.moved("promotion", home, _SIZE * grow, view) + Vector2(shown_size.x - full.x, 0.0)
	if not is_equal_approx(_shown, float(_have)):
		_shown = move_toward(_shown, float(_have), maxf(absf(_have - _shown) * 3.0, 12.0) * delta)
		_card.queue_redraw()
	if _hop > 0.0:
		_card.queue_redraw()


## Reads the saved suit, and the battle going on, a few times a second.
func _read() -> void:
	_wait = _READ_EVERY
	var before := [_have, _need, _paid, _coming, _whole, _parts]
	var meter: Dictionary = _DISGUISE.meter(dept)
	_have = int(meter["have"])
	_need = int(meter["cap"])
	_whole = bool(meter["complete"])
	_parts = _DISGUISE.part_count(dept)
	_paid = _DISGUISE.trip_pay[dept]
	var fight := toon.get_parent().get_node_or_null("StreetFight")
	var due: Array = fight.call("promotion_due") if fight != null and fight.has_method("promotion_due") else [0, 0, 0, 0, 0]
	var room := maxi(_need - _have, 0)
	var coming := mini(int(due[dept]), room)
	if _have > int(before[0]) or coming > _coming:
		_hop = 1.0
	_coming = coming
	_rows.clear()
	if _open:
		for other: int in _MONEY.size():
			var row: Dictionary = _DISGUISE.meter(other)
			row["dept"] = other
			_rows.append(row)
	if before != [_have, _need, _paid, _coming, _whole, _parts] or _open:
		_card.queue_redraw()


func _draw_card() -> void:
	var tint := _COLORS[dept]
	var whole := Rect2(Vector2.ZERO, _card.size)
	_ART.card(_card, whole, 24.0, tint, 5.0)
	# The name of the money sits on a ribbon across the top.
	var ribbon := Rect2(58.0, 9.0, _SIZE.x - 68.0, 27.0)
	_ART.blob(_card, ribbon, 13.0, tint.lightened(0.15), tint.darkened(0.12))
	_ART.write(_card, _MONEY[dept], ribbon.get_center(), 20, ribbon.size.x - 14.0, Color(1.0, 0.95, 0.35), tint.darkened(0.6), 5)
	_ART.medal(_card, Vector2(34.0, 34.0), 27.0, tint, _BADGES[dept])
	if _open:
		_draw_rows()
	var middle := Vector2(154.0, 55.0)
	if not _whole:
		_ART.write(_card, "Suit Parts: %d of %d" % [_parts.x, _parts.y], middle, 19, 176.0, _INK, Color.WHITE, 4)
		_ART.bar(_card, _TUBE, float(_parts.x) / maxf(_parts.y, 1.0), 0.0, tint)
		_ART.write(_card, "Finish your suit to earn %s!" % _MONEY[dept], Vector2(_SIZE.x * 0.5, 100.0), 13, _SIZE.x - 24.0, _INK, Color.WHITE, 0)
		return
	if _need <= 0:
		_ART.write(_card, "Top of the ladder!", middle, 20, 176.0, _INK, Color.WHITE, 4)
		_ART.bar(_card, _TUBE, 1.0, 0.0, _GOLD)
		_ART.write(_card, "This suit has every promotion.", Vector2(_SIZE.x * 0.5, 100.0), 13, _SIZE.x - 24.0, _INK, Color.WHITE, 0)
		return
	var the_ready := _have >= _need
	_ART.write(_card, "%d / %d" % [roundi(_shown), _need], middle, 25, 176.0, _INK, Color.WHITE, 5)
	_ART.bar(_card, _TUBE, _shown / _need, float(_coming) / _need, _GOLD if the_ready else tint)
	if the_ready:
		_ART.write(_card, "Ready for a promotion!", Vector2(_SIZE.x * 0.5, 100.0), 16, _SIZE.x - 24.0, Color(0.1, 0.5, 0.15), Color.WHITE, 4)
		return
	var trip := "This trip: +%d" % _paid
	if _coming > 0:
		_ART.write(_card, trip, Vector2(_SIZE.x * 0.28, 100.0), 15, 108.0, _INK, Color.WHITE, 3)
		_ART.write(_card, "+%d on the way!" % _coming, Vector2(_SIZE.x * 0.72, 100.0), 15, 118.0, Color(0.85, 0.35, 0.0), Color.WHITE, 3)
	else:
		_ART.write(_card, trip, Vector2(_SIZE.x * 0.5, 100.0), 15, _SIZE.x - 24.0, _INK, Color.WHITE, 3)


func _draw_rows() -> void:
	for index: int in _rows.size():
		var row := _rows[index]
		var which := int(row["dept"])
		var y := _SIZE.y + 8.0 + _ROW * index
		_ART.medal(_card, Vector2(26.0, y), 10.5, _COLORS[which], _BADGES[which])
		var words := "suit unfinished"
		if bool(row["complete"]):
			words = "maxed" if int(row["cap"]) <= 0 else "%d / %d" % [row["have"], row["cap"]]
		_ART.write(_card, _MONEY[which], Vector2(92.0, y), 14, 100.0, _COLORS[which].darkened(0.35), Color.WHITE, 0)
		_ART.write(_card, words, Vector2(193.0, y), 14, 94.0, _INK, Color.WHITE, 0)
