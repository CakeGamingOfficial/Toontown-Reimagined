extends RefCounted
## Corporate Ladder, the Bossbot Field Office's game. The numbers and places both halves
## need, the floors of every layout, the server's half (begin() starts a game and take()
## says which messages count), and Sim: the shared steps every player's computer works out.
## Every place is measured from the middle of its own floor: x east, z south, toward the
## camera. Floors 1 and 3 (counted from 0) are turned half round, because that is how the
## tower is made, and so is the camera.

const _RULES := preload("res://scenes/buildings/building_rules.gd")

const LIMIT := 240.0
const TICK := 0.05
const FLOORS := 4
const LAYOUTS := 5
const TALL := 24.0
const DATA := "res://scenes/buildings/field_ladder_layouts.json"

## The ramp climbs 12 from its foot to the landing where the Big Cheese walks.
const RAMP_X := -36.0
const RAMP_LOW := -41.5
const RAMP_HIGH := -30.5
const RAMP_FOOT := 32.5
const RAMP_TOP := -2.0
const DECK := 12.0
const BOSS_Z := -5.0
const BOSS_LOW := -41.0
const BOSS_HIGH := -31.0
const TURN_Z := 37.0
const WALL := 44.4
const LIFT := Vector2(-36.0, -18.0)
const LIFT_TOP := Vector2(36.0, 18.0)
const TOON_R := 1.0
const WHEEL_R := 1.6
const CART_LOOP := 3.0
const FLUNKY_BACK := 4.6

const PEEL_AIR := 0.7
const PEEL_LAST := 8.0
const BOSS_SLIPS := 2.6
const FLUNKY_SLIPS := 2.2
const SLIP_TIME := 4.0
const WIND_TIME := 0.8
const FIRST_WHEEL := 4.0
const BOSS_PACE := 5.0

## How the lift runs once its Big Cheese is beaten: waiting, up, waiting above, down.
const LIFT_AFTER := 1.5
const LIFT_WAIT := 3.0
const LIFT_UP := 2.5
const LIFT_ABOVE := 1.0
const LIFT_DOWN := 2.0
const LIFT_ROUND := 8.5

## For one Toon, two, three and four. The same for every rating, so each takes as long.
const _TRIPS: Array[int] = [1, 1, 1, 2]
const _EVERY: Array[float] = [5.5, 5.0, 4.6, 4.3, 4.0]
const _FASTER: Array[float] = [1.1, 1.0, 0.95, 0.9]
const _ROLL: Array[float] = [15.0, 16.0, 17.0, 18.0, 19.0]
const _PAIR: Array[int] = [0, 0, 0, 4, 3]
const _CARTS: Array[int] = [1, 1, 2, 2, 2]
const _CART: Array[float] = [7.0, 7.5, 8.0, 8.5, 9.0]


## How many slips each Big Cheese takes.
static func needed(toons: int) -> int:
	return _TRIPS[clampi(toons, 1, 4) - 1]


static func every(stars: int, level: int) -> float:
	return _EVERY[clampi(stars, 1, 5) - 1] * _FASTER[clampi(level, 0, 3)]


static func roll_speed(stars: int) -> float:
	return _ROLL[clampi(stars, 1, 5) - 1]


static func carts(stars: int) -> int:
	return _CARTS[clampi(stars, 1, 5) - 1]


static func cart_speed(stars: int) -> float:
	return _CART[clampi(stars, 1, 5) - 1]


## Two Jokes from each Big Cheese, and two from each Flunky the first time he falls.
static func most_jokes(stars: int) -> int:
	return 2 * FLOORS * (1 + carts(stars))


static func boss_joke(level: int) -> int:
	return level * 2


static func flunky_joke(level: int, cart: int) -> int:
	return FLOORS * 2 + (level * 2 + cart) * 2


static func ramp_y(z: float) -> float:
	return DECK * clampf((32.0 - z) / 34.0, 0.0, 1.0)


## How high the ground is: the ramp and the landing are in the north-west corner.
static func ground(x: float, z: float) -> float:
	return ramp_y(z) if x < -27.0 and z < RAMP_FOOT else 0.0


## 0 is below, 1 is up. The gate is open while he waits below.
static func lift_high(since: float) -> float:
	var at := fposmod(since, LIFT_ROUND)
	if since < 0.0 or at < LIFT_WAIT:
		return 0.0
	if at < LIFT_WAIT + LIFT_UP:
		return smoothstep(0.0, 1.0, (at - LIFT_WAIT) / LIFT_UP)
	if at < LIFT_WAIT + LIFT_UP + LIFT_ABOVE:
		return 1.0
	return 1.0 - smoothstep(0.0, 1.0, (at - LIFT_WAIT - LIFT_UP - LIFT_ABOVE) / LIFT_DOWN)


static func layout_of(run: Dictionary) -> int:
	var picked: Variant = run.get("layout", 1)
	if not (picked is int or picked is float):
		return 1
	var found := int(picked)
	return found if found >= 1 and found <= LAYOUTS else 1


static var _book: Dictionary = {}


## The file with every layout. Only a player's computer reads it, never the server.
static func book() -> Dictionary:
	if _book.is_empty():
		var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		if raw is Dictionary:
			_book = raw
	return _book


## The four floors of a layout. One that isn't there is layout 1.
static func floors(layout: int) -> Array[Plan]:
	var picked: Dictionary = {}
	for item: Variant in book().get("layouts", []):
		if item is Dictionary:
			var id := int((item as Dictionary).get("id", 0))
			if id == layout or (picked.is_empty() and id == 1):
				picked = item
	var made: Array[Plan] = []
	var rows: Array = picked.get("floors", [])
	for level: int in FLOORS:
		var plan := Plan.new()
		plan.read(rows[level] if level < rows.size() else {}, book().get("kinds", {}), book().get("looks", {}), level)
		made.append(plan)
	return made


## A box, maybe turned. Toons can't stand close behind a tall one, where the camera can't
## see them, so for them it reaches `shade` further north.
class Solid:
	var x := 0.0
	var z := 0.0
	var cos_h := 1.0
	var sin_h := 0.0
	var hx := 1.0
	var hz := 1.0
	var high := 1.0
	var shade := 0.0
	## The furthest any part of it is from its middle.
	var reach := 1.0
	var kind := ""

	func _init(at_x: float, at_z: float, turn: float, half_x: float, half_z: float, tall: float, called: String) -> void:
		x = at_x
		z = at_z
		cos_h = cos(deg_to_rad(turn))
		sin_h = sin(deg_to_rad(turn))
		hx = half_x
		hz = half_z
		high = tall
		kind = called
		shade = maxf(0.75 * (tall - 3.4) - 0.6, 0.0)
		reach = sqrt(half_x * half_x + half_z * half_z)

	## How far outside it a place is. Less than 0 is inside.
	func away(px: float, pz: float) -> float:
		var ox := px - x
		var oz := pz - z
		var dx := absf(ox * cos_h - oz * sin_h) - hx
		var dz := absf(ox * sin_h + oz * cos_h) - hz
		if dx > 0.0 and dz > 0.0:
			return sqrt(dx * dx + dz * dz)
		return maxf(dx, dz)

	## The same for a Toon, with the shade behind it.
	func away_toon(px: float, pz: float) -> float:
		var near := away(px, pz)
		var back := shade
		while back > 0.0:
			near = minf(near, away(px, pz + back))
			back -= 0.8
		return near

	## The way out for a Toon, and how far it is to `gap` clear of it. Zero if already clear.
	func push(px: float, pz: float, gap: float) -> Vector2:
		var ox := px - x
		var oz := pz - z
		if absf(ox) > reach + gap or oz > reach + gap or oz < -reach - gap - shade:
			return Vector2.ZERO
		var best := 0.0
		var near := away(px, pz)
		var back := shade
		while back > 0.0:
			var there := away(px, pz + back)
			if there < near:
				near = there
				best = back
			back -= 0.8
		if near >= gap:
			return Vector2.ZERO
		oz += best
		var lx := ox * cos_h - oz * sin_h
		var lz := ox * sin_h + oz * cos_h
		var dx := absf(lx) - hx
		var dz := absf(lz) - hz
		var way := Vector2.ZERO
		if dx > 0.0 and dz > 0.0:
			way = Vector2(signf(lx) * dx, signf(lz) * dz) / maxf(near, 0.001)
		elif dx > dz:
			way = Vector2(1.0 if lx >= 0.0 else -1.0, 0.0)
		else:
			way = Vector2(0.0, 1.0 if lz >= 0.0 else -1.0)
		return Vector2(way.x * cos_h + way.y * sin_h, -way.x * sin_h + way.y * cos_h) * (gap - near)


## A mail cart's loop: two straights 6 apart with round ends.
class Loop:
	var ax := 0.0
	var az := 0.0
	var bx := 0.0
	var bz := 0.0
	var ux := 1.0
	var uz := 0.0
	var straight := 1.0
	var around := 1.0
	## Set by at().
	var x := 0.0
	var z := 0.0
	var way_x := 1.0
	var way_z := 0.0

	func _init(row: Array) -> void:
		ax = float(row[0])
		az = float(row[1])
		bx = float(row[2])
		bz = float(row[3])
		straight = maxf(Vector2(ax, az).distance_to(Vector2(bx, bz)), 0.1)
		ux = (bx - ax) / straight
		uz = (bz - az) / straight
		around = 2.0 * straight + TAU * CART_LOOP

	func at(far: float) -> void:
		var d := fposmod(far, around)
		var rx := -uz * CART_LOOP
		var rz := ux * CART_LOOP
		var half := PI * CART_LOOP
		if d < straight:
			x = ax + ux * d + rx
			z = az + uz * d + rz
			way_x = ux
			way_z = uz
			return
		d -= straight
		if d < half:
			var a := d / CART_LOOP
			x = bx + rx * cos(a) + ux * CART_LOOP * sin(a)
			z = bz + rz * cos(a) + uz * CART_LOOP * sin(a)
			way_x = uz * sin(a) + ux * cos(a)
			way_z = -ux * sin(a) + uz * cos(a)
			return
		d -= half
		if d < straight:
			x = bx - ux * d - rx
			z = bz - uz * d - rz
			way_x = -ux
			way_z = -uz
			return
		var b := (d - straight) / CART_LOOP
		x = ax - rx * cos(b) - ux * CART_LOOP * sin(b)
		z = az - rz * cos(b) - uz * CART_LOOP * sin(b)
		way_x = -uz * sin(b) - ux * cos(b)
		way_z = ux * sin(b) - uz * cos(b)


## One furnished floor.
class Plan:
	const WIDE := 89
	const DEEP := 87
	var called := ""
	var level := 0
	var arrive := Vector2.ZERO
	var rest := Vector2.ZERO
	var bowls := PackedVector2Array()
	var loops: Array[Loop] = []
	## Kind, x, z, turn and sometimes height, and the walls as the file has them.
	var props: Array = []
	var walls: Array = []
	## Carpets and tiles, as the file has them.
	var patches: Array = []
	var solids: Array[Solid] = []
	## What the last wheel() ran into.
	var struck := ""
	## Every whole place: 0 free but shut in, 1 in the way, 2 where a Toon can get to.
	var grid := PackedByteArray()

	func read(row: Dictionary, kinds: Dictionary, looks: Dictionary, index: int) -> void:
		level = index
		called = String(row.get("name", ""))
		patches = row.get("floor", []) if row.get("floor", []) is Array else []
		arrive = _pair(row.get("arrive", [0, 38] if index == 0 else [36, 4]))
		rest = _pair(row.get("break", row.get("break_room", [34, -36.5])))
		for item: Variant in row.get("bowls", row.get("fruit", [])):
			bowls.append(_pair(item))
		for item: Variant in row.get("loops", row.get("carts", [])):
			loops.append(Loop.new(item))
		props = row.get("props", [])
		walls = row.get("walls", [])
		for prop: Array in props:
			var kind: Array = kinds.get(String(prop[0]), [])
			if kind.size() > 6 and int(kind[6]) != 0:
				solids.append(Solid.new(float(prop[1]), float(prop[2]), float(prop[3]), float(kind[3]), float(kind[4]), float(kind[5]), String(prop[0])))
		for wall: Dictionary in walls:
			# Above this it is clear glass, so it hides nobody.
			var tall := float(wall.get("h", 6.0))
			var about: Variant = looks.get(String(wall.get("look", "")), {})
			if about is Dictionary:
				tall = minf(tall, float((about as Dictionary).get("opaque", tall)))
			solids.append(Solid.new(float(wall.get("x", 0.0)), float(wall.get("z", 0.0)), float(wall.get("yaw", 0.0)), float(wall.get("w", 1.0)) * 0.5, float(wall.get("d", 1.0)) * 0.5, tall, "wall"))
		solids.append(Solid.new(rest.x, rest.y - 1.8, 0.0, 9.3, 5.4, 11.0, "break"))
		for bowl: Vector2 in bowls:
			solids.append(Solid.new(bowl.x, bowl.y, 0.0, 1.6, 1.6, 4.0, "bowl"))
		if index > 0:
			# It reaches the wall, so nobody can be behind it.
			solids.append(Solid.new(37.0, 18.0, 0.0, 7.0, 5.9, 10.0, "lift"))

	func cake() -> Vector2:
		return rest + Vector2(0.0, 6.6)

	func _pair(item: Variant) -> Vector2:
		return Vector2(float((item as Array)[0]), float((item as Array)[1])) if item is Array and (item as Array).size() > 1 else Vector2.ZERO

	## How far a wheel gets from the ramp's foot before it breaks on something.
	func wheel(from_x: float, angle: float) -> float:
		var ux := cos(deg_to_rad(angle))
		var uz := -sin(deg_to_rad(angle))
		struck = "wall"
		# Its front edge counts at the room's own walls.
		var far := ceilf(minf((WALL - from_x) / maxf(ux, 0.001) - 3.0, (TURN_Z + WALL) / maxf(-uz, 0.001) - 3.0) * 2.0) * 0.5
		for solid: Solid in solids:
			var ox := solid.x - from_x
			var oz := solid.z - TURN_Z
			var ahead := ox * ux + oz * uz
			var side := absf(oz * ux - ox * uz)
			var span := solid.reach + WHEEL_R
			if side >= span or ahead < -span or ahead - span >= far:
				continue
			var d := maxf(floorf((ahead - span) * 2.0) * 0.5, 0.5)
			while d < far and d < ahead + span:
				if solid.away(from_x + ux * d, TURN_Z + uz * d) < WHEEL_R:
					far = d
					struck = solid.kind
					break
				d += 0.5
		return far

	## Whether a Toon fits here: inside the walls, off the ramp's side, clear of everything.
	func fits(x: float, z: float, gap: float = TOON_R) -> bool:
		if x < -44.0 or x > 44.0 or z < -44.0 or z > 42.0 or (x < -27.0 and z < RAMP_FOOT):
			return false
		for solid: Solid in solids:
			if solid.away_toon(x, z) < gap:
				return false
		return true

	func cell(x: float, z: float) -> int:
		return clampi(roundi(z) + 44, 0, DEEP - 1) * WIDE + clampi(roundi(x) + 44, 0, WIDE - 1)

	func reached(x: float, z: float) -> bool:
		return not grid.is_empty() and grid[cell(x, z)] == 2

	func make_grid() -> void:
		if not grid.is_empty():
			return
		grid.resize(WIDE * DEEP)
		grid.fill(0)
		for z: int in range(-44, 33):
			for x: int in range(-44, -27):
				grid[cell(x, z)] = 1
		for solid: Solid in solids:
			var span := ceili(solid.reach + TOON_R)
			for z: int in range(maxi(roundi(solid.z - solid.shade) - span, -44), mini(roundi(solid.z) + span, 42) + 1):
				for x: int in range(maxi(roundi(solid.x) - span, -44), mini(roundi(solid.x) + span, 44) + 1):
					if solid.away_toon(x, z) <= TOON_R:
						grid[cell(x, z)] = 1
		var todo := PackedInt32Array([cell(arrive.x, arrive.y)])
		grid[todo[0]] = 2
		while not todo.is_empty():
			var at := todo[todo.size() - 1]
			todo.remove_at(todo.size() - 1)
			var across := at % WIDE
			if across > 0 and grid[at - 1] == 0:
				grid[at - 1] = 2
				todo.append(at - 1)
			if across < WIDE - 1 and grid[at + 1] == 0:
				grid[at + 1] = 2
				todo.append(at + 1)
			if at >= WIDE and grid[at - WIDE] == 0:
				grid[at - WIDE] = 2
				todo.append(at - WIDE)
			if at + WIDE < grid.size() and grid[at + WIDE] == 0:
				grid[at + WIDE] = 2
				todo.append(at + WIDE)

	## The nearest place a Toon can get to.
	func open_spot(x: float, z: float) -> Vector2:
		make_grid()
		var best := arrive
		var best_far := INF
		for ring: int in 30:
			for step_z: int in range(-ring, ring + 1):
				for step_x: int in range(-ring, ring + 1):
					if maxi(absi(step_x), absi(step_z)) != ring:
						continue
					var at := Vector2(clampf(roundf(x) + step_x, -44.0, 44.0), clampf(roundf(z) + step_z, -44.0, 42.0))
					var far := at.distance_squared_to(Vector2(x, z))
					if far < best_far and reached(at.x, at.y):
						best_far = far
						best = at
			if best_far < float(ring * ring):
				break
		return best


# ---- The shared steps ----


class Wheel:
	const NONE := 0
	const RAMP := 1
	const OUT := 2
	var state := 0
	var x := 0.0
	var z := 0.0
	var was_x := 0.0
	var was_z := 0.0
	var from_x := 0.0
	var angle := 0.0
	var ux := 1.0
	var uz := 0.0
	## How far along the floor it is, and how far it will get.
	var far := 0.0
	var last := 0.0
	## Everything it has rolled, to turn it by.
	var rolled := 0.0


class Peel:
	var serial := 0
	var x := 0.0
	var z := 0.0
	var air := 0.0
	var left := 0.0
	var peer := 0


class Cart:
	var loop: Loop
	var far := 0.0
	var was := 0.0
	var x := 0.0
	var z := 0.0
	var way_x := 1.0
	var way_z := 0.0
	var man_x := 0.0
	var man_z := 0.0
	var slip := 0.0
	var fell := false


class Level:
	var roll := RandomNumberGenerator.new()
	var plan: Plan
	var visitors := 0
	var x := RAMP_X
	var was_x := RAMP_X
	var to := RAMP_X
	var next := FIRST_WHEEL - WIND_TIME
	var wind := 0.0
	var slip := 0.0
	var slips := 0
	var rolls := 0
	## When he was beaten, or -1.
	var down_at := -1.0
	var wheels: Array[Wheel] = []
	var carts: Array[Cart] = []
	var peels: Array[Peel] = []

	func up() -> bool:
		return down_at < 0.0


## Worked out 0.05 seconds at a time, from the seed, the stars, the party and the messages.
## Nothing in here may look at a Toon's place, the frame time or any other random number.
class Sim:
	const GRAIN := 1.0 / 256.0
	const WHEELS := 6
	const PEELS := 8
	## What `tell` is called with: one of these, the floor, a number and a place.
	const TELL_WIND := 0
	const TELL_ROLL := 1
	const TELL_BURST := 2
	const TELL_SLIP := 3
	const TELL_BEATEN := 4
	const TELL_FLUNKY := 5
	const TELL_LAND := 6
	var age := 0.0
	var opened_at := -1.0
	var levels: Array[Level] = []
	## Which floor everybody is on, and who has a banana. By peer.
	var where: Dictionary[int, int] = {}
	var holds: Dictionary[int, bool] = {}
	var tell: Callable
	var need := 1
	var _stars := 1
	var _thrown := 0
	var _speed := 15.0
	var _cart_speed := 7.0

	func begin(seed_value: int, stars: int, toons: int, plans: Array[Plan]) -> void:
		_stars = clampi(stars, 1, 5)
		need = _TRIPS[clampi(toons, 1, 4) - 1]
		_speed = _ROLL[_stars - 1]
		_cart_speed = _CART[_stars - 1]
		for index: int in FLOORS:
			var level := Level.new()
			level.plan = plans[index]
			level.roll.seed = maxi(seed_value, 1) * 8 + index
			level.visitors = clampi(toons, 1, 4) if index == 0 else 0
			for count: int in WHEELS:
				level.wheels.append(Wheel.new())
			for count: int in PEELS:
				level.peels.append(Peel.new())
			for count: int in mini(_CARTS[_stars - 1], level.plan.loops.size()):
				var cart := Cart.new()
				cart.loop = level.plan.loops[count]
				cart.far = snappedf(level.roll.randf() * cart.loop.around, GRAIN)
				_place_cart(cart)
				cart.was = cart.far
				level.carts.append(cart)
			levels.append(level)

	func opened() -> bool:
		return opened_at >= 0.0

	## A message everybody has. It is used on the step it was stamped for.
	func act(op: String, peer: int, n: int, x: float, z: float) -> void:
		match op:
			"peel":
				holds[peer] = true
			"throw":
				holds.erase(peer)
				_thrown += 1
				if n < 0 or n >= FLOORS:
					return
				var level := levels[n]
				var best := level.peels[0]
				for peel: Peel in level.peels:
					if peel.left <= 0.0:
						best = peel
						break
					if peel.serial < best.serial:
						best = peel
				best.serial = _thrown
				best.x = snappedf(x, GRAIN)
				best.z = snappedf(z, GRAIN)
				best.air = PEEL_AIR
				best.left = PEEL_LAST
				best.peer = peer
			"trip":
				if n >= 0 and n < FLOORS and levels[n].up():
					var level := levels[n]
					level.down_at = age
					level.slip = 0.0
					level.wind = 0.0
					level.slips = need
					_burst_all(n)
					_say(TELL_BEATEN, n, 0, level.x, BOSS_Z)
			"up":
				var from := int(where.get(peer, 0))
				if n <= from or n >= FLOORS:
					return
				holds.erase(peer)
				where[peer] = n
				levels[from].visitors = maxi(levels[from].visitors - 1, 0)
				levels[n].visitors += 1
				if levels[from].visitors == 0:
					# Nobody is there to see it, so it stands still from now on.
					_burst_all(from)
			"open":
				opened_at = age
				for index: int in FLOORS:
					_burst_all(index)

	## Seconds since this floor's lift began to run. Less than 0: it is still shut.
	func lift_age(level: int) -> float:
		return age - levels[level].down_at - LIFT_AFTER if not levels[level].up() else -1.0

	func step() -> void:
		age += TICK
		for index: int in FLOORS:
			if levels[index].visitors > 0:
				_step_level(index)

	func _step_level(index: int) -> void:
		var level := levels[index]
		level.was_x = level.x
		if opened_at < 0.0:
			if level.up():
				_step_boss(index)
			for number: int in WHEELS:
				if level.wheels[number].state != Wheel.NONE:
					_step_wheel(index, number)
			for number: int in level.carts.size():
				_step_cart(index, number)
		else:
			for cart: Cart in level.carts:
				cart.was = cart.far
				cart.slip = maxf(cart.slip - TICK, 0.0)
		for peel: Peel in level.peels:
			if peel.air > 0.0:
				peel.air -= TICK
				if peel.air <= 0.0001:
					peel.air = 0.0
					_say(TELL_LAND, index, peel.serial, peel.x, peel.z)
			elif peel.left > 0.0:
				peel.left -= TICK

	func _step_boss(index: int) -> void:
		var level := levels[index]
		if level.slip > 0.0:
			level.slip = maxf(level.slip - TICK, 0.0)
			return
		level.next -= TICK
		if level.wind > 0.0:
			level.wind -= TICK
			if level.wind <= 0.0001:
				level.wind = 0.0
				level.rolls += 1
				_let_go(index, level.x)
				var pair := _PAIR[_stars - 1]
				if pair > 0 and level.rolls % pair == 0:
					_let_go(index, clampf(level.x + (6.0 if level.x < RAMP_X else -6.0), BOSS_LOW, BOSS_HIGH))
				level.to = snappedf(level.roll.randf_range(BOSS_LOW, BOSS_HIGH), GRAIN)
		else:
			level.x = snappedf(move_toward(level.x, level.to, BOSS_PACE * TICK), GRAIN)
			if level.next <= 0.0001:
				level.next = _EVERY[_stars - 1] * _FASTER[index]
				level.wind = WIND_TIME
				_say(TELL_WIND, index, 0, level.x, BOSS_Z)
		for peel: Peel in level.peels:
			if peel.left <= 0.0 or peel.air > 0.0:
				continue
			var dx := peel.x - level.x
			var dz := peel.z - BOSS_Z
			if dx * dx + dz * dz < BOSS_SLIPS * BOSS_SLIPS:
				peel.left = 0.0
				level.slip = SLIP_TIME
				level.wind = 0.0
				level.next = maxf(level.next, 0.5)
				# Only the server's word beats him, so if two computers ever disagreed he
				# could still be beaten.
				level.slips = mini(level.slips + 1, need - 1)
				_say(TELL_SLIP, index, peel.serial, level.x, BOSS_Z)
				return

	func _let_go(index: int, x: float) -> void:
		var level := levels[index]
		var angle := snappedf(level.roll.randf_range(4.0, 60.0), GRAIN)
		for number: int in WHEELS:
			var wheel := level.wheels[number]
			if wheel.state != Wheel.NONE:
				continue
			wheel.state = Wheel.RAMP
			wheel.from_x = x
			wheel.x = x
			wheel.z = BOSS_Z + 1.0
			wheel.was_x = wheel.x
			wheel.was_z = wheel.z
			wheel.angle = angle
			wheel.ux = cos(deg_to_rad(angle))
			wheel.uz = -sin(deg_to_rad(angle))
			wheel.far = 0.0
			wheel.rolled = 0.0
			wheel.last = level.plan.wheel(x, angle)
			_say(TELL_ROLL, index, number, x, wheel.z)
			return

	func _step_wheel(index: int, number: int) -> void:
		var level := levels[index]
		var wheel := level.wheels[number]
		wheel.was_x = wheel.x
		wheel.was_z = wheel.z
		var step := _speed * TICK
		wheel.rolled += step
		if wheel.state == Wheel.RAMP:
			wheel.z += step
			if wheel.z < TURN_Z:
				return
			wheel.state = Wheel.OUT
			wheel.far = wheel.z - TURN_Z
		else:
			wheel.far += step
		wheel.x = wheel.from_x + wheel.ux * minf(wheel.far, wheel.last)
		wheel.z = TURN_Z + wheel.uz * minf(wheel.far, wheel.last)
		if wheel.far >= wheel.last:
			_burst(index, number)
			return
		for cart: Cart in level.carts:
			var ox := wheel.x - cart.x
			var oz := wheel.z - cart.z
			var along := absf(ox * cart.way_x + oz * cart.way_z)
			var side := absf(oz * cart.way_x - ox * cart.way_z)
			ox = wheel.x - cart.man_x
			oz = wheel.z - cart.man_z
			if (along < 3.2 + WHEEL_R and side < 2.0 + WHEEL_R) or ox * ox + oz * oz < 6.25:
				_burst(index, number)
				return

	func _burst(index: int, number: int) -> void:
		var wheel := levels[index].wheels[number]
		wheel.state = Wheel.NONE
		_say(TELL_BURST, index, number, wheel.x, wheel.z)

	func _burst_all(index: int) -> void:
		for number: int in WHEELS:
			if levels[index].wheels[number].state != Wheel.NONE:
				_burst(index, number)

	func _place_cart(cart: Cart) -> void:
		cart.loop.at(cart.far - FLUNKY_BACK)
		cart.man_x = cart.loop.x
		cart.man_z = cart.loop.z
		cart.loop.at(cart.far)
		cart.x = cart.loop.x
		cart.z = cart.loop.z
		cart.way_x = cart.loop.way_x
		cart.way_z = cart.loop.way_z

	func _step_cart(index: int, number: int) -> void:
		var level := levels[index]
		var cart := level.carts[number]
		cart.was = cart.far
		if cart.slip > 0.0:
			cart.slip = maxf(cart.slip - TICK, 0.0)
			return
		cart.far = snappedf(cart.far + _cart_speed * TICK, GRAIN)
		if cart.far >= cart.loop.around:
			cart.far -= cart.loop.around
			cart.was -= cart.loop.around
		_place_cart(cart)
		for peel: Peel in level.peels:
			if peel.left <= 0.0 or peel.air > 0.0:
				continue
			var dx := peel.x - cart.man_x
			var dz := peel.z - cart.man_z
			if dx * dx + dz * dz < FLUNKY_SLIPS * FLUNKY_SLIPS:
				peel.left = 0.0
				cart.slip = SLIP_TIME
				_say(TELL_FLUNKY, index, number * 2 + (0 if cart.fell else 1), cart.man_x, cart.man_z)
				cart.fell = true
				return

	func _say(what: int, level: int, b: int, x: float, z: float) -> void:
		if tell.is_valid():
			tell.call(what, level, b, x, z)


# ---- The server's half ----


## Fills in a run's "game" as its floor starts. The party is counted once, here.
static func begin(run: Dictionary) -> void:
	var toons := _RULES.maze_team(run)
	run["game"] = {
		"party": toons, "need": needed(toons),
		"slips": [0, 0, 0, 0], "slipped_at": [-9.0, -9.0, -9.0, -9.0], "down": [],
		"at": {}, "holds": {}, "thrown": {}, "count": 0,
	}


## True to accept a message and pass it on to everybody. `age` is in game seconds, without
## the briefing. Anyone can send anything, so nothing here is taken on trust.
static func take(run: Dictionary, peer: int, op: String, n: int, x: float, y: float, h: float, age: float) -> bool:
	if not (run.get("game") is Dictionary) or not (is_finite(x) and is_finite(y) and is_finite(h)):
		return false
	var game: Dictionary = run["game"]
	if op == "trip":
		return _in_party(run, peer) and _trip(run, game, n, x, age)
	if not _stands(run, peer):
		return false
	var holds: Dictionary = game["holds"]
	var at: Dictionary = game["at"]
	var level := int(at.get(peer, 0))
	match op:
		"peel":
			@warning_ignore("integer_division")
			if n < 0 or n >= FLOORS * 2 or n / 2 != level or holds.has(peer):
				return false
			holds[peer] = true
			return true
		"throw":
			if n != level or not holds.has(peer) or absf(x) > 45.0 or absf(y) > 45.0:
				return false
			holds.erase(peer)
			game["count"] = int(game["count"]) + 1
			(game["thrown"] as Dictionary)[int(game["count"])] = [n, x, y]
			return true
		"up":
			var opened := float(run.get("maze_open", -1.0)) >= 0.0
			if n < 1 or n >= FLOORS or n <= level:
				return false
			if not (opened and n == FLOORS - 1) and not (n == level + 1 and (game["down"] as Array).has(level)):
				return false
			at[peer] = n
			holds.erase(peer)
			return true
	return false


## Everybody who sees a Big Cheese slip says so, and the first one counts. Only the slip
## that beats him goes out to all.
static func _trip(run: Dictionary, game: Dictionary, n: int, peel_at: float, age: float) -> bool:
	var peel := int(peel_at)
	var thrown: Dictionary = game["thrown"]
	var down: Array = game["down"]
	if n < 0 or n >= FLOORS or down.has(n) or not thrown.has(peel):
		return false
	var row: Array = thrown[peel]
	# He walks up and down one line at the top of his ramp.
	if int(row[0]) != n or float(row[1]) > -28.0 or absf(float(row[2]) - BOSS_Z) > BOSS_SLIPS + 0.1:
		return false
	var before: Array = game["slipped_at"]
	if age - float(before[n]) < SLIP_TIME - 1.0:
		return false
	before[n] = age
	thrown.erase(peel)
	var slips: Array = game["slips"]
	slips[n] = int(slips[n]) + 1
	# Toons who leave or go sad make it easier for the rest, and it never gets harder again.
	game["need"] = mini(int(game["need"]), needed(maxi(_standing_count(run), 1)))
	if int(slips[n]) < int(game["need"]):
		return false
	down.append(n)
	if down.size() == FLOORS and float(run.get("maze_open", -1.0)) < 0.0:
		run["maze_open"] = float(run.get("maze_age", 0.0))
	return true


static func _in_party(run: Dictionary, peer: int) -> bool:
	for item: Variant in run.get("toons", []):
		if item is Dictionary and int((item as Dictionary).get("id", 0)) == peer:
			return true
	return false


static func _stands(run: Dictionary, peer: int) -> bool:
	for item: Variant in run.get("toons", []):
		if item is Dictionary and int((item as Dictionary).get("id", 0)) == peer:
			return int((item as Dictionary).get("hp", 0)) > 0
	return false


static func _standing_count(run: Dictionary) -> int:
	var found := 0
	for item: Variant in run.get("toons", []):
		if item is Dictionary and int((item as Dictionary).get("hp", 0)) > 0:
			found += 1
	return found
