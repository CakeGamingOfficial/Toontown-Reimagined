extends Control

## Confetti and jellybeans that fly over the slot machine.

const _BEAN := preload("res://assets/gui/quests/jellybean.png")
const _PULL := 900.0
const _MOST := 420

var by := 1.0
var _bits: Array[Dictionary] = []
var _rain := 0.0
var _due := 0.0


func burst(at: Vector2, paper: int, beans: int) -> void:
	for index in paper + beans:
		var fast := randf_range(260.0, 760.0)
		_add(at, Vector2.from_angle(randf_range(-PI, 0.0)) * Vector2(fast, fast * 1.1), index >= paper)


## Beans and confetti fall from the top of the window for a while.
func jackpot() -> void:
	_rain = 5.0
	burst(size * Vector2(0.15, 0.9), 70, 30)
	burst(size * Vector2(0.85, 0.9), 70, 30)


func _add(at: Vector2, speed: Vector2, bean: bool) -> void:
	if _bits.size() >= _MOST:
		return
	_bits.append({
		"at": at, "speed": speed * by, "bean": bean, "turn": randf() * TAU, "roll": randf_range(-7.0, 7.0), "age": 0.0,
		"tint": Color.from_hsv(randf(), 0.55 if bean else 0.75, 1.0), "size": randf_range(20.0, 32.0) if bean else randf_range(7.0, 13.0),
	})


func _process(delta: float) -> void:
	if _rain > 0.0:
		_rain -= delta
		_due += delta * 90.0
		while _due >= 1.0:
			_due -= 1.0
			_add(Vector2(randf() * size.x, -20.0), Vector2(randf_range(-60.0, 60.0), randf_range(60.0, 320.0)), randf() < 0.55)
	if _bits.is_empty():
		return
	for bit in _bits:
		bit["age"] += delta
		bit["speed"] += Vector2(0.0, _PULL * (1.0 if bit["bean"] else 0.55) * by) * delta
		if not bit["bean"]:
			bit["speed"] *= 1.0 - 1.4 * delta
		bit["at"] += bit["speed"] * delta
		bit["turn"] += float(bit["roll"]) * delta
	_bits = _bits.filter(func(bit: Dictionary) -> bool: return (bit["at"] as Vector2).y < size.y + 40.0 and float(bit["age"]) < 7.0)
	queue_redraw()


func _draw() -> void:
	for bit in _bits:
		var wide := float(bit["size"]) * by
		if bit["bean"]:
			draw_set_transform(bit["at"], bit["turn"])
			draw_texture_rect(_BEAN, Rect2(-Vector2.ONE * wide * 0.5, Vector2.ONE * wide), false, bit["tint"])
		else:
			draw_set_transform(bit["at"], bit["turn"], Vector2(1.0, cos(float(bit["age"]) * 9.0)))
			draw_rect(Rect2(-wide * 0.5, -wide * 0.3, wide, wide * 0.6), bit["tint"])
	draw_set_transform(Vector2.ZERO)
