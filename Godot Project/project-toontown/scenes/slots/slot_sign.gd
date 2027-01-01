extends RefCounted

## What this game knows about the Mega Jackpot, for the signs on the slot machines. slot_pot.gd
## on the server keeps the real one. A game that is not on a server has the plain jackpot.

const _POT := preload("res://scenes/slots/slot_pot.gd")
const _ASK_MS := 3000
## Older than this, and the server may be gone.
const _FRESH_MS := 12000

static var _beans := 0
static var _told := -_FRESH_MS
static var _asked := -_ASK_MS


## Whether the sign is showing the shared jackpot.
static func shared() -> bool:
	return not ToonNet.is_authority() and Time.get_ticks_msec() - _told < _FRESH_MS


static func mega() -> int:
	return maxi(_beans, _POT.LEAST)


## Anything that shows the jackpot calls this every frame.
static func look() -> void:
	var now := Time.get_ticks_msec()
	if ToonNet.is_authority() or now - _asked < _ASK_MS:
		return
	_asked = now
	_send({"do": "look"})


static func spun(bet: int, free: bool) -> void:
	_send({"do": "spin", "bet": bet, "free": free})


static func won(bet: int, beans: int, all_of_it: bool) -> void:
	_send({"do": "won", "bet": bet, "beans": beans, "mega": all_of_it})


static func receive(msg: Dictionary) -> void:
	_beans = int(msg.get("beans", 0))
	_told = Time.get_ticks_msec()


static func _send(msg: Dictionary) -> void:
	var social := ToonSocial.live()
	if social == null:
		return
	msg["kind"] = "slots"
	social._send(msg)
