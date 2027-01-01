class_name Rounds
extends RefCounted
## Host only. Decides everything random (modes, arenas, twists, chaos, gifts) and runs each mode's rules.

const WHEEL_TIME := 5.5
const COUNT_TIME := 2.4
const OVER_TIME := 4.5
const START_PARTS := 3

var g: Game
var cfg := {}
var bot_skill := 1
var playlist := []          # [[mode, arena], ...]
var recent_twists := []     # survives rematches so the same twist isn't drawn twice in a row
var recent_arenas := []
var alive_order := []
var _gift_t := 0.0
var _gift_kinds := []
var _trap_t := 0.0
var _chaos := []            # [time, key]
var _shuffle_t := 0.0
var _rain_t := 0.0
var _bank_t := {}
var _tile_plan := []
var _toast_t := 0.0
var _junk_t := 0.0
var _plug_t := 0.0
var _goose_len := 15.0
var _deaths := {}
var _round_wins := {}
var _beeped := 99


func _init(game: Game) -> void:
	g = game


# ================================================================ match flow

## cfg: mode, arena ("random" allowed), chaos 0..2, banned twists, skill, teams, force_twists (tests)
func start(config: Dictionary) -> void:
	cfg = config
	bot_skill = cfg.skill
	playlist.clear()
	var modes := []
	if cfg.mode == "mix":
		modes = ["crop", "last", "ball", "goose"]
		modes.shuffle()
		modes = modes.slice(0, 3)
	else:
		for i in Content.MODES[cfg.mode].rounds: modes.append(cfg.mode)
	for m: String in modes:
		var a: String = cfg.arena
		if a == "random" or cfg.mode == "mix": a = _fresh(Content.ARENAS.keys(), recent_arenas, 2)
		playlist.append([m, a])
	for c: Car in g.cars.values():
		c.score = 0
		c.awards = {}
	g.team_score = [0, 0]
	_round_wins.clear()
	_begin(0)


func _fresh(from: Array, recent: Array, memory: int) -> String:
	var ok := from.filter(func(k: String) -> bool: return k not in recent)
	var k: String = (ok if not ok.is_empty() else from).pick_random()
	recent.append(k)
	while recent.size() > memory: recent.pop_front()
	return k


func pick_twists() -> Array:
	if cfg.has("force_twists"): return cfg.force_twists
	var pool := Content.TWISTS.keys().filter(func(k: String) -> bool:
		return k not in cfg.banned and (cfg.chaos > 0 or Content.TWISTS[k].gentle))
	if pool.is_empty(): return []
	var out := [_fresh(pool, recent_twists, mini(4, pool.size() - 1))]
	if cfg.chaos == 2 and pool.size() > 1:
		# The second one must not fight the first over the same rule.
		var used: Array = Content.TWISTS[out[0]].mods.keys()
		var rest := pool.filter(func(k: String) -> bool: return k != out[0] and not Content.TWISTS[k].mods.keys().any(func(m: String) -> bool: return m in used) and not (used + Content.TWISTS[k].mods.keys()).has_all(["scale", "giant"]) and not (used + Content.TWISTS[k].mods.keys()).has_all(["same", "shuffle"]))
		if not rest.is_empty(): out.append(rest.pick_random())
	return out


func _begin(i: int) -> void:
	g.round_i = i
	var mode: String = playlist[i][0]
	var info: Dictionary = Content.MODES[mode]
	var twists := pick_twists()
	var teams: bool = mode == "ball" or (cfg.teams and info.teams)
	var n := 0
	for c: Car in g.cars.values():
		c.team = n % 2 if teams else -1
		n += 1
		c.parts = []
		c.abilities = []
		c.ability_cd = [0.0, 0.0, 0.0]
		c.flags = 0
		c.bump_time.clear()
	g.ev("roster", [g._roster()])
	g._later.clear()
	g.magnets.clear()
	g.jam_trails.clear()
	_deaths.clear()
	alive_order.clear()
	var giant := -1
	if "giant" in twists: giant = g.cars.keys().pick_random()
	g.ev("round", [{"mode": mode, "arena": playlist[i][1], "seed": randi(), "twists": twists, "index": i, "count": playlist.size(), "chaos": cfg.chaos, "teams": teams, "giant": giant, "tune": Save.tune}])
	var k := 0
	for c: Car in g.cars.values():
		c.refresh_stats()
		_place(c, g.arena.spawn_point(k, g.cars.size()))
		k += 1
		for p in START_PARTS: c.parts.append([Content.PARTS.keys().pick_random(), c.color_i, 0.0])
		g.send_parts(c)
	if mode == "goose": _give_goose(g.active_cars().pick_random(), true)
	_gift_t = 2.0
	_gift_kinds.clear()
	_trap_t = 9.0
	_shuffle_t = 0.0
	_rain_t = 2.0
	_toast_t = 7.0
	_junk_t = 1.0
	_plug_t = 0.0
	_beeped = 99
	_plan_chaos(info.time if info.time > 0.0 else 100000.0)
	_plan_tiles(info.time)
	if mode == "ball": kickoff()
	g.ev("score", g._scores())
	g.ev("phase", ["wheel", WHEEL_TIME if not cfg.get("quick", false) else .1])


func _place(c: Car, p: Vector3) -> void:
	c.teleport(p + Vector3.UP * (c.radius + .05))
	c.vel = Vector3.ZERO
	c.yaw = atan2(p.x, p.z)
	for k in ["spin", "charge", "dash_t", "dash_cd", "brace_t", "brace_cd", "stun_t", "rocket_t", "bubble_t", "scramble_t", "jam_t"]: c[k] = 0.0
	c.protect_t = 2.0


func _plan_chaos(length: float) -> void:
	_chaos.clear()
	var n: int = [1, randi_range(1, 2), 3][cfg.chaos]
	if cfg.has("force_chaos"):
		_chaos = [[8.0, cfg.force_chaos]]
		return
	var pool := Content.CHAOS.keys()
	if g.mode == "ball": pool.erase("beachball")
	if length > 1000.0:
		for i in 200: _chaos.append([30.0 + i * (70.0 - cfg.chaos * 20.0) + randf() * 15.0, pool.pick_random()])
		return
	pool.shuffle()
	for i in n:
		_chaos.append([length * (.22 + .6 * (i + randf() * .6) / n), pool[i % pool.size()]])


func _plan_tiles(length: float) -> void:
	_tile_plan.clear()
	if g.mode != "last": return
	var order := range(Arena.N * Arena.N)
	order.sort_custom(func(a: int, b: int) -> bool: return a < b)
	var weight := {}
	for i: int in order: weight[i] = g.arena.tile_pos(i).length() + randf() * 9.0
	order.sort_custom(func(a: int, b: int) -> bool: return weight[a] > weight[b])
	# Lose most of the floor by 75% of the time; the last island shrinks slowly after that.
	for i in order.size() - 2:
		_tile_plan.append([5.0 + (length * .72) * pow(float(i) / order.size(), .85), order[i]])


func tick(dt: float) -> void:
	g.phase_t -= dt
	match g.phase:
		"wheel":
			if g.phase_t <= 0.0: g.ev("phase", ["count", COUNT_TIME if not cfg.get("quick", false) else .1])
		"count":
			if g.phase_t <= 0.0:
				var t: float = Content.MODES[g.mode].time
				g.ev("phase", ["play", cfg.get("length", t) if t > 0.0 else 1e9])
		"play":
			_play(dt)
			var s := int(ceilf(g.phase_t))
			if s <= 5 and s < _beeped and s > 0:
				_beeped = s
				g.ev("banner", [str(s), .8, "beep"])
			if g.phase_t <= 0.0: _end_round()
		"over":
			if g.phase_t <= 0.0:
				if g.round_i + 1 < playlist.size(): _begin(g.round_i + 1)
				else: _results()


func _end_round() -> void:
	if g.phase != "play": return
	match g.mode:
		"last", "goose":
			for c: Car in g.active_cars(): _outlived(c)
	g.goose_t = 0.0
	g.ev("phase", ["over", OVER_TIME if not cfg.get("quick", false) else .1])
	g.ev("banner", ["ROUND OVER!", 2.5, ""])


func winners() -> Array:
	if g.use_teams:
		if g.team_score[0] == g.team_score[1]: return []
		var w := 0 if g.team_score[0] > g.team_score[1] else 1
		return g.cars.values().filter(func(c: Car) -> bool: return c.team == w).map(func(c: Car) -> int: return c.id)
	var best := 1
	for c: Car in g.cars.values(): best = maxi(best, c.score)
	return g.cars.values().filter(func(c: Car) -> bool: return c.score == best).map(func(c: Car) -> int: return c.id)


func _results() -> void:
	var list := []
	var award := func(title: String, key: String, text: String, least := 1.0) -> void:
		var best: Car = null
		for c: Car in g.cars.values():
			if float(c.awards.get(key, 0)) >= least and (not best or c.awards.get(key, 0) > best.awards.get(key, 0)): best = c
		if best: list.append([title, best.id, text % int(best.awards[key])])
	award.call("Best BONK", "bonk", "%d bonkpower", 8.0)
	award.call("Biggest Pile", "pile", "%d parts at once", 5.0)
	award.call("Goose's Favorite", "goosed", "pecked %d times")
	for c: Car in g.cars.values(): c.awards["bad"] = c.awards.get("walls", 0) + c.awards.get("falls", 0) * 8
	award.call("Worst Driver", "bad", "%d regrettable moments", 4.0)
	award.call("Light Fingers", "stolen", "%d parts stolen", 3.0)
	award.call("Nope Master", "nope", "%d hits denied")
	award.call("Hat Inspector", "heads", "landed on %d heads")
	award.call("Loudest", "honks", "%d honks", 5.0)
	award.call("Geometry Prize", "trick", "%d trick shots")
	g.phase_t = 1e9
	g.ev("phase", ["results", 1e9])
	g.ev("results", [{"winners": winners() if g.mode != "just" else [], "awards": list.slice(0, 6), "scores": g._scores()[0], "teams": g.team_score if g.use_teams else []}])
	g.ev("finish", [])


# ================================================================ during play

func _play(dt: float) -> void:
	_gifts(dt)
	_twist_tick(dt)
	_arena_tick(dt)
	while not _chaos.is_empty() and g.clock > _chaos[0][0]: _start_chaos(_chaos.pop_front()[1])
	match g.mode:
		"crop": _bank(dt)
		"last":
			var now := []
			while not _tile_plan.is_empty() and g.clock > _tile_plan[0][0]: now.append(_tile_plan.pop_front()[1])
			if not now.is_empty(): _open(now, 1.3, -1.0)
			_last_one_standing()
		"goose": _hot_goose(dt)
		"ball": _football()
	# keep some loose junk lying about
	_junk_t -= dt
	if _junk_t <= 0.0:
		_junk_t = 1.6
		var loose := g.things.values().filter(func(t: Thing) -> bool: return t.kind == "junk").size()
		if loose < 5 + g.cars.size():
			g.spawn("junk", _somewhere() + Vector3.UP * 9.0, Vector3.ZERO, {"type": Content.PARTS.keys().pick_random(), "col": randi() % 8})


func _somewhere() -> Vector3:
	var h := g.arena.half * .78
	return g.arena.safe_near(Vector3(randf_range(-h, h), 0, randf_range(-h, h)))


func _gifts(dt: float) -> void:
	_gift_t -= dt
	if _gift_t > 0.0: return
	_gift_t = [5.0, 3.5, 2.0][cfg.chaos]
	var gifts := g.things.values().filter(func(t: Thing) -> bool: return t.kind == "gift")
	if gifts.size() >= 3 + g.cars.size() / 2: return
	var spots := g.arena.gift_spots.filter(func(p: Vector3) -> bool: return g.arena.state_at(p) == Arena.OK and gifts.all(func(t: Thing) -> bool: return t.position.distance_to(p) > 4.0))
	var p: Vector3 = spots.pick_random() if not spots.is_empty() else _somewhere()
	g.spawn("gift", p + Vector3.UP * 10.0)


func open_gift(c: Car, t: Thing) -> void:
	if c.bubble_t > 0.0: return
	if t.age < .3: return
	g.drop(t, "pop")
	var above := c.position + Vector3.UP * 2.6
	# Deal from a shuffled bag so luck evens out, with a nudge towards whoever is behind.
	if _gift_kinds.is_empty():
		_gift_kinds = ["a", "a", "a", "a", "a"] if cfg.chaos == 0 else ["a", "a", "a", "a", "a", "silly", "silly", "sorry"]
		_gift_kinds.shuffle()
	var what: String = _gift_kinds.pop_back()
	if what == "a" and c.abilities.size() < 3:
		var k := random_ability(c)
		c.abilities.append([k, Content.ABILITIES[k].uses])
		g.send_parts(c)
		g.ev("word", [Content.ABILITIES[k].name + "!", above, Content.ABILITIES[k].col, .9, "pickup"])
	elif what == "sorry":
		g.ev("word", ["We're so sorry.", above, "ffffff", .9, "sorry"])
	else:
		for i in randi_range(2, 4):
			if c.parts.size() < 30: c.parts.append([Content.PARTS.keys().pick_random(), randi() % 8, g.clock])
		g.send_parts(c)
		g.ev("word", ["JUNK!", above, "ffd21f", 1.0, "pickup"])


func random_ability(c: Car) -> String:
	var have := c.abilities.map(func(a: Array) -> String: return a[0])
	return Content.ABILITIES.keys().filter(func(k: String) -> bool: return k not in have).pick_random()


func _twist_tick(dt: float) -> void:
	if g.mods.same or g.mods.shuffle > 0.0:
		_shuffle_t -= dt
		if _shuffle_t <= 0.0:
			_shuffle_t = g.mods.shuffle if g.mods.shuffle > 0.0 else 15.0
			var k: String = Content.ABILITIES.keys().pick_random()
			for c: Car in g.active_cars():
				if not g.mods.same: k = random_ability(c)
				c.abilities = [[k, Content.ABILITIES[k].uses]]
				if g.mods.shuffle > 0.0:
					var k2 := random_ability(c)
					c.abilities.append([k2, Content.ABILITIES[k2].uses])
				c.ability_cd = [.5, .5, .5]
				g.send_parts(c)
			g.ev("banner", ["EVERYONE GETS: " + Content.ABILITIES[k].name.to_upper() if g.mods.same else "ABILITY SHUFFLE!", 1.5, "pickup"])
	if g.mods.rain != "":
		_rain_t -= dt
		if _rain_t <= 0.0:
			_rain_t = .7
			if g.things.values().filter(func(t: Thing) -> bool: return t.kind == "duck").size() < 24:
				var h := g.arena.half * .9
				g.spawn("duck", Vector3(randf_range(-h, h), 16, randf_range(-h, h)), Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)))
	if g.mods.geese > 0 and int(g.clock) % 6 == 0:
		if g.things.values().filter(func(t: Thing) -> bool: return t.kind == "goose").size() < g.mods.geese:
			g.spawn("goose", _somewhere() + Vector3.UP * 12.0, Vector3.ZERO, {"owner": -1})


# ================================================================ arenas

## Warns, opens, and (unless stay < 0) closes a set of tiles.
func _open(list: Array, warn: float, stay: float) -> void:
	g.ev("tiles", [list, Arena.WARN])
	var now := g.round_info
	g.later(warn, func() -> void:
		if g.round_info == now: g.ev("tiles", [list, Arena.OPEN if stay > 0.0 else Arena.GONE]))
	if stay > 0.0:
		g.later(warn + stay, func() -> void:
			if g.round_info == now: g.ev("tiles", [list.filter(func(i: int) -> bool: return g.arena.tiles[i] != Arena.GONE), Arena.OK]))


func _arena_tick(dt: float) -> void:
	match g.arena.key:
		"carnival":
			_trap_t -= dt
			if _trap_t <= 0.0 and g.mode != "last":
				_trap_t = randf_range(7.0, 10.0)
				var list := []
				for i in randi_range(2, 4):
					var t := g.arena.tile_index(_somewhere())
					if g.mode != "ball" or g.arena.tile_pos(t).length() > 6.0: list.append(t)
				_open(list, 1.4, 3.2)
		"breakfast":
			_toast_t -= dt
			if _toast_t <= 0.0:
				_toast_t = randf_range(6.0, 9.0)
				var goal := _somewhere()
				var t := g.arena.tile_index(goal)
				g.ev("tiles", [[t], Arena.WARN])
				var from := Vector3(g.arena.half - 1.5, 5.5, 0)
				g.later(.4, func() -> void:
					var time := 1.1 / sqrt(g.mods.gravity)
					g.ev("sound", ["boing", from, .7])
					g.spawn("toast", from, Vector3((goal.x - from.x) / time, (30.0 * g.mods.gravity * time * time * .5 - 5.0) / time, (goal.z - from.z) / time), {"hot": true}))
				g.later(1.6, func() -> void:
					if t >= 0 and g.arena.tiles[t] == Arena.WARN: g.ev("tiles", [[t], Arena.OK]))
		"bath":
			if g.mode == "last": return
			_plug_t += dt
			if g.draining:
				g.water = maxf(0.0, g.water - dt * .6)
				if g.water <= 0.0:
					g.draining = false
					_plug_t = 0.0
			elif _plug_t > 6.0:
				g.water = minf(2.8, g.water + dt * .11)
				if g.water > 1.3:
					for c: Car in g.active_cars():
						if Vector2(c.position.x, c.position.z).length() < 2.6 and (c.dash_t > 0.0 or Vector2(c.vel.x, c.vel.z).length() > 11.0): _pull_plug(c)
				if _plug_t > 45.0: _pull_plug(null)


func _pull_plug(c: Car) -> void:
	if g.draining: return
	g.draining = true
	g.ev("banner", [(c.nick if c else "Somebody") + " pulled the plug!", 2.5, "splash"])


# ================================================================ chaos moments

func _start_chaos(key: String) -> void:
	g.ev("banner", ["! " + Content.CHAOS[key].name + " !", 2.4, "warn"])
	var h := g.arena.half
	match key:
		"beachball": g.later(2.0, func() -> void: g.spawn("beachball", Vector3(randf_range(-6, 6), 20, randf_range(-6, 6)), Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))))
		"disco": g.later(2.0, func() -> void: g.ev("disco", [Content.CHAOS.disco.time]))
		"parade":
			var side := 1.0 if randf() < .5 else -1.0
			var across := randf() < .5
			var lane := randf_range(-.4, .4) * h
			for i in 6:
				g.later(2.2 + i * .75, func() -> void:
					var p := Vector3(-side * (h - 3.2), 1.3, lane) if across else Vector3(lane, 1.3, -side * (h - 3.2))
					g.spawn("marcher", p, Vector3.ZERO, {"dir": Vector3(side, 0, 0) if across else Vector3(0, 0, side), "yaw": atan2(-side, 0) if across else atan2(0, -side), "life": (h * 2 - 6.0) / 7.0}))
		"toast":
			for wave in 3:
				g.later(1.0 + wave * 2.3, func() -> void:
					var list := []
					for c: Car in g.active_cars(): list.append(g.arena.tile_index(c.position + c.vel * .6))
					for i in 4: list.append(g.arena.tile_index(_somewhere()))
					list = list.filter(func(t: int) -> bool: return t >= 0 and g.arena.tiles[t] == Arena.OK)
					g.ev("tiles", [list, Arena.WARN])
					g.later(1.1, func() -> void:
						for t: int in list:
							var p := g.arena.tile_pos(t)
							if g.arena.tiles[t] == Arena.WARN: g.ev("tiles", [[t], Arena.OK])
							g.spawn("toast", p + Vector3.UP * .5, Vector3.UP * 16.0)
							for c: Car in g.active_cars():
								if g.arena.tile_index(c.position) == t and c.position.y < c.radius + 1.0:
									c.vel.y = 16.0
									g.ev("word", ["TOASTED!", c.position + Vector3.UP * 2, "ffb52e", 1.0, "boing"])))
		"bombs":
			for i in 5 + cfg.chaos:
				g.later(1.8 + i * .5, func() -> void: g.spawn("bomb", _somewhere() + Vector3.UP * 13.0))


# ================================================================ mode rules

func on_hit(att: Car, vic: Car, strength: float, reverse: bool) -> void:
	if g.mode == "goose":
		if att.has(Car.HOT) and strength > 4.0: _give_goose(vic)
	if reverse and g.mode in ["last", "goose"]: add(att, 1)


func add(c: Car, n: int) -> void:
	g.add_score(c, n)


func on_fall(c: Car) -> void:
	c.awards["falls"] = c.awards.get("falls", 0) + 1
	g.ev("sound", ["slip", Vector3(c.position.x, 0, c.position.z), 1.0])
	if c.last_attacker >= 0 and g.clock - c.last_attack_time < 4.0 and g.cars.has(c.last_attacker):
		g.ev("note", ["%s bonked %s off the edge" % [g.cars[c.last_attacker].nick, c.nick]])
	if g.mode == "last" and g.phase == "play" and not c.has(Car.GHOST):
		_out(c)
		return
	for i in mini(2, c.parts.size()): c.parts.pop_back()
	g.send_parts(c)
	_place(c, _somewhere())
	c.position.y += 7.0
	c.prev_pos = c.position


func _out(c: Car) -> void:
	_deaths[c.id] = true
	c.flags = Car.GHOST | Car.OUT
	c.parts = []
	c.abilities = []
	g.send_parts(c)
	c.refresh_stats()
	_place(c, _somewhere() if g.mode != "last" else Vector3(randf_range(-8, 8), 0, randf_range(-8, 8)))
	g.ev("word", ["OUT!", c.position + Vector3.UP * 3, "d8e8ff", 1.4, "slip"])
	for o: Car in g.active_cars(): _outlived(o)


## A point for everyone you outlast.
func _outlived(c: Car) -> void:
	add(c, 1)


func _last_one_standing() -> void:
	if g.active_cars().size() <= 1 and g.cars.size() > 1: _end_round()


func _bank(dt: float) -> void:
	var truck := g.truck_pos(g.clock)
	for c: Car in g.active_cars():
		var flat := Vector3(c.position.x - truck.x, 0, c.position.z - truck.z)
		var d := flat.length()
		if d < c.radius + 1.9 and c.position.y < 4.0:   # the truck itself is solid
			var n := flat.normalized()
			c.position += n * (c.radius + 1.9 - d)
			var into := -c.vel.dot(n)
			if into > 0.0: c.vel += n * into * 1.4
		if d > 5.0 + c.radius * .5 or c.parts.is_empty(): continue
		_bank_t[c.id] = _bank_t.get(c.id, 0.0) - dt
		if _bank_t[c.id] > 0.0: continue
		_bank_t[c.id] = .22
		var p: Array = c.parts.pop_front()
		var worth := part_value(p)
		if g.mods.backwards and c.vel.dot(c.forward()) < -1.0: worth *= 2
		add(c, worth)
		g.send_parts(c)
		g.ev("word", ["+%d" % worth, c.position + Vector3.UP * (2.0 + randf()), "8eff9a", .5 + worth * .1, "bank"])


func part_value(p: Array) -> int:
	return 1 + mini(4, int((g.clock - p[2]) / 9.0))


func _give_goose(c: Car, fresh := false) -> void:
	for o: Car in g.cars.values(): o.flags &= ~Car.HOT
	if not c: return
	c.flags |= Car.HOT
	c.awards["goosed"] = c.awards.get("goosed", 0) + 1
	if fresh:
		_goose_len = maxf(9.0, 16.0 - _deaths.size() * 1.2)
		g.goose_t = _goose_len
	c.protect_t = .4
	g.ev("word", ["HONK!", c.position + Vector3.UP * 3, "ffffff", 1.2, "goose"])


func _hot_goose(dt: float) -> void:
	var before := int(g.goose_t)
	g.goose_t -= dt
	if g.goose_t < 5.0 and int(g.goose_t) != before: g.ev("sound", ["goose", Vector3.UP, 1.3 - g.goose_t * .08])
	if g.goose_t > 0.0: return
	for c: Car in g.active_cars():
		if c.has(Car.HOT):
			g.ev("word", ["THE GOOSE IS DONE WITH YOU", c.position + Vector3.UP * 3, "ff5d5d", 1.2, "explode"])
			_out(c)
			break
	if g.active_cars().size() <= 1: _end_round()
	else: _give_goose(g.active_cars().pick_random(), true)


func kickoff() -> void:
	if g.mode != "ball": return
	var goals: int = g.team_score[0] + g.team_score[1]
	g.spawn("ball", Vector3(0, 9, 0), Vector3(randf_range(-2, 2), 0, 0), {"scale": minf(1.0 + goals * .17, 2.0)})


func _football() -> void:
	for t: Thing in g.things.values():
		if t.kind != "ball": continue
		if absf(t.position.z) > g.arena.half - t.radius - .7 and absf(t.position.x) < 6.0 and t.position.y < 4.5:
			var scorer := 1 if t.position.z < 0.0 else 0   # team 0 defends the far (negative) goal
			var last: Car = g.cars.get(t.data.get("last", -1))
			var worth := 2 if g.mods.backwards and t.data.get("rev", false) else 1
			g.team_score[scorer] += worth
			if last and last.team == scorer: last.score += worth
			g.ev("score", g._scores())
			g.ev("banner", ["GOAL! " + (last.nick if last else ""), 2.2, "cheer"])
			g.drop(t, "boom")
			for c: Car in g.active_cars():
				var d := c.position - t.position
				if d.length() < 10.0: c.vel += (Vector3(d.x, 0, d.z).normalized() + Vector3.UP * .6) * 14.0
			g.later(1.6, kickoff)
