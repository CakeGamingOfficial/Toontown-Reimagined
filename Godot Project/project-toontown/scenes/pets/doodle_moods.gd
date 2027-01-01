extends Sprite3D

## Pet.showMood. The picture that floats over a doodle's head, and the same pictures and
## words for the doodle's card.

const _SHEET := preload("res://assets/pets/gui/moods.png")
const _GRID := 4
## Where each mood is on the sheet, counted along the rows.
const _AT := {
	"anger": 0, "boredom": 1, "confusion": 2, "happy": 3,
	"hunger": 4, "loneliness": 5, "affection": 6,
	"playfulness": 8, "sadness": 9, "fatigue": 10, "surprise": 11, "excitement": 11,
}
const _WORDS := {
	"neutral": "happy enough", "hunger": "hungry", "boredom": "bored", "excitement": "excited",
	"sadness": "sad", "restlessness": "restless", "playfulness": "playful", "loneliness": "lonely",
	"fatigue": "tired", "confusion": "confused", "anger": "angry", "surprise": "surprised",
	"affection": "loved",
}
const _BIG := 0.85

var _mood := ""
var _age := 0.0
var _leaving := false


func _init() -> void:
	name = "Mood"
	texture = _SHEET
	hframes = _GRID
	vframes = _GRID
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	shaded = false
	pixel_size = _BIG * _GRID / float(_SHEET.get_width())
	visible = false


static func words(mood: String) -> String:
	return String(_WORDS.get(mood, "happy enough"))


static func picture(mood: String) -> Texture2D:
	var cut := AtlasTexture.new()
	cut.atlas = _SHEET
	var cell := _SHEET.get_width() / float(_GRID)
	var at := int(_AT.get(mood, _AT["happy"]))
	cut.region = Rect2(Vector2(at % _GRID, at / _GRID) * cell, Vector2.ONE * cell)
	return cut


func feel(mood: String) -> void:
	var next := mood if _AT.has(mood) else ""
	if next == _mood:
		return
	_mood = next
	_age = 0.0
	_leaving = next == ""
	if next != "":
		frame = int(_AT[next])
		visible = true


## It pops up, then bobs.
func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	if _leaving:
		scale = Vector3.ONE * maxf(1.0 - _age / 0.2, 0.01)
		visible = _age < 0.2
		return
	var pop := 1.0 - pow(1.0 - minf(_age / 0.35, 1.0), 3.0)
	scale = Vector3.ONE * maxf(pop + sin(pop * PI) * 0.25, 0.01)
	offset.y = sin(_age * 2.4) * 0.07 / pixel_size
