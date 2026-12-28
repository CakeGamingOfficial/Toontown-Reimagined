extends RefCounted

## The pictures for ToonTasks, one for each sort of task. They are drawn by
## tools/taskicons/make.py. The ToonTask cards and posters show a head instead when the task
## is about one Cog or one Toon.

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
	"joke": preload("res://assets/gui/quests/icons/friend.png"),
	"escort": preload("res://assets/gui/quests/icons/friend.png"),
}


static func dept(code: String) -> Texture2D:
	return _DEPT.get(code, COG)


## Nothing for a visit or a gag track, which show a Toon or a gag.
static func of(task: Dictionary) -> Texture2D:
	var code := String(task.get("dept", ""))
	if code != "" and String(task.get("kind", "")) == "cog":
		return dept(code)
	return _KIND.get(String(task.get("kind", "")))
