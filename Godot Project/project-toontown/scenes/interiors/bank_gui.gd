extends "res://scenes/gui/bright_screen.gd"

## BankGui. The jar is on the left and the bank on the right. Nothing moves until OK.

signal finished

const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _JAR := preload("res://scenes/gui/bean_jar.gd")
const _BANK := preload("res://assets/gui/bank/bank.png")

var _pending := 0
var _holding := 0
var _delay := 0.4
var _wait := 0.0
var _deposit: Button
var _withdraw: Button
var _all_in: Button
var _fill: Button
var _ok: Button
var _cancel_button: Button


func _build() -> void:
	wide = 680.0
	tall = 432.0
	_deposit = BUTTON.make(card, "", "Put In  >", LOOK.GREEN, Callable(self, "_release"))
	_withdraw = BUTTON.make(card, "", "<  Take Out", LOOK.ORANGE, Callable(self, "_release"))
	_deposit.button_down.connect(_press.bind(1))
	_withdraw.button_down.connect(_press.bind(-1))
	_deposit.button_up.connect(_release)
	_withdraw.button_up.connect(_release)
	_all_in = BUTTON.make(card, "", "Put All In", LOOK.TEAL, _jump.bind(1000000))
	_fill = BUTTON.make(card, "", "Fill My Jar", LOOK.TEAL, _jump.bind(-1000000))
	_ok = BUTTON.make(card, "yes", "OK", LOOK.GREEN, _confirm)
	_cancel_button = BUTTON.make(card, "no", "Cancel", LOOK.RED, _escape)


func _seat() -> void:
	_deposit.call("seat", 260.0, 92.0, 160.0, 48.0, k)
	_withdraw.call("seat", 260.0, 148.0, 160.0, 48.0, k)
	_all_in.call("seat", 270.0, 262.0, 140.0, 34.0, k)
	_fill.call("seat", 270.0, 302.0, 140.0, 34.0, k)
	_ok.call("seat", 190.0, tall - 58.0, 142.0, 42.0, k)
	_cancel_button.call("seat", 348.0, tall - 58.0, 142.0, 42.0, k)
	for button in [_deposit, _withdraw, _ok, _cancel_button]:
		button.set("letters", 20.0)
	_show_amounts()


func _process(delta: float) -> void:
	if _holding == 0:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_delay = maxf(0.05, _delay * 0.75)
	_wait = _delay
	if _bump(_holding):
		_holding = 0


## What the jar, the bank and the vault would hold: x, y and z.
func _amounts() -> Vector3i:
	var saved := _BEANS.bank()
	var stored := _BEANS.vault()
	if _pending > 0:
		var into_bank := mini(_pending, _BEANS.BANK_MAX - saved)
		saved += into_bank
		stored += _pending - into_bank
	elif _pending < 0:
		var from_bank := mini(-_pending, saved)
		saved -= from_bank
		stored -= -_pending - from_bank
	return Vector3i(_BEANS.pouch() - _pending, saved, stored)


func _paint() -> void:
	SHEET.frame(card, Rect2(Vector2.ZERO, card.size), "Jellybean Bank", LOOK.GREEN, k)
	var now := _amounts()
	_side(24.0, "Your Jar", _JAR.art(float(now.x) / maxi(_BEANS.pouch_limit(), 1)), now.x, _BEANS.pouch_limit())
	_side(436.0, "Your Bank", _BANK, now.y, _BEANS.BANK_MAX)
	var words := "Hold a button to go faster."
	if _pending != 0:
		words = "%s %s jellybean%s" % ["Putting in" if _pending > 0 else "Taking out", commas(absi(_pending)), "" if absi(_pending) == 1 else "s"]
	SHEET.wrap(card, words, box(256.0, 204.0, 168.0, 50.0), int(17.0 * k), LOOK.INK if _pending != 0 else SHEET.RIM)
	var cap := _BEANS.vault_limit()
	if cap > 0:
		put("Vault: %s / %s" % [commas(now.z), commas(cap)], 546.0, 358.0, 14.0, 210.0)


func _side(x: float, title: String, picture: Texture2D, amount: int, most: int) -> void:
	SHEET.slot(card, box(x, 68.0, 220.0, 276.0), Color(0.82, 0.68, 0.45), k)
	put(title, x + 110.0, 88.0, 18.0, 190.0)
	var room := box(x + 20.0, 102.0, 180.0, 158.0)
	var ratio := minf(room.size.x / picture.get_width(), room.size.y / picture.get_height())
	var side := Vector2(picture.get_width(), picture.get_height()) * ratio
	card.draw_texture_rect(picture, Rect2(room.get_center() - side * 0.5, side), false)
	LOOK.ART.write(card, commas(amount), Vector2(x + 110.0, 284.0) * k, int(34.0 * k), 190.0 * k, LOOK.YELLOW, LOOK.INK, int(8.0 * k))
	LOOK.ART.bar(card, box(x + 24.0, 312.0, 172.0, 14.0), float(amount) / maxf(most, 1.0), 0.0, LOOK.GREEN if amount < most else LOOK.ORANGE)


static func commas(amount: int) -> String:
	var text := str(absi(amount))
	var at := text.length() - 3
	while at > 0:
		text = text.insert(at, ",")
		at -= 3
	return "-" + text if amount < 0 else text


func _press(step: int) -> void:
	_holding = step
	_delay = 0.4
	_wait = 0.4
	if _bump(step):
		_holding = 0


func _release() -> void:
	_holding = 0


func _bump(step: int) -> bool:
	var next := _BEANS.clamp_transfer(_pending + step)
	var stopped := next == _pending
	_pending = next
	_show_amounts()
	return stopped


func _jump(step: int) -> void:
	_pending = _BEANS.clamp_transfer(step)
	_show_amounts()


func _show_amounts() -> void:
	var no_more_in := _BEANS.clamp_transfer(_pending + 1) == _pending
	var no_more_out := _BEANS.clamp_transfer(_pending - 1) == _pending
	_deposit.call("change", "", "Put In  >", LOOK.GREEN, no_more_in)
	_withdraw.call("change", "", "<  Take Out", LOOK.ORANGE, no_more_out)
	_all_in.call("change", "", "Put All In", LOOK.TEAL, no_more_in)
	_fill.call("change", "", "Fill My Jar", LOOK.TEAL, no_more_out)
	card.queue_redraw()


func _confirm() -> void:
	_BEANS.transfer(_pending)
	_close()


func _escape() -> void:
	_close()


func _close() -> void:
	_holding = 0
	finished.emit()
	queue_free()
