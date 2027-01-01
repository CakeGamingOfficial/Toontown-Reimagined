"""Checks a dresser's file.
  python check_outfits.py outfits_ttc_dock.json            one group, with the finished files of the other groups next to it
  python check_outfits.py outfits_ttc_dock.json --alone    one group, without looking at the other groups
  python check_outfits.py --all outfits_*.json             everything together (use this at the end)
Ends with code 0 when there are no errors. Warnings do not fail the check."""
import collections, glob, json, os, sys
KIT = os.path.dirname(os.path.abspath(__file__))
GROUPS = ["ttc_dock", "garden_melody", "brrrgh_dream", "acorn_farm", "others"]
def load(p): return json.load(open(p, encoding="utf8"))
ITEMS = load(os.path.join(KIT, "items.json")); GLOVES = load(os.path.join(KIT, "gloves.json"))
CLOTHES, ACC = ITEMS["clothes"], ITEMS["accessories"]
DESIGNS = {d["design"]: d for d in GLOVES["designs"]}
EARNED = {d["design"]: d["name"] for d in GLOVES["not_allowed_earned"]}
NPCS = {g: {p["key"]: p for p in load(os.path.join(KIT, "npcs_%s.json" % g))["npcs"]} for g in GROUPS}
SLOTS = ["hat", "glasses", "backpack", "shoes"]
FIELDS = {"top", "sleeve", "bottom", "glove", "why"} | set(SLOTS)
SAME = {17: 3, 18: 5, 19: 7, 20: 8}      # clothes colors that are in the table twice
num = lambda v: isinstance(v, int) and not isinstance(v, bool)

def read(path):
    twice = []
    def pairs(p):
        for k, n in collections.Counter(k for k, _ in p).items():
            if n > 1: twice.append(k)
        return dict(p)
    try: data = json.loads(open(path, encoding="utf-8-sig").read(), object_pairs_hook=pairs)
    except (OSError, ValueError) as e: return None, ["cannot read the file: %s" % e]
    if not isinstance(data, dict): return None, ["the file must be one object: {key: outfit}"]
    return data, ["key or field written twice: %s" % k for k in twice]

def check_one(p, o):
    err, warn = [], []
    if not isinstance(o, dict): return ["the outfit is not an object"], []
    for f in sorted(set(o) - FIELDS): err.append('unknown field "%s"' % f)
    for f in sorted(FIELDS - {"sleeve"} - set(o)): err.append('missing field "%s"' % f)
    for f, kinds in (("top", ["shirt"]), ("bottom", ["skirt" if p["wears"] == "skirt" else "shorts"])):
        if f not in o: continue
        v = o[f]
        if v == "keep":
            if not p.get("may_keep"): err.append('%s: "keep" is only for NPCs with may_keep true' % f)
            continue
        if not (isinstance(v, list) and len(v) == 2 and all(num(x) for x in v)):
            err.append('%s must be [id, color]%s, got %s' % (f, ' or "keep"' if p.get("may_keep") else "", json.dumps(v))); continue
        c = CLOTHES.get(str(v[0]))
        if c is None: err.append("%s: %d %s" % (f, v[0], "is a Badge Shop item" if 31001 <= v[0] <= 31012 else "is not a clothing id")); continue
        if c["slot"] != f: err.append("%s: %d is %s" % (f, v[0], c["kind"] if c["kind"] == "shorts" else "a " + c["kind"])); continue
        if c["kind"] not in kinds: err.append("%s: %d is %s, but this body wears %s" % (f, v[0], c["kind"] if c["kind"] == "shorts" else "a " + c["kind"], p["wears"]))
        if c["gender"] not in ("anyone", p["gender"]): err.append("%s: %d is only for %s Toons" % (f, v[0], c["gender"]))
        if v[1] not in c["colors"]: err.append("%s: %d does not come in color %d (it has %s)" % (f, v[0], v[1], c["colors"]))
    if "sleeve" in o and o["sleeve"] != o.get("top"): err.append("sleeve: sleeves belong to the shirt. Leave the field out, or repeat top exactly")
    worn = []
    for s in SLOTS:
        if s not in o: continue
        v = o[s]
        if not num(v): err.append("%s must be an id or 0, got %s" % (s, json.dumps(v))); continue
        if v == 0: continue
        a = ACC.get(str(v))
        if a is None: err.append("%s: %d %s" % (s, v, "is a Badge Shop item" if 1001 <= v <= 1017 else "is not an accessory id")); continue
        if a["slot"] != s: err.append("%s: %d (%s) goes in the slot %s" % (s, v, a["name"], a["slot"])); continue
        if a["gender"] not in ("anyone", p["gender"]): err.append("%s: %d (%s) is only for %s Toons" % (s, v, a["name"], a["gender"]))
        worn.append(s)
    if len(worn) == 4: warn.append("wears all four accessories: most NPCs should have one to three")
    g = o.get("glove")
    if g is not None:
        if not isinstance(g, dict) or set(g) != {"design", "main", "trim"}: err.append('glove must be {"design": name, "main": color, "trim": color}')
        else:
            if not isinstance(g["design"], str) or g["design"] not in DESIGNS: err.append("glove: %s" % ("%s has to be earned, NPCs do not wear it" % EARNED[g["design"]] if isinstance(g["design"], str) and g["design"] in EARNED else "%s is not a design in gloves.json" % json.dumps(g["design"])))
            for f in ("main", "trim"):
                if not (num(g[f]) and 0 <= g[f] <= 26): err.append("glove %s: %s is not a Toon color from 0 to 26" % (f, json.dumps(g[f])))
    elif "glove" in o: err.append("glove is empty: write the design classic for plain gloves")
    if "why" in o and not (isinstance(o["why"], str) and o["why"].strip()): err.append("why is empty")
    return err, warn

def picture(v, p, f):
    """What it looks like: twins with another id but the same picture count as the same."""
    if v == "keep": return ("keep", p["now"][f])
    c = CLOTHES.get(str(v[0])) if isinstance(v, list) and len(v) == 2 and all(num(x) for x in v) else None
    return (min([c["id"]] + c["same_picture_as"]), SAME.get(v[1], v[1])) if c else ("?", p["key"])

def main(args):
    alone, together = "--alone" in args, "--all" in args
    files = [x for a in args if not a.startswith("--") for x in (glob.glob(a) or [a])]
    if not files: print(__doc__); return 2
    errors, warnings, outfits, checked = [], [], {}, set()
    def group_of(f):
        n = os.path.splitext(os.path.basename(f))[0]; n = n[8:] if n.startswith("outfits_") else n
        return n if n in GROUPS else None
    for f in files:
        g = group_of(f)
        if g is None: errors.append("%s: call the file outfits_<group>.json with one of %s" % (f, ", ".join(GROUPS))); continue
        if g in checked: errors.append("%s: the group %s was given twice" % (f, g)); continue
        checked.add(g); data, bad = read(f); errors += ["%s: %s" % (os.path.basename(f), b) for b in bad]
        if data is None: continue
        P = NPCS[g]
        for k in P:
            if k not in data: errors.append("%s (%s): missing" % (k, P[k]["name"]))
        for k, o in data.items():
            if k not in P: errors.append("%s: no such key in npcs_%s.json" % (k, g)); continue
            e, w = check_one(P[k], o)
            errors += ["%s (%s): %s" % (k, P[k]["name"], x) for x in e]; warnings += ["%s (%s): %s" % (k, P[k]["name"], x) for x in w]
            if isinstance(o, dict): outfits[k] = (P[k], o, g)
    if together:
        for g in GROUPS:
            if g not in checked: errors.append("--all: the file for %s is missing" % g)
    use = {f: collections.Counter() for f in ("top", "bottom", *SLOTS, "glove")}; count = collections.Counter()
    for k, (p, o, g) in outfits.items():
        for f in ("top", "bottom"):
            if o.get(f) == "keep": use[f]["keep"] += 1
            elif isinstance(o.get(f), list) and o[f] and num(o[f][0]): use[f][o[f][0]] += 1
        n = 0
        for s in SLOTS:
            if num(o.get(s)) and o[s]: use[s][o[s]] += 1; n += 1
        count[n] += 1
        if isinstance(o.get("glove"), dict): use["glove"][str(o["glove"].get("design"))] += 1
    mine = set(outfits)
    if not alone and files:
        here = os.path.dirname(os.path.abspath(files[0]))
        for g in GROUPS:
            f = os.path.join(here, "outfits_%s.json" % g)
            if g not in checked and os.path.exists(f):
                data, _ = read(f); print("also comparing streets with outfits_%s.json" % g)
                for k, o in (data or {}).items():
                    if k in NPCS[g] and isinstance(o, dict): outfits[k] = (NPCS[g][k], o, g)
    streets = collections.defaultdict(lambda: collections.defaultdict(list)); plain = collections.defaultdict(lambda: collections.defaultdict(list))
    for k, (p, o, g) in outfits.items():
        cl = (picture(o.get("top"), p, "top"), picture(o.get("bottom"), p, "bottom")); ac = tuple(o.get(s) if num(o.get(s)) else 0 for s in SLOTS)
        for z in p["streets"]: streets[z][cl + (ac,)].append(k); plain[z][cl].append(k)
    title = {}
    for g in GROUPS:
        for p in NPCS[g].values():
            for q in p["places"]: title.setdefault(q["zone"], ("%s, %s" % (q["street"], q["playground"])).strip(", "))
    said = set()
    for z in sorted(streets):
        for sig, ks in streets[z].items():
            if len(ks) > 1 and mine & set(ks) and tuple(sorted(ks)) not in said:
                said.add(tuple(sorted(ks))); t = "same outfit in %s: %s" % (title.get(z, z), ", ".join("%s (%s)" % (k, outfits[k][0]["name"]) for k in ks))
                (warnings if z == -1 else errors).append(t)
        for sig, ks in plain[z].items():
            if len(ks) > 1 and mine & set(ks) and z != -1 and tuple(sorted(ks)) not in said:
                said.add(tuple(sorted(ks))); warnings.append("same clothes in %s, only the accessories differ: %s" % (title.get(z, z), ", ".join("%s (%s)" % (k, outfits[k][0]["name"]) for k in ks)))
    n = len(mine); print("\nHow often each item is used, %d outfits" % n)
    print("accessories per NPC: " + ", ".join("%d: %d" % (i, count[i]) for i in range(5)))
    for f, c in use.items():
        name = lambda i: "keep" if i == "keep" else (CLOTHES if f in ("top", "bottom") else ACC).get(str(i), {}).get("name", "?")
        print("%s (%d different): " % (f, len(c)) + (", ".join("%s x%d" % (i if f == "glove" or i == "keep" else "%s %s" % (i, name(i)), m) for i, m in c.most_common()) or "none"))
        if f != "glove" and n >= 30:
            for i, m in c.items():
                if i != "keep" and m > max(8, n * 0.08): warnings.append("%s %s (%s) is used %d times: try more variety" % (f, i, name(i), m))
    plaing = use["glove"]["classic"]
    print("NPCs with a glove design: %d of %d" % (n - plaing, n))
    print("\n%d warnings" % len(warnings)); [print("  warning: " + w) for w in warnings]
    print("\n%d errors" % len(errors)); [print("  ERROR: " + e) for e in errors]
    print("\nRESULT: " + ("NOT OK" if errors else "OK")); return 1 if errors else 0
if __name__ == "__main__":
    try: sys.stdout.reconfigure(encoding="utf8")
    except AttributeError: pass
    sys.exit(main(sys.argv[1:]))
