extends RefCounted

## Says so when an order or a gift lands in the mailbox, in the words of the original. A Toon
## who comes into the game also hears about what came while they were away, and about anything
## that is still in there. toon_social.gd asks for the line and puts it at the side.

const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")
const _JUST := "A new delivery has just arrived at your mailbox!"
const _CAME := "A new delivery has arrived at your mailbox!"
const _STILL := "There are still items waiting in your mailbox for you to pick up!"
const _EVERY := 2.0

static var _wait := _EVERY
## The Toon who has been told what was waiting.
static var _greeted := 0


## What to tell the player now, or nothing.
static func look(delta: float) -> String:
	_wait -= delta
	if _wait > 0.0:
		return ""
	_wait = _EVERY
	var me := ToonRoster.avatar_id()
	if me <= 0 or ToonTasks.live() == null or ToonLoading.busy():
		return ""
	var rows := _CLOSET.mail_rows()
	var fresh := _CLOSET.note_arrivals()
	var first := me != _greeted
	_greeted = me
	if fresh:
		return _CAME if first else _JUST
	return _STILL if first and not rows.is_empty() else ""
