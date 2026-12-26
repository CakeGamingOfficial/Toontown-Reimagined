extends Node3D

## The lettering on a Speedway tunnel's sign, from DistributedRacePad. It is
## measured in the sign's own units, which lie in Panda's axes.

const _RULES := preload("res://scenes/racing/kart_rules.gd")
const _INK := Color(0.5, 0.5, 0.5)
const _TURN := 165.0
const _BLINK := 0.2
const _NAME_SIZE := 0.875
# The board inside its frame. The longest names would run over the edge.
const _ROOM := 11.6

var _track_name: Label3D
var _race_name: Label3D
var _deposit: Label3D
var _qualify: Label3D
var _clock: Label3D
var _track := -1
var _type := -1
var _blink: Tween


## getTunnelSignName. Two of the signs are named differently from the rest.
static func board_name(genre_name: String, pad_index: int) -> String:
	var number := posmod(pad_index, 4) + 1
	match genre_name:
		"town":
			return "tunne1l_citysign" if number == 1 else "tunnel%d_citysign" % number
		"country":
			return "tunnel_countrysign1" if number == 1 else "tunnel%d_countrysign" % number
	return "tunnel%d_speedwaysign" % number


static func hang(host: Node, genre_name: String, pad_index: int) -> Node3D:
	var board := host.find_child(board_name(genre_name, pad_index), true, false) as Node3D
	if board == null:
		return null
	var made: Node3D = new()
	made.name = "Lettering"
	board.add_child(made)
	return made


func _init() -> void:
	var sign_font := ToonGui.sign_font()
	_track_name = _letters(sign_font, _INK, Vector3(0.0, 0.25, 0.7), _NAME_SIZE)
	_race_name = _letters(sign_font, _INK, Vector3(0.0, 0.25, -0.35), _NAME_SIZE)
	_deposit = _letters(ToonGui.font(), Color.BLACK, Vector3(4.0, -1.0, -2.0), 0.75)
	_qualify = _letters(ToonGui.font(), Color.BLACK, Vector3(-4.0, 1.2, -2.0), 0.75)
	_clock = _letters(sign_font, _INK, Vector3(0.0, 0.125, -3.0), 2.5)


func _letters(font: Font, ink: Color, at: Vector3, size: float) -> Label3D:
	var label := Label3D.new()
	var px := (font as FontFile).fixed_size if font is FontFile else 0
	if px <= 0:
		px = 64
	label.font = font
	label.font_size = px
	label.pixel_size = size / float(px)
	label.outline_size = 0
	label.modulate = ink
	label.double_sided = false
	# Panda places the first line of text by its baseline.
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.offset.y = font.get_ascent(px)
	var right := Vector3.RIGHT.rotated(Vector3.BACK, deg_to_rad(_TURN))
	label.transform = Transform3D(Basis(right, Vector3.BACK, right.cross(Vector3.BACK)), at)
	add_child(label)
	return label


## setTunnelSignText. The old words blink before the new ones come up.
func show_race(track_id: int, race_type: int) -> void:
	if track_id == _track and race_type == _type:
		return
	var first := _track < 0
	_track = track_id
	_type = race_type
	if _blink != null:
		_blink.kill()
	if first:
		_write()
		return
	_blink = create_tween()
	for step in 5:
		_blink.tween_callback(set_visible.bind(step % 2 == 1))
		_blink.tween_interval(_BLINK)
	_blink.tween_callback(_write)


## The seconds until the race leaves. Below zero, nobody is waiting.
func show_wait(left: float) -> void:
	_clock.text = "" if left < 0.0 else str(ceili(left))


func _write() -> void:
	visible = true
	_track_name.text = _RULES.track_name(_track)
	var px := _track_name.font_size
	var wide := _track_name.font.get_string_size(_track_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x / float(px)
	_track_name.pixel_size = minf(_NAME_SIZE, _ROOM / maxf(wide, 0.01)) / float(px)
	_race_name.text = _RULES.RACE_NAMES[_type]
	_deposit.text = "Deposit:\n%d" % _RULES.entry_fee(_track, _type)
	var time := _RULES.qualifying(_track)
	var whole := int(time)
	_qualify.text = "Qualify:\n%02d:%02d:%02d" % [whole / 60, whole % 60, int((time - float(whole)) * 100.0)]
