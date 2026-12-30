extends SceneTree

## Checks that a Cog walking the street can join an ordinary battle, and never an ambush.
## Run it with a save folder of its own, like check.gd.


func _initialize() -> void:
	await process_frame
	var script := GDScript.new()
	script.source_code = "extends \"res://scenes/battle/street_fights.gd\"\nfunc _find_cog(_d: int, _s: String, id: int) -> Dictionary:\n\treturn {\"id\": id, \"code\": \"cc\", \"name\": \"Cold Caller\", \"dept\": \"s\", \"level\": 1, \"phase\": 1, \"pos\": [0.0, 0.0, 0.0]}\nfunc _process(_delta: float) -> void:\n\tpass\n"
	script.reload()
	var bad := 0
	var district := 1
	for ambush: bool in [false, true]:
		var fights := script.new() as Node
		root.add_child(fights)
		fights.call("open_task", district, "silly_street", 1, {"origin": [0.0, 0.0, 0.0], "yaw": 180.0, "name": "Toon", "hp": 15, "max": 15, "key": "190:0", "spot": 0, "ambush": ambush, "cogs": [{"code": "f", "level": 1, "wave": 0, "at": [0.0, 0.0, 3.0]}]})
		var rows: Array = fights.get("_fights")
		if rows.size() != 1:
			print("PROBLEM the battle did not open")
			bad += 1
			continue
		# A Cog from the street only joins some of the time, so it gets plenty of tries.
		var answer := "leave"
		for _try in 300:
			if answer == "leave":
				answer = String(fights.call("walk_into_battle", district, "silly_street", 99, Vector3(1.0, 0.0, 1.0)))
		var many := (rows[0]["cogs"] as Array).size()
		print("ambush %s: the street Cog %s, %d Cogs in the battle" % [ambush, answer, many])
		if answer != ("leave" if ambush else "joined") or many != (1 if ambush else 2):
			print("PROBLEM ambush %s" % ambush)
			bad += 1
		fights.queue_free()
	print("ambush: 2 checked, %d problems" % bad)
	quit(1 if bad > 0 else 0)
