extends Node
## Headless tests. godot --headless --fixed-fps 60 --path . res://tests/run.tscn -- <bump|soak|content>
## bump: hit rules. content: data sanity. soak: bot matches through every mode, arena and twist.

var fails := 0


func check(ok: bool, what: String) -> void:
	if not ok: fails += 1
	print(("  ok   " if ok else "  FAIL ") + what)


func _ready() -> void:
	var what := "bump"
	for a in OS.get_cmdline_user_args():
		if a != "" and not a.begins_with("--"): what = a
	await get_tree().process_frame
	await call("test_" + what)
	print("%s: %s" % [what, "PASSED" if fails == 0 else "%d FAILED" % fails])
	get_tree().quit(mini(fails, 1))


static func make_game(n: int, cfg: Dictionary, parent: Node) -> Game:
	var g := Game.new()
	parent.add_child(g)
	g.rules = Rounds.new(g)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var list := []
	for i in n: list.append([i, 0, Content.NAMES[i], i, -1, Content.random_design(rng)])
	g._ev_roster(list)
	g.rules.start({"mode": "just", "arena": "carnival", "chaos": 1, "banned": [], "skill": 1, "teams": false}.merged(cfg, true))
	return g


func ticks(n: int) -> void:
	for i in n: await get_tree().physics_frame


## Puts two cars nose to nose in a bare room and lets one drive into the other.
func duel(g: Game, speed: float, vic_yaw: float, prep: Callable = Callable()) -> Array:
	var a: Car = g.cars[0]
	var b: Car = g.cars[1]
	for c: Car in [a, b]:
		g.rules._place(c, Vector3.ZERO)
		c.design = Content.clean_design({"body": "classic", "bumper": "rubber", "wheels": "caster", "engine": "toy"})
		c.parts = [["tyre", c.id, 0.0], ["tyre", c.id, 0.0], ["tyre", c.id, 0.0], ["tyre", c.id, 0.0], ["tyre", c.id, 0.0], ["tyre", c.id, 0.0]]
		c.abilities = []
		c.protect_t = 0.0
		c.wall_time = 9.0
		c.bump_time.clear()
		c.buttons = 0
	if prep.is_valid(): prep.call(a, b)
	for c: Car in [a, b]: c.refresh_stats()
	a.teleport(Vector3(0, a.radius, 5))
	b.teleport(Vector3(0, b.radius, 0))
	a.yaw = 0.0
	b.yaw = vic_yaw
	a.vel = Vector3(0, 0, -speed)
	for i in 40:
		for c: Car in [a, b]: c.step(0, 0, c.buttons, 1.0 / 60.0)
		g._bump(a, b)
		if a.bump_time.has(1): break
	return [a, b]


func test_bump() -> void:
	var g := make_game(2, {"quick": true, "force_twists": []}, self)
	await ticks(40)
	g.set_physics_process(false)
	g.phase = "play"
	g.arena.features.clear()
	for n in g.arena.get_children(): if n is StaticBody3D and n.position.length() < 20 and n.position.y > 0: n.queue_free()
	await ticks(2)
	var lost := func(r: Array) -> int: return 6 - r[1].parts.size()
	var r := duel(g, 15.0, PI)
	var front: int = lost.call(r)
	check(r[1].vel.z < -6.0, "victim is launched away (%.1f m/s)" % r[1].vel.z)
	check(r[1].vel.y > 2.0, "victim pops into the air")
	check(front >= 1 and r[0].parts.size() > 6, "a good hit moves a part to the attacker")
	check(r[1].protect_t > 1.0, "victim is protected afterwards")
	r = duel(g, 15.0, 0.0)
	check(lost.call(r) >= front, "rear hit steals at least as much (%d vs %d)" % [lost.call(r), front])
	r = duel(g, 27.0, 0.0)
	check(lost.call(r) > front, "fast rear hit steals more (%d)" % lost.call(r))
	r = duel(g, 5.0, PI)
	check(lost.call(r) == 0, "a nudge steals nothing")
	r = duel(g, 20.0, PI, func(_a: Car, b: Car) -> void: b.brace_t = .5)
	check(r[1].parts.size() >= 6 and r[0].vel.z > 10.0, "brace bounces the attacker back")
	r = duel(g, 20.0, PI, func(_a: Car, b: Car) -> void: b.protect_t = 1.0)
	check(r[1].parts.size() == 6, "a protected car keeps its parts")
	r = duel(g, 17.0, PI, func(a: Car, b: Car) -> void:
		a.parts = []
		for i in 14: b.parts.append(["door", 1, 0.0]))
	check(20 - r[1].parts.size() >= 2, "a small car robs a giant (%d parts)" % (20 - r[1].parts.size()))
	check(r[1].radius > r[0].radius * 1.3 and r[1].top_speed() < r[0].top_speed(), "giants are bigger and slower")
	# head bonk
	var a: Car = g.cars[0]
	var b: Car = g.cars[1]
	a.bump_time.clear(); b.bump_time.clear()
	a.teleport(b.position + Vector3.UP * (a.radius + b.radius - .1))
	a.vel = Vector3.DOWN * 12.0
	b.vel = Vector3.ZERO
	b.protect_t = 0.0
	g._bump(a, b)
	check(a.vel.y > 8.0 and a.awards.get("heads", 0) == 1, "landing on a head bounces you")
	# wall bounce
	a.teleport(Vector3(0, a.radius, -g.arena.half + 3.0))
	a.vel = Vector3(0, 0, -20)
	for i in 20: a.step(0, 0, 0, 1.0 / 60.0)
	check(a.vel.z > 3.0, "walls bounce (%.1f)" % a.vel.z)
	# prediction must be repeatable
	a.teleport(Vector3(3, a.radius, 3))
	a.vel = Vector3(4, 0, 2)
	var s := a.get_state()
	for i in 60: a.step(1, .4, Car.DASH if i < 30 else 0, 1.0 / 60.0)
	var end := a.position
	a.set_state(s)
	for i in 60: a.step(1, .4, Car.DASH if i < 30 else 0, 1.0 / 60.0)
	check(end.distance_to(a.position) < .01, "replaying the same inputs gives the same path")
	a.teleport(Vector3(0, 3, g.arena.half - 3))
	a.vel = Vector3(0, 60, 30)
	for i in 120:
		a.vel.y += 20.0 / 60.0   # much less gravity than any twist
		a.glide(1.0 / 60.0)
	check(a.position.z < g.arena.half and a.position.y < 20.0, "nothing flies over the walls")


## Fires every ability at a rival straight ahead and checks that it does its job, then that bracing counters it.
func test_abilities() -> void:
	var g := make_game(3, {"quick": true, "force_twists": [], "length": 100000.0}, self)
	await ticks(40)
	for c: Car in g.cars.values(): c.peer = 99   # nobody drives
	g.arena.features.clear()
	for n in g.arena.get_children(): if n is StaticBody3D and n.position.length() < 20 and n.position.y > 0: n.queue_free()
	g.rules._trap_t = 1e9
	g.rules._chaos.clear()
	var a: Car = g.cars[0]
	var b: Car = g.cars[1]
	var far: Car = g.cars[2]
	var reset := func(list: Array, gap: float) -> void:
		for t: Thing in g.things.values(): g.drop(t)
		g.rules._gift_t = 1e9
		g.rules._junk_t = 1e9
		g._later.clear()
		g.magnets.clear()
		g.jam_trails.clear()
		for l: Dictionary in g.links.duplicate(): g.ev("unlink", [l.a, l.b])
		for c: Car in [a, b, far]:
			g.rules._place(c, Vector3.ZERO)
			c.protect_t = 0.0
			c.yaw = 0.0
			c.parts = [["tyre", c.id, 0.0], ["tyre", c.id, 0.0], ["tyre", c.id, 0.0]]
			c.abilities = []
		a.abilities = list.map(func(k: String) -> Array: return [k, 3])
		a.ability_cd = [0.0, 0.0, 0.0]
		a.teleport(Vector3(0, 1.1, 8))
		b.teleport(Vector3(0, 1.1, 8 - gap))
		far.teleport(Vector3(4, 1.1, 8 - gap))
	var run := func(n: int, seen: Callable) -> bool:
		Abilities.use(g, a, 0)
		for i in n:
			await get_tree().physics_frame
			if seen.call(): return true
		return false
	var kinds := func(k: String) -> bool: return g.things.values().any(func(t: Thing) -> bool: return t.kind == k)
	reset.call(["glove"], 5.0)
	check(await run.call(60, func() -> bool: return b.vel.z < -5.0 and b.parts.size() < 3), "glove punches and steals")
	reset.call(["glove"], 5.0)
	b.brace_t = 1.0
	check(not await run.call(60, func() -> bool: return b.parts.size() < 3), "brace stops the glove")
	reset.call(["glove", "magnet"], 12.0)
	b.teleport(Vector3(5, 1.1, -3))
	far.teleport(Vector3(-15, 1.1, 12))
	check(await run.call(90, func() -> bool: return b.parts.size() < 3), "magnet + glove homes in on someone off to the side")
	reset.call(["plunger"], 8.0)
	check(await run.call(60, func() -> bool: return g.links.size() == 1), "plunger grabs")
	await ticks(30)
	a.ability_cd = [0.0, 0.0, 0.0]
	Abilities.use(g, a, 0)
	check(g.links.is_empty() and b.vel.length() > 15.0, "and lets go with a fling (%.0f m/s)" % b.vel.length())
	reset.call(["magnet"], 6.0)
	g.spawn("junk", Vector3(6, .5, 10), Vector3.ZERO, {"type": "cone", "col": 1})
	check(await run.call(120, func() -> bool: return a.parts.size() > 3), "magnet pulls in parts")
	reset.call(["magnet"], 6.0)
	check(await run.call(60, func() -> bool: return b.position.distance_to(far.position) < 2.6), "magnet sticks two rivals together")
	reset.call(["pogo"], 6.0)
	check(await run.call(40, func() -> bool: return a.position.y > 3.5), "pogo jumps over a car")
	reset.call(["bubble"], 8.0)
	check(await run.call(80, func() -> bool: return b.bubble_t > 2.0 and b.position.y > 1.6), "bubble traps and lifts")
	reset.call(["bubble", "rocket"], 12.0)
	check(await run.call(80, func() -> bool: return b.bubble_t > 2.0 and b.vel.length() > 20.0), "bubble + rocket sends it flying")
	reset.call(["blower"], 5.0)
	g.spawn("duck", Vector3(-1.5, .6, 3), Vector3.ZERO)
	check(await run.call(40, func() -> bool: return b.vel.z < -6.0 and g.things.values().any(func(t: Thing) -> bool: return t.kind == "duck" and t.vel.z < -6.0)), "leaf blower pushes cars and ducks")
	reset.call(["blower", "jam"], 7.0)
	check(await run.call(80, func() -> bool: return b.jam_t > 0.0 or far.jam_t > 0.0), "jam + leaf blower makes a jam storm")
	reset.call(["jam"], 14.0)
	check(await run.call(60, func() -> bool: return kinds.call("jam")), "jam leaves a trail")
	b.teleport(a.position + Vector3.UP * .1)
	a.teleport(Vector3(12, 1.1, 0))
	await ticks(12)
	check(b.jam_t > 0.0 and a.jam_t <= 0.0, "jam slows others, not its owner")
	reset.call(["swap"], 14.0)
	b.parts.append_array([["tyre", 1, 0.0], ["tyre", 1, 0.0]])
	check(await run.call(80, func() -> bool: return a.position.z < -4.0 and b.position.z > 6.0), "swap trades places with the leader")
	reset.call(["swap"], 14.0)
	b.parts.append_array([["tyre", 1, 0.0], ["tyre", 1, 0.0]])
	Abilities.use(g, a, 0)
	await ticks(38)
	b.brace_t = .5
	await ticks(20)
	check(a.position.z > 6.0, "brace refuses a swap")
	reset.call(["trombone"], 5.0)
	check(await run.call(60, func() -> bool: return b.scramble_t > 3.0 and b.vel.length() > 5.0), "trombone pushes and scrambles")
	reset.call(["rocket"], 14.0)
	check(await run.call(60, func() -> bool: return a.vel.length() > 28.0), "rocket is very fast")
	reset.call(["decoy"], 14.0)
	check(await run.call(40, func() -> bool: return kinds.call("decoy")), "fake car appears")
	reset.call(["goose"], 6.0)
	check(await run.call(60, func() -> bool: return kinds.call("goose")), "goose is released")
	check(await run.call(840, func() -> bool: return g.cars.values().any(func(c: Car) -> bool: return c.awards.get("goosed", 0) > 0)), "goose pecks somebody")
	reset.call(["glove"], 30.0)
	a.abilities[0][1] = 1
	await run.call(60, func() -> bool: return false)
	check(a.abilities.is_empty(), "an ability falls off when it's used up")
	g._take(a, b, 1)
	for w in ["gift", "gift", "gift", "gift", "gift", "gift", "gift", "gift"]:
		var t := g.spawn("gift", a.position + Vector3.UP, Vector3.ZERO)
		t.age = 1.0
		g.rules.open_gift(a, t)
	check(a.abilities.size() == 3 and a.parts.size() > 4, "gifts fill three ability slots, then give junk")


func test_content() -> void:
	for slot in ["body", "bumper", "wheels", "engine"]:
		for o: String in Content.CART[slot]:
			var s: Array = Content.CART[slot][o].s
			if s[0] + s[1] + s[2] != 0: check(false, "%s/%s stats don't balance" % [slot, o])
	check(true, "cart stats balance")
	check(Content.TWISTS.size() == 11 and Content.ABILITIES.size() == 12 and Content.ARENAS.size() == 4, "content counts")
	for ip in ["192.168.1.20", "10.0.0.1", "255.255.255.255", "1.2.3.4"]:
		check(Net.read_code(Net.make_code(ip, Net.PORT + 3)) == [ip, Net.PORT + 3], "room code round trip " + Net.make_code(ip, Net.PORT + 3))
	check(Net.read_code("HELLO") == [] and Net.read_code("") == [], "bad codes are refused")
	var d := Content.clean_design({"body": "nonsense", "paint": 5, "pattern": 999999, "horn": -4, "skin": "zzz", "evil": []})
	check(Content.CART.body.has(d.body) and d.pattern < Content.PATTERNS.size() and d.horn >= 0 and not d.has("evil"), "bad designs are cleaned")
	check(Content.clean_design(JSON.parse_string(JSON.stringify(d))) == d, "designs survive saving")


func test_soak() -> void:
	var jobs := []
	for t: String in Content.TWISTS: jobs.append({"mode": ["crop", "last", "ball", "goose"][jobs.size() % 4], "arena": Content.ARENAS.keys()[(jobs.size() / 4 + jobs.size()) % 4], "force_twists": [t]})
	for m: String in Content.MODES:
		for a: String in Content.ARENAS: jobs.append({"mode": m, "arena": a, "force_twists": []})
	for c: String in Content.CHAOS: jobs.append({"mode": "just", "arena": Content.ARENAS.keys()[jobs.size() % 4], "force_chaos": c, "force_twists": []})
	for i in 4: jobs.append({"mode": "mix", "arena": "random", "chaos": 2, "n": i})
	var shard := 0
	var of := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shard="):
			shard = int(a.get_slice("=", 1).get_slice("/", 0))
			of = int(a.get_slice("/", 1))
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="): only = a.get_slice("=", 1)
	for i in jobs.size():
		if only and only != jobs[i].mode + "/" + jobs[i].arena: continue
		if i % of == shard or only: await _soak_one(jobs[i])


func _soak_one(job: Dictionary) -> void:
	var salt := ""   # --salt=x plays the same matches with other dice
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--salt="): salt = a.get_slice("=", 1)
	seed(hash(job) + (hash(salt) if salt else 0))
	var n := 8
	var g := make_game(n, job.merged({"quick": true, "skill": 1 + randi() % 2}), self)
	var done := [false]
	g.finished.connect(func() -> void: done[0] = true)
	var still := {}
	var worst := 0.0
	var where := ""
	var falls := 0
	var hits := 0
	var last := {}
	var limit := 60 * (45 if job.mode == "just" else 400)
	var t := 0
	var bad := ""
	var most := 0
	var pile := 0.0
	var big := 0
	var samples := 0
	while t < limit and not done[0]:
		await get_tree().physics_frame
		t += 1
		most = maxi(most, g.things.size())
		for c: Car in g.cars.values():
			if not c.position.is_finite() or not c.vel.is_finite(): bad = "NaN"
			if absf(c.position.x) > g.arena.half + 3 or absf(c.position.z) > g.arena.half + 3: bad = "escaped at %s" % c.position
			if t % 60 == 0 and g.phase == "play" and not c.has(Car.GHOST):
				pile += c.parts.size()
				samples += 1
				big = maxi(big, c.parts.size())
			if t % 60 == 0 and g.phase == "play" and c.bubble_t <= 0.0:
				still[c.id] = still.get(c.id, 0) + 1 if last.get(c.id, Vector3.INF).distance_to(c.position) < .5 else 0
				if still[c.id] > worst:
					worst = still[c.id]
					where = "at %s r%.1f stun%.1f" % [c.position.snappedf(.1), c.radius, c.stun_t]
				last[c.id] = c.position
	var scores := g.cars.values().map(func(c: Car) -> int: return c.score)
	for c: Car in g.cars.values():
		falls += c.awards.get("falls", 0)
		hits += c.awards.get("stolen", 0)
	var label := "%s/%s %s%s" % [job.mode, job.arena, ",".join(job.get("force_twists", ["random x2"])), job.get("force_chaos", "")]
	var ok: bool = bad == "" and worst < 7 and (done[0] or job.mode == "just")
	check(ok, "%-34s %4ds stuck<=%d %s stolen %d falls %d things<=%d pile %.1f/%d scores %s %s %s" % [label, t / 60, worst, where if worst > 2 else "", hits, falls, most, pile / maxi(samples, 1), big, scores, g.team_score if g.use_teams else "", bad])
	g.queue_free()
	await ticks(3)


## One side of a real network match, started by tests/net.sh. Bots drive both human cars.
func test_net() -> void:
	var out := ""
	var port := Net.PORT
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.get_slice("=", 1)
		if a.begins_with("--join="): port = int(a.get_slice(":", 1))
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	var errors := []
	var start := Time.get_ticks_msec()
	var left := "--rejoin" not in OS.get_cmdline_user_args()
	var first_car := -2
	while Time.get_ticks_msec() - start < (28000 if Net.host else 24000):
		await get_tree().physics_frame
		var g: Game = main.game
		if g: g.bot_inputs = true
		if g and not Net.host and g.phase == "play" and g.my_car >= 0: errors.append(g.correction)
		if not left and g and Time.get_ticks_msec() - start > 9000:
			left = true
			first_car = g.my_car
			main.quit_to_title()
			for i in 60: await get_tree().physics_frame
			Net.join_room(Net.make_code("127.0.0.1", port))
		if Net.host and g and Time.get_ticks_msec() - start > 21000: g.set_physics_process(false)
	var g: Game = main.game
	if not g:
		check(false, "still in the match at the end")
		return
	var ids := g.cars.keys()
	ids.sort()
	var state := ids.map(func(id: int) -> Array:
		var c: Car = g.cars[id]
		return [id, c.nick, c.score, c.parts.map(func(p: Array) -> Array: return [p[0], p[1]]), c.abilities.map(func(a: Array) -> String: return a[0])])
	var things := g.things.keys()
	things.sort()
	FileAccess.open(out, FileAccess.WRITE).store_string(JSON.stringify({"cars": state, "things": things, "phase": g.phase, "round": g.round_i}))
	if not Net.host:
		errors.sort()
		check(errors.size() > 300, "played for %d ticks" % errors.size())
		print("  info ping %d ms, correction median %.2f m, p90 %.2f m, p99 %.2f m" % [Net.rtt * 1000, errors[errors.size() / 2], errors[errors.size() * 9 / 10], errors[errors.size() * 99 / 100]])
		if first_car != -2: check(g.my_car == first_car, "reconnecting returned the same car (%d, %d)" % [first_car, g.my_car])
	else: print("  info host sent %d KB/s" % (Net.bytes_out / 21000))


func tap(key: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = key
		e.keycode = key
		e.pressed = down
		Input.parse_input_event(e)
		for i in 3: await get_tree().process_frame


func hold(key: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = key
	e.pressed = down
	Input.parse_input_event(e)


## Plays as a person would, through real key events. Needs a display (see shots.sh ui).
func test_ui() -> void:
	RenderingServer.render_loop_enabled = false
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await ticks(5)
	main.solo()
	main.room.cfg.merge({"mode": "just", "arena": "carnival", "quick": true, "cars": 2, "force_twists": [], "skill": 0}, true)
	main.start_match()
	await ticks(60)
	var g: Game = main.game
	var me: Car = g.cars[g.my_car]
	var start := me.position
	hold(KEY_W, true)
	await ticks(50)
	check(me.position.distance_to(start) > 3.0, "W drives")
	hold(KEY_SPACE, true)
	await ticks(30)
	check(me.charge > .3, "holding Space charges")
	hold(KEY_SPACE, false)
	await ticks(3)
	check(me.dash_t > 0.0, "letting go dashes")
	hold(KEY_W, false)
	me.stun_t = 0.0
	me.brace_cd = 0.0
	await tap(KEY_SHIFT)
	check(me.brace_cd > 0.0, "Shift braces")
	me.abilities = [["pogo", 5]]
	me.ability_cd = [0.0, 0.0, 0.0]
	me.stun_t = 0.0
	await tap(KEY_1)
	check(me.ability_cd[0] > 0.0, "1 uses an ability")
	var was: bool = main.cam.first
	await tap(KEY_C)
	await ticks(5)
	check(main.cam.first != was and me.look.first_person == main.cam.first, "C switches camera")
	await tap(KEY_ESCAPE)
	check(main.pause != null and get_tree().paused, "Esc pauses a solo game")
	await tap(KEY_ESCAPE)
	check(main.pause == null and not get_tree().paused, "Esc again resumes")
	await tap(KEY_F1)
	check(main.tuning != null, "F1 opens tuning")
	await tap(KEY_F1)
	check(main.tuning == null, "F1 closes it")
	await tap(KEY_T)
	check(main.hud._chat_edit.visible, "T opens chat")
	main.hud._chat_edit.text = "hello"
	await tap(KEY_ENTER)
	check(not main.hud._chat_edit.visible and main.hud._chat.get_child_count() == 1, "Enter sends it")
	await tap(KEY_Z)
	check(me.look._emote != null, "Z emotes")
	main.end_match()
	await ticks(5)
	check(main.game == null and main.menu._where == "room", "back to the room")
	main.room.cfg.merge({"mode": "crop", "length": 15.0, "cars": 8, "skill": 2}, true)
	main.start_match()
	g = main.game
	for i in 2400:
		await get_tree().physics_frame
		if main.hud._results: break
	await ticks(200)
	check(main.hud._results != null and not g.results.awards.is_empty(), "match ends with results and awards")
	check(g.clip_time >= 0.0, "replay is playing")
	check(Save.settings.unlock_all or not main.hud.unlocked.is_empty(), "something was unlocked")
	main.hud.rematch.emit()
	await ticks(20)
	check(main.game == g and g.phase == "play" and main.hud._results == null, "rematch starts straight away")
	main.quit_to_title()
	for w in ["show_garage", "show_settings", "_show_join"]:
		main.menu.call(w)
		await ticks(3)
		main.menu.back()
		await ticks(3)
	check(main.menu._where == "title", "every menu leads back")
	RenderingServer.render_loop_enabled = true
	main.queue_free()
	await ticks(3)


## Do some carts, or the giant, win too much? Same-skill bots, many matches, score share per choice (1.00 = average).
func test_balance() -> void:
	var shard := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shard="): shard = int(a.get_slice("=", 1))
	var sums := {}
	for m in 4:
		seed(shard * 100 + m)
		var g := make_game(8, {"quick": true, "mode": "crop", "arena": Content.ARENAS.keys()[(m + shard) % 4], "force_twists": ["giant"] if m == 3 else [], "length": 60.0}, self)
		var bodies := Content.CART.body.keys()
		for c: Car in g.cars.values(): c.design.body = bodies[(c.id + m + shard * 2) % bodies.size()]
		var done := [false]
		g.finished.connect(func() -> void: done[0] = true)
		var giants := {}
		while not done[0]:
			await get_tree().physics_frame
			if g.round_info.giant >= 0: giants[g.round_info.giant] = true
		var total := 0.0
		for c: Car in g.cars.values(): total += c.score
		for c: Car in g.cars.values():
			var share := c.score * 8.0 / maxf(total, 1.0)
			var s := Content.stats(c.design)
			var keys := ["body " + c.design.body]
			for i in 3: if absi(s[i]) >= 2: keys.append(["speed", "weight", "grip"][i] + (" high" if s[i] > 0 else " low"))
			if m == 3: keys = ["was giant for a round"] if giants.has(c.id) else []
			for k: String in keys: sums.get_or_add(k, []).append(share)
		g.queue_free()
		await ticks(3)
	for k: String in sums: print("  share %s %s" % [k, " ".join(sums[k].map(func(x: float) -> String: return "%.2f" % x))])


## Needs a display: xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --fixed-fps 60 --resolution 1280x720 res://tests/run.tscn -- shots --windowed --out=DIR [--only=name]
func test_shots() -> void:
	var out := "user://"
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.get_slice("=", 1) + "/"
		if a.begins_with("--only="): only = a.get_slice("=", 1)
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	var snap := func(name: String) -> void:
		RenderingServer.render_loop_enabled = true
		for i in 4: await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false
		get_viewport().get_texture().get_image().save_png(out + name + ".png")
		print("  info %s: %d draw calls, %d k triangles" % [name, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	# Draw only the frames that get saved. Needs --fixed-fps, and must go if the game ever uses GPU particles.
	RenderingServer.render_loop_enabled = false
	Save.settings.unlock_all = true
	if only == "" or only == "menus":
		await ticks(40)
		await snap.call("title")
		main.menu.show_garage()
		await ticks(60)
		await snap.call("garage_cart")
		main.menu._stage._tab = 1
		main.menu.show_garage()
		main.menu._stage._random_me()
		await ticks(30)
		await snap.call("garage_character")
		main.solo()
		await ticks(20)
		await snap.call("room")
		main.menu.show_settings()
		await ticks(5)
		await snap.call("settings")
	for job: Array in [["carnival", "crop", "ducks"], ["breakfast", "goose", "bouncy"], ["bath", "just", "geese"], ["pinball", "ball", "lowgrav"], ["carnival", "last", "enormous"]]:
		if only != "" and only != job[0] + "_" + job[1]: continue
		seed(hash(job))
		var n: String = job[0] + "_" + job[1]
		main.room.cfg.merge({"arena": job[0], "mode": job[1], "force_twists": [job[2]], "quick": false, "chaos": 1}, true)
		main.start_match()
		var g: Game = main.game
		g.bot_inputs = true
		await ticks(200)
		await snap.call(n + "_wheel")
		g.phase_t = .01
		await ticks(3)
		g.phase_t = .01
		main.cam.first = false
		for i in 4:
			await ticks(170)
			await snap.call("%s_%d" % [n, i])
		main.cam.first = true
		for i in 3:
			await ticks(150)
			await snap.call("%s_first_%d" % [n, i])
		if job[1] == "crop":
			g.rules.playlist.resize(1)
			g.phase_t = .01
			await ticks(290)
			g.phase_t = .01
			await ticks(150)
			await snap.call("results")
		main.end_match()
