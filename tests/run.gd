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
		if not a.begins_with("--"): what = a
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
	for i in jobs.size():
		if i % of == shard: await _soak_one(jobs[i])


func _soak_one(job: Dictionary) -> void:
	seed(hash(job))
	var n := 8
	var g := make_game(n, job.merged({"quick": true, "skill": 1 + randi() % 2}), self)
	var done := [false]
	g.finished.connect(func() -> void: done[0] = true)
	var still := {}
	var worst := 0.0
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
				worst = maxf(worst, still[c.id])
				last[c.id] = c.position
	var scores := g.cars.values().map(func(c: Car) -> int: return c.score)
	for c: Car in g.cars.values():
		falls += c.awards.get("falls", 0)
		hits += c.awards.get("stolen", 0)
	var label := "%s/%s %s%s" % [job.mode, job.arena, ",".join(job.get("force_twists", ["random x2"])), job.get("force_chaos", "")]
	var ok: bool = bad == "" and worst < 7 and (done[0] or job.mode == "just")
	check(ok, "%-34s %4ds stuck<=%d stolen %d falls %d things<=%d pile %.1f/%d scores %s %s %s" % [label, t / 60, worst, hits, falls, most, pile / maxi(samples, 1), big, scores, g.team_score if g.use_teams else "", bad])
	g.queue_free()
	await ticks(3)


## One side of a real network match, started by tests/net.sh. Bots drive both human cars.
func test_net() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.get_slice("=", 1)
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	var errors := []
	var start := Time.get_ticks_msec()
	var left := "--rejoin" not in OS.get_cmdline_user_args()
	var first_car := -2
	while Time.get_ticks_msec() - start < 24000:
		await get_tree().physics_frame
		var g: Game = main.game
		if g: g.bot_inputs = true
		if g and not Net.host and g.phase == "play" and g.my_car >= 0: errors.append(g.correction)
		if not left and g and Time.get_ticks_msec() - start > 9000:
			left = true
			first_car = g.my_car
			main.quit_to_title()
			for i in 60: await get_tree().physics_frame
			Net.join_room(Net.make_code("127.0.0.1", Net.PORT))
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
	else: print("  info host sent %d KB/s" % (Net.bytes_out / 24000))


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
