extends RefCounted

## Everything a group can be looking for Toons to do, for the Group Finder. The Cog HQ places
## come from boarding_party.gd, so a new facility there is in the list by itself.

const KINDS: PackedStringArray = ["Bosses", "Facilities", "Streets", "Fun"]
## What a leader can say about the group. These are picked and never typed.
const NOTES: PackedStringArray = [
	"Everyone is welcome!", "New Toons are welcome!", "Doing this for a ToonTask.", "Let's be quick!",
	"Toons who know the way, please.", "Taking our time.", "Going more than once.", "Guild friends are welcome!",
]
const _ICONS := "res://assets/gui/quests/icons/%s.png"
const _BOSSES := {
	"sellbot_lobby.tscn": ["Senior V.P.", "vp"], "cashbot_lobby.tscn": ["C.F.O.", "cfo"],
	"lawbot_lobby.tscn": ["Chief Justice", "cj"], "bossbot_lobby.tscn": ["C.E.O.", "ceo"],
	"protobot_lobby.tscn": ["C.R.D.", "proto"],
}
const _FACILITY := {"factory": "factory", "mint": "mint", "office": "office", "course": "course", "blueprint": "proto"}
## Mini-bosses come in Standard and Hard Mode, and the leader picks which for these.
const MODES: PackedStringArray = ["miniboss", "tasks"]
const _OTHERS: Array[Array] = [
	["miniboss", 0, "Mini-Boss", 4, "hard"],
	["building", 2, "Cog Building", 4, "building"], ["field", 2, "Field Office", 4, "field"],
	["tasks", 2, "ToonTask Help", 4, "scroll"], ["training", 2, "Gag Training", 4, "pie"],
	["trolley", 3, "Trolley Games", 4, "trolley"], ["golf", 3, "MiniGolf", 4, "golf"],
	["racing", 3, "Kart Racing", 4, "kart"], ["fishing", 3, "Fishing", 8, "fish"],
	["party", 3, "Party", 8, "treat"], ["hangout", 3, "Hang Out", 8, "friend"],
]

static var _rows: Array[Dictionary] = []


static func rows() -> Array[Dictionary]:
	if not _rows.is_empty():
		return _rows
	for zone: String in BoardingParty._ZONES:
		var info: Dictionary = BoardingParty._ZONES[zone]
		var names: Array = info["names"]
		for index: int in names.size():
			var boss: bool = _BOSSES.has(zone)
			_rows.append({
				"id": "%s:%d" % [zone.get_basename(), index], "kind": 0 if boss else 1,
				"name": String(_BOSSES[zone][0]) if boss else String(names[index]), "most": int(info["max"]),
				"icon": String(_BOSSES[zone][1]) if boss else String(_FACILITY.get(info["kind"], "factory")),
				"laff": int((info["laff"] as Array)[index]), "zone": zone, "dest": index, "order": _rows.size(),
			})
	_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["kind"]) * 100 + int(a["order"]) < int(b["kind"]) * 100 + int(b["order"]))
	for other: Array in _OTHERS:
		_rows.append({"id": other[0], "kind": other[1], "name": other[2], "most": other[3], "icon": other[4], "laff": 0, "zone": "", "dest": 0})
	return _rows


static func find(id: String) -> Dictionary:
	for row: Dictionary in rows():
		if String(row["id"]) == id:
			return row
	return {}


static func has_mode(id: String) -> bool:
	return MODES.has(id)


## The name of what a group does, with the mode it is in.
static func called(group: Dictionary) -> String:
	return String(find(String(group["what"])).get("name", "")) + (" (Hard Mode)" if bool(group.get("hard", false)) else "")


static func picture(row: Dictionary) -> Texture2D:
	return load(_ICONS % String(row.get("icon", "friend"))) as Texture2D
