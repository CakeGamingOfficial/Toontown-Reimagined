extends RefCounted

## The pairs of custom gloves: their names, pictures, default colors and where they come from.
##
## The list is assets/toons/gloves/gloves.json. Each pair has a folder beside it with paint.png and
## mask.png, and the five emblem pairs have emblem.png too. Pair 0, with no folder, is Classic.
## A "fixed" pair is one finished picture somewhere else, and its colors never change.

const _FOLDER := "res://assets/toons/gloves/"
const KIND := "gloves"
## What is taken off the old number of a pair that was an accessory to get the new one.
const OLD := 450
## The Resistance Ranger who sells each department's Sprocket gloves.
const _RANGERS: Dictionary[String, String] = {
	"sellbot": "Marge Inn", "cashbot": "Robin Banks", "lawbot": "Barry Stir", "bossbot": "Ty Kuhn", "protobot": "Patton Pending"}
const EFFECTS: Dictionary[String, float] = {"none": 0.0, "shine": 1.0, "sparkle": 2.0, "glow": 3.0}

static var _rows: Array[Dictionary] = []
static var _by_design: Dictionary[String, Dictionary] = {}


## Every pair in order, without Classic. Don't change the rows.
static func all() -> Array[Dictionary]:
	if _rows.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_FOLDER + "gloves.json"))
		if parsed is Array:
			for row: Dictionary in parsed:
				row["id"] = int(row["id"])
				row["main"] = int(row["main"])
				row["trim"] = int(row["trim"])
				_rows.append(row)
				_by_design[String(row["design"])] = row
	return _rows


## One pair by number. Empty for Classic and for a number that isn't on the list.
static func by_id(id: int) -> Dictionary:
	var rows := all()
	return rows[id - 1] if id >= 1 and id <= rows.size() else {}


## One pair by its folder. Empty for Classic and for anything unknown.
static func by_design(design: String) -> Dictionary:
	all()
	return _by_design.get(design, {})


## The folder if it is on the list, and "" for anything else. Names from a save file or from
## another player come through here before they are ever part of a path.
static func clean(design: String) -> String:
	return "" if by_design(design).is_empty() else design


## Pairs that belong to the Toon who earned them.
static func is_earned(id: int) -> bool:
	var row := by_id(id)
	return not row.is_empty() and not String(row["from"]) in ["catalog", "weekly", "casino"]


## Pairs that only come in their own colors.
static func is_fixed(id: int) -> bool:
	return bool(by_id(id).get("fixed", false))


## A pair the way the Catalog, the closet and the mailbox pass things around.
static func item(id: int) -> Dictionary:
	var row := by_id(id)
	if row.is_empty():
		return {}
	return {
		"kind": KIND, "id": id, "name": String(row["name"]), "design": String(row["design"]),
		"price": int(row.get("price", 0)), "gender": "",
	}


static func is_weekly(id: int) -> bool:
	return String(by_id(id).get("from", "")) == "weekly"


## Twenty pairs were accessories for a short while, 501 to 520. They are pairs 51 to 70 now.
static func was_accessory(id: int) -> bool:
	return id > 500 and id <= 520


## A thing from an old code, letter or Catalog change, as the pair it is now. Anything else stays.
static func moved(old: Dictionary) -> Dictionary:
	var id := int(old.get("id", -1))
	return item(id - OLD) if String(old.get("kind", "")) == "accessory" and was_accessory(id) else old


## The pairs that the Catalog always sells. The "weekly" ones take turns in issue.json.
static func for_sale() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for row: Dictionary in all():
		if String(row["from"]) == "catalog":
			found.append(item(int(row["id"])))
	return found


## The pictures a pair needs. Empty when the art isn't there, and then the pair looks Classic.
static func files(design: String) -> PackedStringArray:
	var found := PackedStringArray()
	var row := by_design(design)
	if row.is_empty():
		return found
	if row.has("picture"):
		if ResourceLoader.exists(String(row["picture"])):
			found.append(String(row["picture"]))
		return found
	var names := PackedStringArray(["paint", "mask"])
	if bool(row.get("emblem", false)):
		names.append("emblem")
	for called: String in names:
		var path := "%s%s/%s.png" % [_FOLDER, design, called]
		if not ResourceLoader.exists(path):
			return PackedStringArray()
		found.append(path)
	return found


## One line on where a pair comes from, for the Wardrobe. price is for one that Clarabelle sells
## for something else than usual, and always for a weekly one that she sells all year.
static func how(id: int, price := -1, always := false) -> String:
	var row := by_id(id)
	if row.is_empty():
		return ""
	var beans := price if price >= 0 else int(row.get("price", 0))
	match String(row["from"]):
		"weekly" when not always:
			return "Sold in Clarabelle's Catalog for %d jellybeans on some weeks. Keep looking!" % beans
		"goal":
			return String(row["how"])
		"casino":
			return "A prize from the slot machine. Spin it to win them!"
		"badges":
			return "Sold for %d Bounty Badges at the Badge Shop on any Bounty Board." % int(row["badges"])
		"sprockets":
			return "%s at %s HQ sells these for %d Sprockets." % [
				_RANGERS[String(row["dept"])], String(row["dept"]).capitalize(), int(row["sprockets"])]
	return "Sold in Clarabelle's Catalog for %d jellybeans." % beans
