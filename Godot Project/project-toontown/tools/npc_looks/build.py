"""Dresses the Toons who live in Toontown: shopkeepers, HQ Officers, fishermen and everybody else.

  python tools/npc_looks/build.py           check every outfit, then write assets/toons/npc_looks.json
  python tools/npc_looks/build.py --check   check only, and say whether the game's file is up to date

It can be started from any folder. It ends with code 0 when all is well. When anything is wrong it
says what, and leaves the game's file as it was.

TO DRESS A NEW NPC, OR CHANGE ONE
  1. Open the list for their part of town, docs/npc-redress/outfits_<group>.json, beside the game's
     folder. Those lists are the source. Never edit npc_looks.json by hand: this tool writes over it.
  2. Add or change one line:
       "3121": {"top": [30003, 4], "bottom": [1120, 27], "hat": 155, "glasses": 0, "backpack": 0,
                "shoes": 437, "glove": {"design": "lab_safety", "main": 9, "trim": 10}, "why": "electrician"},
     The key is the NPC's number. Someone with no number has a name instead, such as
     "fisherman.funny_farm", "hq.1480.0" or "resistance.noah_sale".
     top and bottom are a clothing number and a color (ToonStyle.CLOTHES; 27 is as drawn), or "keep"
     for the few who have clothes of their own. docs/npc-redress/items.json lists what there is.
     hat, glasses, backpack and shoes are accessory numbers, and 0 is none. The line is the whole outfit.
     glove is a folder name from assets/toons/gloves/gloves.json, or "classic". main and trim are
     ToonStyle.FUR colors. why is a note for people, and stays out of the game's file.
  3. Run this tool.
  An NPC from shops.json, or from one of the lists in the game's scripts that this tool reads, needs
  nothing more. For one who is built by hand in a script, also put "body" on the line, so the tool
  knows what fits: "body": {"gender": "f", "torso": "md", "legs": "m", "streets": [2100]}.

WHAT IT CHECKS
  Every line belongs to an NPC and every NPC has a line. Every number and color is real. Shirts go on top,
  and a body in a skirt gets a skirt. Nothing from the Badge Shop, no gloves that have to be earned.
  Nobody on a street wears the same as a neighbor, and nobody anywhere wears what Flippy wears. Every picture and model is on disk.
  Glove pictures only give a warning, because the game shows Classic gloves until they are there.

docs/npc-redress/check_outfits.py is the older check that the drafts were made with. It still runs from
its own folder and also counts how often each item is used. This tool does not need it.
"""
import collections, glob, hashlib, json, os, re, sys

GAME = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DRAFTS = os.path.join(os.path.dirname(os.path.dirname(GAME)), "docs", "npc-redress")
OUT = os.path.join(GAME, "assets", "toons", "npc_looks.json")
SLOTS = ("hat", "glasses", "backpack", "shoes")
FIELDS = {"top", "bottom", "glove", "why", "body", *SLOTS}
SAME = {17: 3, 18: 5, 19: 7, 20: 8}  # Clothes colors that are in the table twice.
CLOTHES_COLORS, FUR_COLORS = 28, 27
# Flippy's look is his alone: his shirt in any color, his shorts in his maroon, his gloves, and his hat
# and shoes, which are the mayor's.
# His clothes are in ToonStyle.dress_as_flippy, and the rest is on his line.
FLIPPY = "2001"
FLIPPY_CLOTHES = "res://assets/toons/clothes/catalog/"
BADGE_CLOTHES, BADGE_ACCESSORIES = range(31001, 31013), range(1001, 1018)
GENDERS = {"m": "male", "f": "female", "": "anyone"}
# A Toon in a list in a script: head, torso, legs, gender.
ROW = r'"([a-z][ls][ls])", "([sml][sd])", "([sml])", "([mf])"'

errors, warnings = [], []


def load(path):
    twice = []

    def pairs(found):
        twice.extend(k for k, n in collections.Counter(k for k, _ in found).items() if n > 1)
        return dict(found)

    with open(path, encoding="utf-8-sig") as file:
        data = json.load(file, object_pairs_hook=pairs)
    errors.extend("%s: %s is written twice" % (os.path.basename(path), k) for k in twice)
    return data


def game(path):
    return os.path.join(GAME, *path.replace("res://", "").split("/"))


def number(value):
    return isinstance(value, int) and not isinstance(value, bool)


def block(path, name):
    """The lines of one const in a script, from its name to the bracket that closes it."""
    with open(game(path), encoding="utf-8") as file:
        text = file.read().replace("\r\n", "\n")
    found = re.search(r"^const %s\b(?:[^\n]*[\]}]$|.*?^[\]}])" % name, text, re.S | re.M)
    if found is None:
        errors.append("%s: cannot find %s, so its NPCs were not checked" % (path, name))
        return []
    return found.group(0).split("\n")


def rows(path, name, look):
    """Gives look each line of a const and the Toon on it, if any. All Toons in it must be understood."""
    lines = block(path, name)
    seen = 0
    for line in lines:
        toon = re.search(ROW, line)
        if look(line, toon.groups() if toon else None):
            seen += 1
    want = len(re.findall(ROW, "\n".join(lines)))
    if lines and (seen != want or want == 0):
        errors.append("%s: read %d of the %d Toons in %s" % (path, seen, want, name))


def find_npcs(kit):
    """Every NPC there is, read from the game itself. The notes in npcs_*.json fill in the rest."""
    npcs, by_code, streets_of = {}, {}, {}
    for key, note in kit.items():
        code = note["code"].split(", drawn by")[0].split(" and ")[0]
        by_code[code] = key
        for scene in re.findall(r'"(\w+)\.tscn"', note["code"]):
            streets_of.setdefault(scene, note["streets"])

    def add(key, toon, where, streets):
        head, torso, legs, gender = toon
        note = kit.get(key, {})
        npcs[key] = {
            "name": note.get("name", where), "gender": gender, "torso": torso, "legs": legs,
            "streets": note.get("streets", streets), "keep": note.get("may_keep", key.startswith("resistance.")),
        }

    for zone, shop in load(game("assets/interiors/shops/shops.json")).items():
        for npc in shop["npcs"]:
            add(str(npc["id"]), npc["dna"][:4], "%s, shop %s" % (npc["name"], zone), [shop["street"]])
    for key, dna in load(game("scenes/shticker/sos_dna.json")).items():
        if key not in npcs:
            add(key, dna[:4], "SOS Toon %s" % key, [-1])

    at = {}

    def officer(line, toon):
        zone = re.match(r"\t(\d+): \[", line)
        if zone:
            at.update(zone=int(zone[1]), index=0)
        if toon is None:
            return False
        code = "scenes/interiors/toon_hq.gd _OFFICERS[%d][%d]" % (at["zone"], at["index"])
        add(by_code.get(code, "hq.%d.%d" % (at["zone"], at["index"])), toon, code, [at["zone"] // 100 * 100])
        at["index"] += 1
        return True
    rows("scenes/interiors/toon_hq.gd", "_OFFICERS", officer)

    def crew(path, prefix, sides):
        def one(line, toon):
            scene = re.search(r'"(\w+)\.tscn"', line)
            if scene:
                at["scene"] = scene[1]
            if toon is None:
                return False
            code = '%s _CREW["%s.tscn"]' % (path, at["scene"])
            key = "%s.%s" % (prefix, at["scene"])
            if sides:
                side = re.search(r'"(right|left)"', line)[1]
                code, key = '%s["%s"]' % (code, side), "%s.%s" % (key, side)
            # Fisherman Lenny works on Lullaby Lane and on Sleep Street.
            if code == 'scenes/playgrounds/fishermen.gd _CREW["sleep_street.tscn"]':
                code = code.replace("sleep_street", "lullaby_lane")
            add(by_code.get(code, key), toon, code, streets_of.get(at["scene"], [-1]))
            return True
        rows(path, "_CREW", one)
    crew("scenes/playgrounds/fishermen.gd", "fisherman", False)
    crew("scenes/playgrounds/party_people.gd", "planner", True)
    crew("scenes/streets/street_clerk.gd", "street_clerk", False)

    for path in ("gag_shop", "pet_shop", "kart_shop"):
        path = "scenes/interiors/%s.gd" % path
        toons = []
        rows(path, "_CLERKS", lambda line, toon: toon is not None and not toons.append(toon))
        ids = "\n".join(block(path, "_CLERK_IDS")).split("=", 1)[-1]
        ids = [int(n) for group in re.findall(r"\[([\d, ]+)\]", ids) for n in group.split(",")]
        if len(ids) != len(toons):
            errors.append("%s: %d clerks but %d numbers for them" % (path, len(toons), len(ids)))
        for key, toon in zip(ids, toons):
            add(str(key), toon, path, [2000])

    def ranger(line, toon):
        if toon is None:
            return False
        called = re.search(r'"([^"]+)", ' + ROW, line)[1]
        add("resistance." + called.lower().replace(".", "").replace(" ", "_"), toon, called, [-1])
        return True
    rows("scenes/resistance/resistance.gd", "_SITES", ranger)

    guild = []

    def clerk(line, toon):
        if toon is None:
            return False
        code = "scenes/guilds/guild_toon.gd _LOOKS[%d]" % len(guild)
        guild.append(code)
        add(by_code.get(code, "guild.%d" % (len(guild) - 1)), toon, code, [2000])
        return True
    rows("scenes/guilds/guild_toon.gd", "_LOOKS", clerk)

    # The rest are built by hand, one at a time, in scripts all over the game.
    listed = ("shops.json", "_OFFICERS[", "_CREW[", "_CLERKS[", "_SITES[", "_LOOKS[")
    for key, note in kit.items():
        if key not in npcs and not any(word in note["code"] for word in listed):
            add(key, note["dna"][:4], note["code"], note["streets"])
    return npcs


def check_officers(kit):
    """The game works out an officer's key from a table in npc_looks.gd. It has to say the same."""
    first = {int(z): int(n) for z, n in re.findall(r"(\d+): (\d+)", "\n".join(block("scenes/toons/npc_looks.gd", "_FIRST_OFFICER")))}
    for key, note in kit.items():
        place = re.search(r"_OFFICERS\[(\d+)\]\[(\d+)\]", note["code"])
        if place:
            zone, index = int(place[1]), int(place[2])
            says = str(first[zone] + index) if zone in first else "hq.%d.%d" % (zone, index)
            if says != key:
                errors.append("npc_looks.gd calls officer %d of zone %d %s, but the lists say %s" % (index, zone, says, key))


class Things:
    """What there is to wear, as the game itself has it."""
    def __init__(self):
        items = load(os.path.join(DRAFTS, "items.json"))
        self.for_whom = {kind: {int(k): row["gender"] for k, row in items[kind].items()} for kind in ("clothes", "accessories")}
        self.clothes = {}
        for row in load(game("assets/catalog/issue.json"))["clothes"]:
            self.clothes.setdefault(row["id"], dict(row, colors=set()))["colors"].add(row["color"])
        self.accessories = {int(k): row for k, row in load(game("assets/toons/accessories/catalog.json"))["items"].items()}
        self.gloves = {row["design"]: row for row in load(game("assets/toons/gloves/gloves.json"))}
        self.prints = {}

    def fits(self, kind, item, row, gender):
        return self.for_whom[kind].get(item, GENDERS[row.get("gender", "")]) in ("anyone", GENDERS[gender])

    def on_disk(self, path):
        if path not in self.prints:
            self.prints[path] = ""
            if os.path.isfile(game(path)):
                with open(game(path), "rb") as file:
                    self.prints[path] = hashlib.md5(file.read()).hexdigest()
        return self.prints[path]


def check_line(npc, line, things, bad):
    """What the game needs to know from one line, or None when it cannot be used."""
    before = len(errors)
    for field in sorted(set(line) - FIELDS):
        bad('unknown field "%s"' % field)
    for field in sorted(FIELDS - {"why", "body"} - set(line)):
        bad('"%s" is missing' % field)
    if len(errors) > before:
        return None
    baked = {}
    for field in ("top", "bottom"):
        value = line[field]
        if value == "keep":
            if not npc["keep"]:
                bad('%s: "keep" is only for NPCs with clothes of their own' % field)
            continue
        if not (isinstance(value, list) and len(value) == 2 and all(number(n) for n in value)):
            bad('%s has to be [number, color] or "keep"' % field)
            continue
        item, color = value
        row = things.clothes.get(item)
        if item in BADGE_CLOTHES:
            bad("%s: %d is only sold at the Badge Shop" % (field, item))
        elif row is None:
            bad("%s: there is no clothing %d" % (field, item))
        elif (row["piece"] == "shirt") != (field == "top"):
            bad("%s: %d is a %s" % (field, item, row["piece"]))
        elif field == "bottom" and row["skirt"] != (npc["torso"][1] == "d"):
            bad("bottom: %d is %s, and this body wears the other" % (item, "a skirt" if row["skirt"] else "shorts"))
        elif color not in row["colors"] or not 0 <= color < CLOTHES_COLORS:
            bad("%s: %d does not come in color %d, only in %s" % (field, item, color, sorted(row["colors"])))
        else:
            if not things.fits("clothes", item, row, npc["gender"]):
                bad("%s: %d is not for %s Toons" % (field, item, GENDERS[npc["gender"]]))
            for part in ("map", "sleeve") if field == "top" else ("map",):
                if not row[part].startswith("res://") or not things.on_disk(row[part]):
                    bad("%s: %d has no picture %s" % (field, item, row[part]))
            baked[field] = [item, color]
    worn = {}
    for slot in SLOTS:
        item = line[slot]
        if not number(item):
            bad("%s has to be a number" % slot)
            continue
        if item == 0:
            continue
        row = things.accessories.get(item)
        if item in BADGE_ACCESSORIES:
            bad("%s: %d is only sold at the Badge Shop" % (slot, item))
        elif row is None:
            bad("%s: there is no accessory %d" % (slot, item))
        elif row["slot"] != slot:
            bad("%s: %d goes in %s" % (slot, item, row["slot"]))
        else:
            if not things.fits("accessories", item, row, npc["gender"]):
                bad("%s: %d is not for %s Toons" % (slot, item, GENDERS[npc["gender"]]))
            for path in files_of(row):
                if not things.on_disk(path):
                    bad("%s: %d needs %s, and it is not there" % (slot, item, path))
            worn[slot] = item
    if worn:
        baked["worn"] = worn
    if "shoes" in worn and npc["legs"] == "l" and things.accessories[worn["shoes"]].get("long_texture"):
        baked["long"] = 1
    glove = line["glove"]
    if not isinstance(glove, dict) or set(glove) != {"design", "main", "trim"}:
        bad('glove has to be {"design": name, "main": color, "trim": color}')
        return None
    design, main, trim = glove["design"], glove["main"], glove["trim"]
    row = things.gloves.get(design) if isinstance(design, str) else None
    if design != "classic":
        if row is None:
            bad("glove: there is no design %s" % json.dumps(design))
        elif row["from"] not in ("catalog", "weekly"):
            bad("glove: %s has to be earned, so NPCs do not wear it" % design)
    for part, color in (("main", main), ("trim", trim)):
        if not number(color) or not 0 <= color < FUR_COLORS:
            bad("glove: %s has to be a Toon color from 0 to 26" % part)
    if (design, main) != ("classic", 0):
        baked["glove"] = [design, main, trim]
    return baked if len(errors) == before else None


def files_of(row):
    return [row[part] for part in ("model", "texture", "long_texture") if row.get(part)]


def find_twins(npcs, looks, things):
    """Pictures are compared by what is in them, because some come in two copies."""
    streets, plain = collections.defaultdict(list), collections.defaultdict(list)
    for key, baked in looks.items():
        clothes = []
        for field in ("top", "bottom"):
            if field in baked:
                row = things.clothes[baked[field][0]]
                clothes += [things.on_disk(row["map"]), things.on_disk(row["sleeve"]) if row["sleeve"] else "",
                            SAME.get(baked[field][1], baked[field][1])]
            else:
                clothes += ["keep", key]
        for street in npcs[key]["streets"]:
            if street != -1:
                streets[(street, *clothes, *baked.get("worn", {}).items())].append(key)
                plain[(street, *clothes)].append(key)
    said = set()
    for found, words, pile in ((streets, "wear the same", errors), (plain, "differ only in accessories", warnings)):
        for look, keys in found.items():
            if len(keys) > 1 and tuple(keys) not in said:
                said.add(tuple(keys))
                pile.append("street %d: %s %s" % (look[0], " and ".join("%s (%s)" % (k, npcs[k]["name"]) for k in keys), words))


def find_flippys(npcs, looks, things):
    """Nobody else dresses like Flippy, in any place."""
    his = looks.get(FLIPPY)
    if his is None:
        return
    shirt, shorts = (things.on_disk(FLIPPY_CLOTHES + name) for name in ("desat_shirt_4.png", "desat_shorts_10.png"))
    for key, baked in looks.items():
        if key == FLIPPY:
            continue
        said = []
        if "top" in baked and things.on_disk(things.clothes[baked["top"][0]]["map"]) == shirt:
            said.append("shirt")
        if "bottom" in baked and SAME.get(baked["bottom"][1], baked["bottom"][1]) == 2 and things.on_disk(things.clothes[baked["bottom"][0]]["map"]) == shorts:
            said.append("maroon shorts")
        if "glove" in baked and "glove" in his and baked["glove"][0] == his["glove"][0]:
            said.append("gloves")
        if set(baked.get("worn", {}).values()) & set(his.get("worn", {}).values()):
            said.append("accessories")
        if said:
            errors.append("%s (%s): only Flippy wears his %s" % (key, npcs[key]["name"], " and ".join(said)))


def natural(key):
    return [(0, int(part), "") if part.isdigit() else (1, 0, part) for part in re.split(r"(\d+)", key) if part]


def bake(looks, things):
    clothes = sorted({baked[f][0] for baked in looks.values() for f in ("top", "bottom") if f in baked})
    worn = sorted({item for baked in looks.values() for item in baked.get("worn", {}).values()})
    tables = {"clothes": {}, "accessories": {}, "npcs": {k: looks[k] for k in sorted(looks, key=natural)}}
    for item in clothes:
        row = things.clothes[item]
        tables["clothes"][str(item)] = {"tex": row["tex"], "map": row["map"], **({"sleeve": row["sleeve"]} if row["sleeve"] else {})}
    for item in worn:
        tables["accessories"][str(item)] = files_of(things.accessories[item])
    parts = []
    for name, table in tables.items():
        lines = ",\n".join("%s: %s" % (json.dumps(k), json.dumps(v)) for k, v in table.items())
        parts.append('"%s": {\n%s\n}' % (name, lines))
    return "{\n" + ",\n".join(parts) + "\n}\n"


def main(args):
    if set(args) - {"--check"}:
        print(__doc__)
        return 2
    kit = {}
    for path in sorted(glob.glob(os.path.join(DRAFTS, "npcs_*.json"))):
        kit.update((note["key"], note) for note in load(path)["npcs"])
    lines = {}
    for path in sorted(glob.glob(os.path.join(DRAFTS, "outfits_*.json"))):
        for key, line in load(path).items():
            if key in lines:
                errors.append("%s is in two lists" % key)
            lines[key] = line
    if not kit or not lines:
        errors.append("nothing to read in %s" % DRAFTS)
    npcs = find_npcs(kit)
    check_officers(kit)
    for key, line in lines.items():
        body = line.get("body")
        if body is not None and key not in npcs:
            if set(body) != {"gender", "torso", "legs", "streets"} or not re.fullmatch(ROW, '"dls", "%s", "%s", "%s"' % (body["torso"], body["legs"], body["gender"])):
                errors.append('%s: body has to be like {"gender": "f", "torso": "md", "legs": "m", "streets": [2100]}' % key)
                continue
            npcs[key] = dict(body, name=key, keep=True)
    things = Things()
    looks = {}
    for key, line in lines.items():
        if key not in npcs:
            errors.append("%s: no NPC in the game has this key" % key)
            continue
        baked = check_line(npcs[key], line, things, lambda words, key=key: errors.append("%s (%s): %s" % (key, npcs[key]["name"], words)))
        if baked is not None:
            looks[key] = baked
    errors.extend("%s (%s): has no outfit" % (key, npcs[key]["name"]) for key in npcs if key not in lines)
    find_twins(npcs, looks, things)
    find_flippys(npcs, looks, things)
    designs = {baked["glove"][0] for baked in looks.values() if "glove" in baked} - {"classic"}
    # The weekly gloves are one finished picture each.
    bare = [d for d in sorted(designs) for picture in [things.gloves[d].get("picture", "").removeprefix("res://")]
            for path in ([picture] if picture else ["assets/toons/gloves/%s/%s.png" % (d, part)
            for part in ["paint", "mask"] + ["emblem"] * bool(things.gloves[d].get("emblem"))])
            if not os.path.isfile(game(path))]
    if bare:
        warnings.append("glove pictures still missing for %d designs, which look Classic until then: %s" % (len(set(bare)), ", ".join(dict.fromkeys(bare))))
    for words in warnings:
        print("warning: " + words)
    for words in errors:
        print("ERROR: " + words)
    print("%d NPCs, %d outfits, %d pictures and models, %d warnings, %d errors" % (len(npcs), len(looks), len(things.prints), len(warnings), len(errors)))
    if errors:
        print("Nothing was written.")
        return 1
    text = bake(looks, things)
    old = ""
    if os.path.isfile(OUT):
        with open(OUT, encoding="utf-8") as file:
            old = file.read()
    if "--check" in args:
        print("npc_looks.json is %s" % ("up to date" if old == text else "OLD: run this tool without --check"))
        return 0 if old == text else 1
    if old == text:
        print("npc_looks.json was already up to date")
        return 0
    with open(OUT, "w", encoding="utf-8", newline="\n") as file:
        file.write(text)
    print("wrote %s, %d KB" % (OUT, len(text) // 1024))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
