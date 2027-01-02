extends RefCounted

## The pictures for ToonTasks, one for each sort of task. They are drawn by
## tools/taskicons/make.py. The ToonTask cards and posters show a head instead when the task
## is about one Cog or one Toon.

const _AHEAD := preload("res://scenes/battle/load_ahead.gd")
const _BOSS := "res://assets/gui/quests/icons/bosses/boss_%s.png"
const _BADGE := "res://assets/gui/bounty/badge.png"
## The prizes that are not in the list on prize_ribbon.gd.
const _PRIZES: Array[String] = ["res://assets/gui/quests/icons/ticket.png", "res://assets/gui/quests/icons/cheese.png"]
const _LINE := preload("res://scenes/quests/taskline/line_tasks.gd")
## Which taskline a task belongs to: a storybook, a Cog gear or the Silly Meter.
const STORY := preload("res://assets/gui/quests/icons/line_story.png")
const HQ := preload("res://assets/gui/quests/icons/line_hq.png")
const _SILLY := preload("res://assets/gui/quests/icons/line_silly.png")
## The same three with a flame on them are for tasks in Hard Mode.
const FLAME := preload("res://assets/gui/quests/icons/hard.png")
const _STORY_HARD := preload("res://assets/gui/quests/icons/line_story_hard.png")
const _HQ_HARD := preload("res://assets/gui/quests/icons/line_hq_hard.png")
const _SILLY_HARD := preload("res://assets/gui/quests/icons/line_silly_hard.png")
## The old taskline goes on for good from here, so nothing after it is part of the story.
const _LAST_TIER := 49
const _HQ_HOODS: Array[int] = [10000, 11000, 12000, 13000, 14000]
const COG := preload("res://assets/gui/quests/icons/cog.png")
const PACKAGE := preload("res://assets/gui/quests/icons/package.png")
const _DEPT: Dictionary = {
	"s": preload("res://assets/gui/quests/icons/sell.png"),
	"m": preload("res://assets/gui/quests/icons/cash.png"),
	"l": preload("res://assets/gui/quests/icons/law.png"),
	"c": preload("res://assets/gui/quests/icons/boss.png"),
	"p": preload("res://assets/gui/quests/icons/proto.png"),
}
const _KIND: Dictionary = {
	"cog": COG,
	"recover": PACKAGE,
	"find": PACKAGE,
	"suit": preload("res://assets/gui/quests/icons/part.png"),
	"merits": preload("res://assets/gui/quests/icons/part.png"),
	"deliver": PACKAGE,
	"mailbox": PACKAGE,
	"trolley": preload("res://assets/gui/quests/icons/trolley.png"),
	"friend": preload("res://assets/gui/quests/icons/friend.png"),
	"phone": preload("res://assets/gui/quests/icons/phone.png"),
	"building": preload("res://assets/gui/quests/icons/building.png"),
	"factory": preload("res://assets/gui/quests/icons/factory.png"),
	"foreman": preload("res://assets/gui/quests/icons/foreman.png"),
	"mint": preload("res://assets/gui/quests/icons/mint.png"),
	"supervisor": preload("res://assets/gui/quests/icons/supervisor.png"),
	"skelecog": preload("res://assets/gui/quests/icons/skelecog.png"),
	"revive": preload("res://assets/gui/quests/icons/revive.png"),
	"v3": preload("res://assets/gui/quests/icons/skelecog.png"),
	"laser": preload("res://assets/gui/quests/icons/skelecog.png"),
	"waiter": preload("res://assets/gui/quests/icons/boss.png"),
	"hall": preload("res://assets/gui/quests/icons/proto.png"),
	"crd": preload("res://assets/gui/quests/icons/proto.png"),
	"miniboss": preload("res://assets/gui/quests/icons/foreman.png"),
	"megaboss": preload("res://assets/gui/quests/icons/vp.png"),
	"exp": preload("res://assets/gui/quests/icons/pie.png"),
	"use": preload("res://assets/gui/quests/icons/pie.png"),
	"cogpart": preload("res://assets/gui/quests/icons/part.png"),
	"vp": preload("res://assets/gui/quests/icons/vp.png"),
	"cfo": preload("res://assets/gui/quests/icons/cfo.png"),
	"cj": preload("res://assets/gui/quests/icons/cj.png"),
	"ceo": preload("res://assets/gui/quests/icons/ceo.png"),
	"office": preload("res://assets/gui/quests/icons/office.png"),
	"course": preload("res://assets/gui/quests/icons/course.png"),
	"field": preload("res://assets/gui/quests/icons/field.png"),
	"catch": preload("res://assets/gui/quests/icons/fish.png"),
	"race": preload("res://assets/gui/quests/icons/kart.png"),
	"golf": preload("res://assets/gui/quests/icons/golf.png"),
	"plant": preload("res://assets/gui/quests/icons/sprout.png"),
	"water": preload("res://assets/gui/quests/icons/can.png"),
	"flower": preload("res://assets/gui/quests/icons/flower.png"),
	"trick": preload("res://assets/gui/quests/icons/doodle.png"),
	"doodle": preload("res://assets/gui/quests/icons/doodle.png"),
	"mazeflower": preload("res://assets/gui/quests/icons/mazeflower.png"),
	"geyser": preload("res://assets/gui/quests/icons/geyser.png"),
	"treat": preload("res://assets/gui/quests/icons/treat.png"),
	"boat": preload("res://assets/gui/quests/icons/boat.png"),
	"reach": preload("res://assets/gui/quests/icons/hole.png"),
	"fort": preload("res://assets/gui/quests/icons/fort.png"),
	"open": preload("res://assets/gui/quests/icons/closet.png"),
	"joke": preload("res://assets/gui/quests/icons/friend.png"),
	"escort": preload("res://assets/gui/quests/icons/friend.png"),
}
## The first gag of each track.
const GAGS: Array[Texture2D] = [
	preload("res://assets/gui/tutorial/gags/inventory_feather.png"),
	preload("res://assets/gui/tutorial/gags/inventory_bannana_peel.png"),
	preload("res://assets/gui/tutorial/gags/inventory_1dollarbill.png"),
	preload("res://assets/gui/tutorial/gags/inventory_bikehorn.png"),
	preload("res://assets/gui/tutorial/gags/inventory_tart.png"),
	preload("res://assets/gui/tutorial/gags/inventory_squirt_flower.png"),
	preload("res://assets/gui/tutorial/gags/inventory_flower_pot.png"),
]


## Pictures that are only read once something shows them, by their path.
static var _asked: Dictionary[String, Texture2D] = {}


## A picture that may not be there yet, or null.
static func picture(path: String) -> Texture2D:
	if not _asked.has(path):
		if not ResourceLoader.exists(path):
			return null
		_asked[path] = _AHEAD.take(path) as Texture2D
	return _asked[path]


## Reads the pictures for the ToonTasks page in the background, with the faces of these bosses.
static func read_ahead(bosses: Array[String]) -> void:
	var paths: Array[String] = [_BADGE]
	paths.append_array(_PRIZES)
	for code in bosses:
		paths.append(_BOSS % code)
	for path in paths:
		if not _asked.has(path):
			_AHEAD.ask(path)


## The face of a boss, by its name in the Cog Gallery without the "boss_".
static func boss(code: String) -> Texture2D:
	return null if code == "" else picture(_BOSS % code)


## The Bounty Badge.
static func badge() -> Texture2D:
	return picture(_BADGE)


static func dept(code: String) -> Texture2D:
	return _DEPT.get(code, COG)


## Nothing for a Daily, Weekly or Just for Fun task, which are in no taskline.
static func line(task: Dictionary) -> Texture2D:
	var quest_id := int(task.get("id", 0))
	if quest_id <= 0 or task.has("special") or task.has("extra"):
		return null
	if _LINE.is_line(quest_id):
		var file: Dictionary = _LINE.lane(String(task.get("lane", ""))).get("file", {})
		if file.is_empty():
			return null
		var hard := _LINE.is_hard(quest_id)
		if bool(file.get("side", false)):
			return _SILLY_HARD if hard else _SILLY
		if int(file.get("hood", 0)) in _HQ_HOODS:
			return _HQ_HARD if hard else HQ
		return _STORY_HARD if hard else STORY
	if int(task.get("tier", 0)) >= _LAST_TIER:
		return null
	return HQ if int(task.get("hood", 0)) in _HQ_HOODS else STORY


## Draws it around a middle point, on any sort of card.
static func draw_line_mark(canvas: CanvasItem, mark: Texture2D, middle: Vector2, tall: float) -> void:
	if mark != null:
		canvas.draw_texture_rect(mark, Rect2(middle - Vector2.ONE * tall * 0.5, Vector2.ONE * tall), false)


## Nothing for a visit or a gag track, which show a Toon or a gag.
static func of(task: Dictionary) -> Texture2D:
	if String(task.get("kind", "")) == "bounty":
		return boss(String(task.get("boss", "")))
	var code := String(task.get("dept", ""))
	if code != "" and String(task.get("kind", "")) == "cog":
		return dept(code)
	var track := int(task.get("gag_track", -1))
	if String(task.get("kind", "")) in ["exp", "use"] and track >= 0 and track < GAGS.size():
		return GAGS[track]
	return _KIND.get(String(task.get("kind", "")))
