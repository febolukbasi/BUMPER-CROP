class_name Game
extends Node3D
## One running match. The host simulates everything; every outcome reaches players through ev(), which runs
## the matching _ev_* function on the host and on all clients. Clients predict only their own car.

signal finished            # match over, results have been shown
signal chat(line: String, color: Color)

const SEND_EVERY := 2      # physics ticks between snapshots
const ROW := 27            # floats per car in a snapshot: id, state, last input, steer
const MAX_THINGS := 110

var arena: Arena
var mods := Content.BASE_MODS.duplicate()
var mode := "just"
var twists: Array = []
var cars := {}             # id -> Car
var things := {}           # id -> Thing
var my_car := -1
var clock := 0.0           # seconds since the round began, shared by everyone
var phase := "wheel"       # wheel, count, play, over, results
var phase_t := 0.0
var round_i := 0
var round_count := 1
var round_info := {}
var water := 0.0
var draining := false
var disco := 0.0
var team_score := [0, 0]
var use_teams := false
var goose_t := 0.0
var banner := ["", 0.0]    # text, seconds left
var replaying := false
var rules: Rounds          # host only
var results := {}
var chaos_level := 1

var jam_trails := []       # [car id, seconds left, next drop]
var magnets := []          # [car id, seconds left]
var links := []            # {a, b, type, t}
var _later := []           # [clock, callable]
var _next_thing := 1
var _tick := 0
var _inputs := {}          # car id -> {queue, ack, last}
var _seq := 0
var _pending := []         # client: [seq, throttle, steer, buttons]
var _steer := {}           # car id -> steer, for looks
var _ropes: Node3D
var truck: Node3D
var _cue_t := {}
var bot_inputs := false    # drive the local player's car with a bot too (tests)
var _own_bot: Bot

# replay of the funniest hit: [time, {car id: [pos, yaw]}]
var _tape := []
var _tape_t := 0.0
var best_hit := {"score": 0.0}
var _clip := []
var _clip_due := -1.0
var clip_time := -1.0      # >= 0 while the results screen is playing it


func _ready() -> void:
	Fx.world = self
	arena = Arena.new()   # replaced by the first round
	add_child(arena)
	_ropes = Node3D.new()
	add_child(_ropes)
	Net.received.connect(_on_net)
	process_physics_priority = 10


func _exit_tree() -> void:
	if Fx.world == self: Fx.world = null
	Fx.intensity = 0.0


# ================================================================ events

func ev(kind: String, args: Array) -> void:
	Net.send(0, "ev", [kind, args])
	callv("_ev_" + kind, args)


func _on_net(from: int, kind: String, args: Array) -> void:
	if Net.host:
		var c := car_of_peer(from)
		if not c: return
		match kind:
			"in": _take_input(c, args)
			"chat":
				if args.size() == 1: ev("chat", [c.id, str(args[0]).strip_edges().left(80)])
			"emote":
				if args.size() == 1 and args[0] is int: ev("emote", [c.id, posmod(args[0], Content.EMOTES.size())])
	elif kind == "ev" and has_method("_ev_" + args[0]):
		callv("_ev_" + args[0], args[1])
	elif kind == "snap": _take_snapshot(args[0], args[1])
	elif kind == "things": _take_things(args[0])


## Everything a late joiner needs, in order.
func sync_peer(peer: int) -> void:
	var send := func(k: String, a: Array) -> void: Net.send(peer, "ev", [k, a])
	send.call("roster", [_roster()])
	send.call("round", [round_info])
	send.call("phase", [phase, phase_t])
	for s in [Arena.OPEN, Arena.GONE]:
		var l := []
		for i in arena.tiles.size():
			if arena.tiles[i] == s: l.append(i)
		if not l.is_empty(): send.call("tiles", [l, s])
	for c: Car in cars.values(): send.call("parts", [c.id, c.parts, c.abilities])
	for t: Thing in things.values(): send.call("spawn", [t.id, t.kind, t.position, t.vel, t.data])
	send.call("score", _scores())


func _roster() -> Array:
	return cars.values().map(func(c: Car) -> Array: return [c.id, c.peer, c.nick, c.color_i, c.team, c.design])


func _ev_roster(list: Array) -> void:
	var keep := {}
	for r: Array in list:
		keep[r[0]] = true
		var c: Car = cars.get(r[0])
		var fresh := not c
		if fresh:
			c = Car.new()
			c.game = self
			c.id = r[0]
			add_child(c)
			cars[c.id] = c
			if not Fx.off:
				c.look = CarLook.new()
				add_child(c.look)
		var same: bool = not fresh and c.design == r[5] and c.nick == r[2] and c.team == r[4] and c.peer == r[1]
		c.peer = r[1]; c.nick = r[2]; c.color_i = r[3]; c.team = r[4]; c.design = r[5]
		if c.peer == Net.my_id(): my_car = c.id
		c.refresh_stats()
		if c.look and not same: c.look.setup(c)
	for id: int in cars.keys():
		if not keep.has(id):
			if cars[id].look: cars[id].look.queue_free()
			cars[id].queue_free()
			cars.erase(id)
	# tags hide on your own car, which may only be known now
	for c: Car in cars.values():
		if c.look: c.look.tag.visible = c.id != my_car


func _ev_round(info: Dictionary) -> void:
	round_info = info
	mode = info.mode
	twists = info.twists
	round_i = info.index
	round_count = info.count
	chaos_level = info.chaos
	use_teams = info.teams
	mods = Content.BASE_MODS.duplicate()
	for t: String in twists: mods.merge(Content.TWISTS[t].mods, true)
	if not Net.host:
		for k: String in info.tune:
			if Save.tune.has(k): tune_backup(k, info.tune[k])
	for t: Thing in things.values(): t.remove()
	things.clear()
	for l: Dictionary in links: _cut(l)
	links.clear()
	arena.queue_free()
	arena = Arena.new()
	add_child(arena)
	clock = 0.0; water = 0.0; draining = false; disco = 0.0
	arena.build(self, info.arena, info.seed, mode)
	if truck: truck.queue_free()
	truck = null
	if mode == "crop" and not Fx.off: truck = _make_truck()
	_pending.clear()
	_tape.clear()
	best_hit = {"score": 0.0} if round_i == 0 else best_hit
	if round_i == 0: _clip = []
	clip_time = -1.0
	results = {}
	for c: Car in cars.values():
		c.big = 2.2 if c.id == info.giant else 1.0
		if c.look: c.look.dance_t = .001


var _real_tune := {}
func tune_backup(k: String, v: float) -> void:
	if not _real_tune.has(k): _real_tune[k] = Save.tune[k]
	Save.tune[k] = v


func restore_tune() -> void:
	for k: String in _real_tune: Save.tune[k] = _real_tune[k]


func _ev_phase(p: String, t: float) -> void:
	phase = p
	phase_t = t
	match p:
		"count": say("READY...", 1.0)
		"play":
			say("BONK!", 1.0)
			Fx.play("go")
		"over": Fx.play("fanfare")


func say(text: String, t := 2.0) -> void:
	banner = [text, t]


func _ev_banner(text: String, t: float, sound: String) -> void:
	say(text, t)
	if sound != "": Fx.play(sound)


func _ev_parts(id: int, p: Array, a: Array) -> void:
	var c: Car = cars.get(id)
	if not c: return
	if not Net.host:
		c.parts = p
		c.abilities = a
	c.refresh_stats()
	if c.look: c.look.refresh_parts()


func send_parts(c: Car) -> void:
	c.awards["pile"] = maxi(c.awards.get("pile", 0), c.parts.size())
	ev("parts", [c.id, c.parts, c.abilities])


func _ev_spawn(tid: int, kind: String, pos: Vector3, v: Vector3, data: Dictionary) -> void:
	if things.has(tid): return
	var t := Thing.new()
	add_child(t)
	t.setup(self, tid, kind, pos, v, data)
	things[tid] = t
	if kind in ["fist", "cup"]: Fx.play("whoosh", pos)


func spawn(kind: String, pos: Vector3, v := Vector3.ZERO, data := {}) -> Thing:
	if things.size() >= MAX_THINGS and kind in ["junk", "duck", "jam", "glob"]:
		return null
	_next_thing += 1
	ev("spawn", [_next_thing, kind, pos, v, data])
	return things[_next_thing]


func _ev_gone(tid: int, how: String) -> void:
	var t: Thing = things.get(tid)
	if not t: return
	if how == "pop":
		Fx.puff(t.position, 6)
		Fx.play("pop", t.position)
	elif how == "boom":
		Fx.puff(t.position, 18, Color("ffb52e"), 1.6, 12.0)
		Fx.stars(t.position, 14)
		Fx.word("KABOING!", t.position + Vector3.UP * 2, Color("ff8a1f"), 1.5)
		Fx.play("explode", t.position)
		Fx.add_shake(.7, t.position)
	t.remove()
	things.erase(tid)


func drop(t: Thing, how := "") -> void:
	if things.has(t.id): ev("gone", [t.id, how])


func _ev_sound(name: String, pos: Vector3, pitch: float) -> void:
	Fx.play(name, pos, pitch)


func _ev_word(text: String, pos: Vector3, col: String, size: float, sound: String) -> void:
	Fx.word(text, pos, Color(col), size)
	Fx.play(sound, pos)


func _ev_tiles(list: Array, state: int) -> void:
	arena.set_tiles(list, state)
	if state == Arena.WARN and not list.is_empty(): Fx.play("warn", arena.tile_pos(list[0]), 1.0, -8.0)


func _ev_disco(t: float) -> void:
	disco = t


func _ev_score(scores: Dictionary, teams: Array) -> void:
	team_score = teams
	for id: int in scores:
		if cars.has(id): cars[id].score = scores[id]


func _scores() -> Array:
	var d := {}
	for c: Car in cars.values(): d[c.id] = c.score
	return [d, team_score]


func add_score(c: Car, n: int) -> void:
	c.score += n
	if c.team >= 0: team_score[c.team] += n
	ev("score", _scores())


func _ev_wind(id: int, slot: int, key: String, combo: bool) -> void:
	var c: Car = cars.get(id)
	if not c: return
	if c.look: c.look.wind_up(slot)
	if Content.ABILITIES[key].wind > 0.0: Fx.play("warn", c.position, 1.3, -6.0)
	if combo: Fx.word(Content.COMBOS[key][1], c.position + Vector3.UP * 3.4, Color("ffb52e"), .9, 1.1)


func _ev_fire(id: int, key: String, combo: bool) -> void:
	var c: Car = cars.get(id)
	if not c: return
	var p := c.position
	match key:
		"magnet":
			Fx.play("magnet", p)
			Fx.stars(p, 8, Color("7fe8ff"), 12.0)
		"pogo":
			Fx.play("boing", p, 1.3)
			Fx.puff(p - Vector3.UP * c.radius, 8)
		"blower":
			Fx.play("whoosh", p, .7)
			for i in 3: Fx.puff(p + c.forward() * (2.0 + i * 2.2), 7, Color("d1265f") if combo else Color("e6fbff"), .9, 9.0)
		"trombone":
			Fx.play("trombone", p)
			Fx.word("BWAAAMP!", p + Vector3.UP * 3, Color("ffc23d"), 1.4)
			Fx.puff(p, 18, Color("ffe9a8"), .9, 16.0)
			Fx.add_shake(.35, p)
		"rocket": Fx.play("rocket", p)
		"jam": Fx.play("splat", p)
		"bubble": Fx.play("bubble", p)
		"goose": Fx.play("goose", p)
		"decoy": Fx.play("pop", p, .7)


func _ev_swap(a: int, b: int, pa: Vector3, pb: Vector3) -> void:
	for p: Vector3 in [pa, pb]:
		Fx.stars(p, 14, Color("b45cff"))
		Fx.word("SWAP!", p + Vector3.UP * 2, Color("b45cff"))
	Fx.play("slip", pa)
	for id in [a, b]:
		if cars.has(id) and cars[id].look: cars[id].look.error = Vector3.ZERO


func _ev_chat(id: int, text: String) -> void:
	if cars.has(id) and text != "":
		chat.emit("%s: %s" % [cars[id].nick, text], Save.color(cars[id].color_i))


func _ev_note(text: String) -> void:
	chat.emit(text, Color("fff2a8"))


func _ev_emote(id: int, i: int) -> void:
	var c: Car = cars.get(id)
	if c and c.look:
		c.look.emote(Content.EMOTES[i])
		Fx.play("squeak", c.position, Content.VOICES[c.design.voice])


func _ev_horn(id: int) -> void:
	var c: Car = cars.get(id)
	if not c or (c.id == my_car and not Net.host): return
	honk(c)


func honk(c: Car) -> void:
	var n: int = c.design.horn
	Fx.play("horn%d" % (randi() % Content.HORNS.size() if c.scramble_t > 0.0 else n), c.position, 1.0 / sqrt(c.radius), 0.0, "Horns")
	if c.look: c.look._squash_v += 2.0


func _ev_link(a: int, b: int, type: String, t: float) -> void:
	var l := {"a": a, "b": b, "type": type, "t": t}
	if not Fx.off:
		l.node = MeshInstance3D.new()
		l.node.mesh = Toy.mesh([["cyl", "e0b27a" if type == "rope" else "*7fe8ff", Vector3.ZERO, Vector3(.16, 1, .16)]])
		l.node.material_override = Toy.material(false)
		_ropes.add_child(l.node)
	links.append(l)


func _ev_unlink(a: int, b: int) -> void:
	for l: Dictionary in links.duplicate():
		if l.a == a and l.b == b:
			_cut(l)
			links.erase(l)


func _cut(l: Dictionary) -> void:
	if l.has("node"): l.node.queue_free()


func _ev_results(r: Dictionary) -> void:
	results = r
	for c: Car in cars.values():
		if c.look and c.id in r.winners: c.look.dance_t = 30.0
	clip_time = 0.0 if _clip.size() > 4 else -1.0
	Fx.play("cheer")


func _ev_finish() -> void:
	finished.emit()


# ================================================================ bumping

func active_cars() -> Array:
	return cars.values().filter(func(c: Car) -> bool: return not c.has(Car.GHOST))


func enemies(a: Car, b: Car) -> bool:
	return a.team < 0 or a.team != b.team


func nearest(c: Car, reach: float) -> Car:
	var best: Car = null
	for o: Car in active_cars():
		if o != c and enemies(c, o) and c.position.distance_to(o.position) < reach:
			if not best or c.position.distance_squared_to(o.position) < c.position.distance_squared_to(best.position): best = o
	return best


func rank_value(c: Car) -> float:
	return c.score + c.parts.size() * .5


func _bump(a: Car, b: Car) -> void:
	var d := b.position - a.position
	var reach := a.radius + b.radius
	var dist := d.length()
	if dist > reach or dist < .001:
		return
	if absf(d.y) > dist * .66:
		_head_bonk(a if d.y < 0.0 else b, b if d.y < 0.0 else a)
		return
	var n := Vector3(d.x, 0, d.z).normalized()
	var share := b.mass / (a.mass + b.mass)
	a.move_and_collide(-n * (reach - dist) * share)
	b.move_and_collide(n * (reach - dist) * (1.0 - share))
	var va := a.vel.dot(n)
	var vb := -b.vel.dot(n)
	var closing := va + vb
	if closing < 1.2 or clock - a.bump_time.get(b.id, -9.0) < .12:
		return
	a.bump_time[b.id] = clock
	var j: float = (1.0 + Save.tune.bounce) * closing * a.mass * b.mass / (a.mass + b.mass)
	var ta := _threat(a, va)
	var tb := _threat(b, vb)
	a.vel -= n * j / a.mass
	b.vel += n * j / b.mass
	var att := a if ta >= tb else b
	var vic := b if att == a else a
	var dir := n if att == a else -n
	var label := ""
	var power := maxf(ta, tb) * .75 + closing * .25
	power *= clampf(pow(att.mass / vic.mass, .3), .8, 1.35)
	if att.wall_time < 1.1 and power > 8.0:
		power *= 1.25
		label = "TRICK SHOT!"
		att.awards["trick"] = att.awards.get("trick", 0) + 1
	if absf(ta - tb) < 2.0 and ta > 7.0:
		label = "CLASH!"
	hit(att, vic, power, dir, label)


func _threat(c: Car, v: float) -> float:
	return v * (1.2 if c.dash_t > 0.0 else 1.0) * (1.2 if c.rocket_t > 0.0 else 1.0)


func _head_bonk(top: Car, low: Car) -> void:
	if top.vel.y - low.vel.y > -2.0 or clock - top.bump_time.get(low.id, -9.0) < .3:
		if top.vel.y < 3.0: top.vel += Vector3(top.position.x - low.position.x, .5, top.position.z - low.position.z).normalized() * 1.5
		return
	top.bump_time[low.id] = clock
	low.bump_time[top.id] = clock
	top.vel.y = 12.0
	top.awards["heads"] = top.awards.get("heads", 0) + 1
	hit(top, low, 15.0, top.forward() * .5, "HEAD BONK!")


## The one place where somebody gets hit. Cars, gloves, geese and bombs all end up here (att may be null).
func hit(att: Car, vic: Car, power: float, dir: Vector3, label := "") -> void:
	if vic.has(Car.GHOST) or phase == "wheel" or phase == "count":
		return
	var t := Save.tune
	if vic.brace_t > 0.0 and label != "HEAD BONK!":
		vic.vel *= .25
		vic.awards["nope"] = vic.awards.get("nope", 0) + 1
		if att:
			att.vel = -dir * maxf(15.0, power * 1.1) + Vector3.UP * 6.0
			att.stun_t = t.stun
			att.dash_t = 0.0
			att.spin = t.spin
			var got := _take(vic, att, 1) if power > t.steal_at and enemies(att, vic) and att.protect_t <= 0.0 else 0
			att.protect_t = t.protect
			rules.on_hit(vic, att, power, false)
			ev("bump", [vic.id, att.id, maxf(power, 10.0), vic.position - dir * vic.radius, -dir, "DENIED!", got])
		return
	var facing := vic.forward().dot(-dir)
	var angle := 1.0 if facing > .5 else (1.6 if facing < -.5 else 1.35)
	var strength := power * angle
	var safe := vic.protect_t > 0.0
	var soft := .35 if safe else 1.0
	vic.vel += dir * power * t.knock * soft / clampf(sqrt(vic.mass), .7, 1.8)
	vic.vel.y = maxf(vic.vel.y, clampf(power * t.pop, 0.0, 9.0) * soft)
	var turn := signf(vic.forward().cross(dir).y + .01)
	vic.spin += turn * t.spin * clampf(power / 15.0, 0.0, 1.5) * soft
	vic.last_attacker = att.id if att else -1
	vic.last_attack_time = clock
	var got := 0
	var reverse: bool = att != null and att.vel.dot(att.forward()) < -1.0 and mods.backwards
	if not safe and strength > t.steal_at and (not att or enemies(att, vic)):
		var n := clampi(1 + int((strength - t.steal_at) / t.steal_step), 1, 4)
		if att and vic.parts.size() > att.parts.size() + 4: n += 1   # small cars rob giants
		if reverse: n *= 2
		got = _take(att, vic, n)
		vic.stun_t = t.stun * clampf(strength / 16.0, .4, 1.2)
		vic.protect_t = t.protect
		vic.charge = 0.0
		release(vic)
	if att:
		att.awards["bonk"] = maxf(att.awards.get("bonk", 0.0), power)
		rules.on_hit(att, vic, strength, reverse)
	if reverse and got > 0: label = "REVERSE x2!"
	ev("bump", [att.id if att else -1, vic.id, power * soft, vic.position - dir * vic.radius, dir, label, got])


## Moves n parts from vic. Roughly half stick to the attacker, the rest scatter for anyone.
func _take(att: Car, vic: Car, n: int) -> int:
	if vic.parts.is_empty() and vic.abilities.is_empty():
		if not att: return 0
		vic.parts.append([Content.PARTS.keys().pick_random(), vic.color_i, clock])   # there's always one more bolt
	var got := 0
	for i in n:
		var use_ability := not vic.abilities.is_empty() and (vic.parts.is_empty() or randf() < .25)
		if not use_ability and vic.parts.is_empty(): break
		got += 1
		var mine := att != null and i % 2 == 0
		if use_ability:
			var k := randi() % vic.abilities.size()
			var a: Array = vic.abilities[k]
			vic.abilities.remove_at(k)
			vic.ability_cd.remove_at(k)
			vic.ability_cd.append(0.0)
			if mine and att.abilities.size() < 3: att.abilities.append([a[0], a[1]])
			else: _scatter(vic, {"ability": a[0], "uses": a[1]})
		else:
			var p: Array = vic.parts.pop_at(randi() % vic.parts.size())
			if mine and att.parts.size() < 30: att.parts.append([p[0], p[1], clock])
			else: _scatter(vic, {"type": p[0], "col": p[1]})
	if att:
		att.awards["stolen"] = att.awards.get("stolen", 0) + got
		send_parts(att)
	send_parts(vic)
	return got


func _scatter(c: Car, data: Dictionary) -> void:
	data["not"] = c.id
	var a := randf() * TAU
	spawn("junk", c.position + Vector3.UP * 1.2, Vector3(sin(a) * randf_range(4, 9), randf_range(7, 12), cos(a) * randf_range(4, 9)) + c.vel * .3, data)


func _ev_bump(a: int, v: int, power: float, pos: Vector3, dir: Vector3, label: String, got: int) -> void:
	var att: Car = cars.get(a)
	var vic: Car = cars.get(v)
	if not vic: return
	if att and att.look: att.look.hit(power * .6, -dir, false)
	if vic.look: vic.look.hit(power, dir, true)
	var big := power > 15.0
	if power < 4.0:
		Fx.play("squeak", pos, randf_range(.8, 1.1), -8.0)
		return
	Fx.play("bonk%d" % (2 if power > 20.0 else (1 if power > 12.0 else 0)), pos, 1.0, clampf(power - 16.0, -12.0, 3.0))
	if big: Fx.play("boing", pos, .9, -5.0)
	Fx.stars(pos + Vector3.UP * .4, clampi(int(power * .8), 4, 22), Color("ffe14d"), 5.0 + power * .4)
	Fx.puff(pos, clampi(int(power * .4), 2, 10))
	Fx.add_shake(clampf(power * .035, 0.0, .9), pos)
	var word := label if label != "" else ("BONK!" if power > 9.0 else "bonk")
	# Your own hits shout. Other people's only get a word if they're worth looking at.
	var mine := a == my_car or v == my_car or my_car < 0
	if mine or power > 13.0:
		Fx.word(word, pos + Vector3.UP * 1.8, Color("ff5d5d") if big else Color("ffe14d"), clampf(power * .07, .6, 2.0) * (1.0 if mine else .5), .9 if mine else .5)
	if got > 0 and att and att.look and not Fx.off:
		for i in mini(got, 3): _fly_part(vic, att, i)
	var fun := power + got * 2.0 + (8.0 if label != "" else 0.0) + (6.0 if att and vic.radius > att.radius * 1.4 else 0.0)
	if phase == "play" and a >= 0 and fun > best_hit.score:
		best_hit = {"score": fun, "a": a, "v": v, "pos": pos, "t": _tape_t, "power": power, "word": word}
		_clip_due = _tape_t + 1.1


## A quick cosmetic hop from one car to the other, so you can see where your stuff went.
func _fly_part(from: Car, to: Car, i: int) -> void:
	var n := Toy.node(Content.PARTS[to.parts[-1][0] if not to.parts.is_empty() else "tyre"].m, {"A": Save.color(from.color_i)})
	add_child(n)
	var start := from.position + Vector3.UP
	var t := n.create_tween()
	t.tween_interval(i * .06)
	t.tween_method(func(k: float) -> void:
		if is_instance_valid(to): n.position = start.lerp(to.position + Vector3.UP * .8, k * k) + Vector3.UP * sin(k * PI) * 3.5
		n.rotation = Vector3(k * 9.0, k * 7.0, 0), 0.0, 1.0, .42)
	t.tween_callback(n.queue_free)


func on_wall_hit(c: Car, speed: float) -> void:
	if Net.host:
		c.awards["walls"] = c.awards.get("walls", 0) + 1
		Net.send(0, "ev", ["wall", [c.id, speed]], false)
	if Net.host or c.id == my_car: _wall_fx(c, speed)


func _ev_wall(id: int, speed: float) -> void:
	if id != my_car and cars.has(id): _wall_fx(cars[id], speed)


func _wall_fx(c: Car, speed: float) -> void:
	Fx.play("boing", c.position, 1.3 - speed * .015, clampf(speed - 22.0, -14.0, 0.0))
	Fx.puff(c.position, 3)
	if c.look: c.look.hit(speed * .5, Vector3.ZERO, false)


func on_feature(i: int, b: Body) -> void:
	if replaying: return
	if Net.host:
		if clock - _cue_t.get(i, -9.0) > .1:
			_cue_t[i] = clock
			Net.send(0, "ev", ["feature", [i, b.position]], false)
			_ev_feature(i, b.position)
	elif clock - _cue_t.get(i, -9.0) > .3:
		_cue_t[i] = clock
		_feature_fx(i, b.position)


func _ev_feature(i: int, pos: Vector3) -> void:
	if not Net.host and clock - _cue_t.get(i, -9.0) < .4: return   # already shown by prediction
	_feature_fx(i, pos)


func _feature_fx(i: int, pos: Vector3) -> void:
	if i >= arena.features.size(): return
	arena.cue_feature(i)
	Fx.play("boing", pos, 1.5 if arena.features[i].t == "bumper" else 1.0, -3.0)
	Fx.stars(pos, 5, Color("7fe8ff"), 7.0)


# ================================================================ links: plunger rope and magnet stick

func link(a: Car, b: Car, type: String, t: float) -> void:
	ev("link", [a.id, b.id, type, t])


func grab(holder: Car, victim: Car) -> void:
	release(holder)
	link(holder, victim, "rope", 2.4)
	ev("word", ["GOTCHA!", victim.position + Vector3.UP * 2.5, "ff8a5d", 1.0, "squeak"])


func release(holder: Car) -> bool:
	for l: Dictionary in links:
		if l.a == holder.id and l.type == "rope":
			ev("unlink", [l.a, l.b])
			var v: Car = cars.get(l.b)
			if v: v.vel = v.vel.normalized() * maxf(v.vel.length(), 20.0) + Vector3.UP * 5.0
			return true
	return false


func _pull_links(dt: float) -> void:
	for l: Dictionary in links.duplicate():
		l.t -= dt
		var a: Car = cars.get(l.a)
		var b: Car = cars.get(l.b)
		if not a or not b or a.has(Car.GHOST) or b.has(Car.GHOST) or l.t <= 0.0:
			if a and l.type == "rope" and l.t <= 0.0: release(a)
			else: ev("unlink", [l.a, l.b])
			continue
		var d := b.position - a.position
		if l.type == "rope":
			l.spin = l.get("spin", atan2(d.x, d.z)) + 6.5 * dt
			var want := a.position + Vector3(sin(l.spin), .12, cos(l.spin)) * (4.2 * maxf(a.radius, 1.0))
			b.vel = (want - b.position) * 9.0 + a.vel * .5
			b.last_attacker = a.id
			b.last_attack_time = clock
			if b.dash_t > 0.0: l.t -= dt * 4.0
		else:
			var pull := d.normalized() * minf(d.length() * 5.0, 42.0) * dt * 2.0
			a.vel += pull
			b.vel -= pull


# ================================================================ host tick

func later(delay: float, what: Callable) -> void:
	_later.append([clock + delay, what])


func car_of_peer(peer: int) -> Car:
	for c: Car in cars.values():
		if c.peer == peer: return c
	return null


func _physics_process(dt: float) -> void:
	if arena.key == "": return
	_tick += 1
	if Net.host: _host_tick(dt)
	else: _client_tick(dt)


func frozen() -> bool:
	return phase in ["wheel", "count", "results"]


func read_local_input() -> Array:
	var c: Car = cars.get(my_car)
	if bot_inputs and c:
		if not _own_bot: _own_bot = Bot.new(2)
		return _own_bot.think(self, c, 1.0 / 60.0)
	if get_viewport().gui_get_focus_owner() is LineEdit or get_tree().get_meta("menu_open", false):
		return [0.0, 0.0, 0]
	var b := 0
	var names := ["dash", "brace", "use1", "use2", "use3", "horn"]
	for i in names.size():
		if Input.is_action_pressed(names[i]): b |= 1 << i
	return [Input.get_axis("brake", "gas"), Input.get_axis("left", "right"), b]


func _host_tick(dt: float) -> void:
	if phase != "results":
		clock += dt
	rules.tick(dt)
	var hold := frozen()
	for c: Car in cars.values():
		var inp: Array
		if c.id == my_car: inp = read_local_input()
		elif c.peer != 0: inp = _next_input(c)
		else:
			if not c.bot: c.bot = Bot.new(rules.bot_skill)
			inp = c.bot.think(self, c, dt)
		if hold: inp = [0.0, 0.0, 0]
		_steer[c.id] = inp[1]
		var pressed: int = inp[2] & ~c.buttons
		if pressed & Car.HORN: _horn(c)
		for s in 3:
			c.ability_cd[s] = maxf(0.0, c.ability_cd[s] - dt)
			if pressed & (Car.USE1 << s): Abilities.use(self, c, s)
		c.step(inp[0], inp[1], inp[2], dt)
		if c.position.y < -9.0: rules.on_fall(c)
	var live := active_cars()
	for i in live.size():
		for j in range(i + 1, live.size()):
			_bump(live[i], live[j])
	_step_things(dt, live)
	_pull_links(dt)
	for m: Array in magnets.duplicate():
		m[1] -= dt
		var c: Car = cars.get(m[0])
		if not c or m[1] <= 0.0:
			magnets.erase(m)
			continue
		for t: Thing in things.values():
			var d := c.position - t.position
			if t.kind in ["junk", "gift", "duck"] and d.length() < 13.0:
				t.vel += d.normalized() * 95.0 * dt
	for j: Array in jam_trails.duplicate():
		j[1] -= dt
		j[2] -= dt
		var c: Car = cars.get(j[0])
		if not c or j[1] <= 0.0: jam_trails.erase(j)
		elif j[2] <= 0.0 and c.grounded:
			j[2] = .22
			spawn("jam", Vector3(c.position.x, .05, c.position.z) - c.forward() * c.radius, Vector3.ZERO, {"owner": c.id})
	var due := _later.filter(func(l: Array) -> bool: return l[0] <= clock)
	_later = _later.filter(func(l: Array) -> bool: return l[0] > clock)
	for l: Array in due: l[1].call()
	disco = maxf(0.0, disco - dt)
	if Net.online and _tick % SEND_EVERY == 0: _send_snapshot()


func _horn(c: Car) -> void:
	ev("horn", [c.id])
	c.awards["honks"] = c.awards.get("honks", 0) + 1
	if c.has(Car.GHOST) and c.ability_cd[0] <= 0.0:
		c.ability_cd[0] = 2.5   # ghosts can only say boo
		ev("word", ["BOO!", c.position + Vector3.UP * 2, "d8e8ff", .8, "slip"])
		for o: Car in active_cars():
			var d := o.position - c.position
			if d.length() < 4.5: o.vel += Vector3(d.x, 0, d.z).normalized() * 5.0


func _step_things(dt: float, live: Array) -> void:
	for t: Thing in things.values():
		if not t.step(dt):
			if t.kind == "bomb" and t.position.y > -5.0: _explode(t)
			else: drop(t, "pop" if t.kind in ["duck", "toast", "decoy", "bubble", "beachball"] and t.position.y > -5.0 else "")
			if t.kind == "ball": rules.kickoff()
			continue
		for c: Car in live:
			var d := t.position - c.position
			if d.length_squared() < pow(t.radius + c.radius + (.35 if t.kind in ["junk", "gift"] else 0.0), 2.0):
				_touch(c, t, d)
				if not things.has(t.id): break
	# balls and ducks also knock each other about
	var solid := things.values().filter(func(t: Thing) -> bool: return t.kind in ["ball", "beachball", "duck", "bomb", "marcher"])
	for i in solid.size():
		for j in range(i + 1, solid.size()):
			_elastic(solid[i], solid[j], .7)


func _elastic(a: Body, b: Body, bounce: float) -> float:
	var d := b.position - a.position
	var dist := d.length()
	if dist > a.radius + b.radius or dist < .001: return 0.0
	var n := d / dist
	var share := b.mass / (a.mass + b.mass)
	a.position -= n * (a.radius + b.radius - dist) * share * .5
	b.position += n * (a.radius + b.radius - dist) * (1.0 - share)
	var closing := (a.vel - b.vel).dot(n)
	if closing <= 0.0: return 0.0
	var j := (1.0 + bounce) * closing * a.mass * b.mass / (a.mass + b.mass)
	a.vel -= n * j / a.mass
	b.vel += n * j / b.mass
	return closing


func _touch(c: Car, t: Thing, d: Vector3) -> void:
	match t.kind:
		"junk":
			if t.age < .45 or (t.data.get("not", -1) == c.id and t.age < 1.2) or c.bubble_t > 0.0: return
			if t.data.has("ability"):
				if c.abilities.size() >= 3: return
				c.abilities.append([t.data.ability, t.data.uses])
			else:
				if c.parts.size() >= 30: return
				c.parts.append([t.data.type, t.data.col, clock])
			drop(t)
			send_parts(c)
			ev("sound", ["pickup", c.position, .9 + .02 * c.parts.size()])
		"gift": rules.open_gift(c, t)
		"jam", "glob":
			if t.data.owner != c.id or t.age > 4.0: c.jam_t = .3
		"fist", "cup", "bubble":
			if t.data.owner != c.id and not t.touched.has(c.id):
				var o: Car = cars.get(t.data.owner)
				if o and not enemies(o, c): return
				t.touched[c.id] = clock
				Abilities.projectile_hit(self, t, c)
				if t.data.owner == c.id: t.touched.clear()
		"goose":
			_elastic(c, t, .2)
			if clock - t.touched.get(c.id, -9.0) > 1.6:
				t.touched[c.id] = clock
				c.awards["goosed"] = c.awards.get("goosed", 0) + 1
				hit(null, c, 11.0, -Vector3(d.x, 0, d.z).normalized(), "HONK!")
				ev("sound", ["goose", t.position, 1.0])
		"marcher":
			if _elastic(c, t, .6) > 1.0 and clock - t.touched.get(c.id, -9.0) > 1.0:
				t.touched[c.id] = clock
				hit(null, c, 12.0, -Vector3(d.x, 0, d.z).normalized(), "TOOT!")
		"decoy":
			if t.data.owner == c.id and t.age < 1.0: return
			if _elastic(c, t, 1.2) > 6.0:
				ev("word", ["CARDBOARD!", t.position + Vector3.UP * 2, "c9995e", .9, "boing"])
				c.stun_t = .35
				drop(t, "pop")
		_:
			var speed := _elastic(c, t, .8 if t.kind != "ball" else .95)
			if t.kind == "ball" and speed > 0.0:
				t.data.last = c.id
				t.data.rev = c.vel.dot(c.forward()) < -1.0
				if speed > 5.0:
					t.vel.y += speed * .22
					ev("sound", ["bonk0", t.position, 1.5])
			elif speed > 4.0: ev("sound", ["quack" if t.kind == "duck" else "boing", t.position, 1.0])


func _explode(t: Thing) -> void:
	drop(t, "boom")
	for c: Car in active_cars():
		var d := c.position - t.position
		if d.length() < 6.5: hit(null, c, 20.0 - d.length() * 1.6, Vector3(d.x, 0, d.z).normalized(), "BOOM!")
	for o: Thing in things.values():
		var d := o.position - t.position
		if d.length() < 7.0: o.vel += (d.normalized() + Vector3.UP * .5) * 14.0


# ================================================================ network: inputs and snapshots

func _take_input(c: Car, args: Array) -> void:
	if args.size() != 2 or not args[0] is int or not args[1] is PackedFloat32Array: return
	var vals: PackedFloat32Array = args[1]
	if vals.size() % 3 != 0 or vals.size() > 30: return
	var s: Dictionary = _inputs.get_or_add(c.id, {"queue": [], "ack": 0, "last": [0.0, 0.0, 0], "peer": c.peer})
	if s.peer != c.peer: s.merge({"queue": [], "ack": 0, "peer": c.peer}, true)
	var n := vals.size() / 3
	for i in n:
		var q: int = args[0] - n + 1 + i
		var newest: int = s.queue[-1][0] if not s.queue.is_empty() else s.ack
		if q > newest:
			var th := vals[i * 3]
			var st := vals[i * 3 + 1]
			if not is_finite(th) or not is_finite(st): return
			s.queue.append([q, clampf(th, -1, 1), clampf(st, -1, 1), int(vals[i * 3 + 2]) & 63])
	# A queue that keeps growing is pure delay, so trim it back.
	if s.queue.size() > 9: s.queue = s.queue.slice(-4)


func _next_input(c: Car) -> Array:
	var s: Dictionary = _inputs.get(c.id, {})
	if s.is_empty(): return [0.0, 0.0, 0]
	if not s.queue.is_empty():
		var q: Array = s.queue.pop_front()
		s.ack = q[0]
		s.last = [q[1], q[2], q[3]]
	return s.last   # nothing arrived in time: assume they're still doing the same thing


func _send_snapshot() -> void:
	var a := PackedFloat32Array()
	for c: Car in cars.values():
		a.append(c.id)
		a.append_array(c.get_state())
		a.append(_inputs.get(c.id, {}).get("ack", 0))
		a.append(_steer.get(c.id, 0.0))
	Net.send(0, "snap", [PackedFloat32Array([clock, water, 1.0 if draining else 0.0, disco, goose_t, phase_t, _tick]), a], false)
	if _tick % (SEND_EVERY * 2) == 0:
		var b := PackedFloat32Array()
		for t: Thing in things.values():
			if t.moved(): b.append_array([t.id, t.position.x, t.position.y, t.position.z, t.yaw, t.radius])
		# A lost packet must not leave a resting thing in the wrong place, so repeat everything now and then.
		if _tick % 60 == 0:
			for t: Thing in things.values(): t._sent = Vector3.INF
		if not b.is_empty(): Net.send(0, "things", [b], false)


var _last_snap := -1.0
var correction := 0.0      # how far the host's last answer moved our own car, in metres
func _take_snapshot(head: PackedFloat32Array, a: PackedFloat32Array) -> void:
	if head.size() != 7 or head[6] <= _last_snap or arena.key == "": return   # late packet
	_last_snap = head[6]
	water = head[1]; draining = head[2] > .5; disco = head[3]; goose_t = head[4]; phase_t = head[5]
	clock = head[0]
	var lead := minf(Net.rtt, .25)
	for o in range(0, a.size(), ROW):
		var c: Car = cars.get(int(a[o]))
		if not c: continue
		var old := c.position
		var old_yaw := c.yaw
		c.set_state(a, o + 1)
		c.refresh_stats()
		if c.id == my_car:
			# Rewind to the host's answer, then replay what it hasn't seen yet.
			var ack := int(a[o + 25])
			_pending = _pending.filter(func(p: Array) -> bool: return p[0] > ack)
			replaying = true
			for p: Array in _pending:
				clock += 1.0 / 60.0
				c.step(p[1], p[2], p[3], 1.0 / 60.0)
			replaying = false
			correction = old.distance_to(c.position)
		else:
			_steer[c.id] = a[o + 26]
			# Guess where they are on the same timeline as our own predicted car.
			c.position += Vector3(c.vel.x, 0, c.vel.z) * lead
			c.position.x = clampf(c.position.x, -arena.half + 1, arena.half - 1)
			c.position.z = clampf(c.position.z, -arena.half + 1, arena.half - 1)
		if c.look:
			var err := old - c.position
			if err.length() < 7.0:
				c.look.error += err
				c.look.yaw_error = wrapf(c.look.yaw_error + old_yaw - c.yaw, -PI, PI)
			else: c.look.error = Vector3.ZERO
		c.prev_pos = c.position


func _take_things(b: PackedFloat32Array) -> void:
	for o in range(0, b.size(), 6):
		var t: Thing = things.get(int(b[o]))
		if t:
			t.position = Vector3(b[o + 1], b[o + 2], b[o + 3])
			t.yaw = b[o + 4]
			t.radius = b[o + 5]


func _client_tick(dt: float) -> void:
	if phase != "results": clock += dt
	phase_t = maxf(0.0, phase_t - dt)
	var me: Car = cars.get(my_car)
	if me:
		var inp := read_local_input()
		if inp[2] & Car.HORN and not me.buttons & Car.HORN: honk(me)
		_seq += 1
		_pending.append([_seq, inp[0], inp[1], inp[2]] if not frozen() else [_seq, 0.0, 0.0, 0])
		if _pending.size() > 60: _pending.pop_front()
		var p: Array = _pending[-1]
		_steer[my_car] = p[2]
		me.step(p[1], p[2], p[3], dt)
		var pack := PackedFloat32Array()
		for q: Array in _pending.slice(-5): pack.append_array([q[1], q[2], q[3]])   # resend recent ones in case of loss
		Net.send(1, "in", [_seq, pack], false)
		_soft_bump(me)
	for c: Car in cars.values():
		if c.id != my_car:
			c.prev_pos = c.position
			c.position += c.vel * dt * (1.0 if c.position.y > c.radius + .1 else 0.0) + Vector3(c.vel.x, 0, c.vel.z) * dt * (0.0 if c.position.y > c.radius + .1 else 1.0)
			if not arena.hole_at(c.position): c.position.y = maxf(c.position.y, c.radius)
			c.yaw -= (_steer.get(c.id, 0.0) * Save.tune.turn - c.spin) * dt * (1.0 if c.stun_t <= 0.0 else .3)
	for l: Dictionary in links: l.t -= dt


## Instant local reaction when our predicted car touches someone. The host's verdict replaces it moments later.
func _soft_bump(me: Car) -> void:
	if me.has(Car.GHOST): return
	for o: Car in active_cars():
		if o == me: continue
		var d := o.position - me.position
		var dist := d.length()
		if dist > me.radius + o.radius or dist < .01 or absf(d.y) > dist * .66: continue
		var n := Vector3(d.x, 0, d.z).normalized()
		me.position -= n * (me.radius + o.radius - dist) * .5
		var closing := (me.vel - o.vel).dot(n)
		if closing > 1.2:
			me.vel -= n * (1.0 + Save.tune.bounce) * closing * o.mass / (me.mass + o.mass)
			if clock - me.bump_time.get(o.id, -9.0) > .3:
				me.bump_time[o.id] = clock
				Fx.play("squeak", me.position, .7, -6.0)
				Fx.stars(me.position + n * me.radius, 4)
				if me.look: me.look.hit(closing * .4, n, false)


# ================================================================ showing it

func truck_pos(t: float) -> Vector3:
	var a := t * .22
	return Vector3(sin(a) * arena.half * .62, 0, sin(a * 2.0) * arena.half * .36)


func _make_truck() -> Node3D:
	var n := Toy.node([["box", "35c94a", Vector3(0, 1.7, .6), Vector3(2.6, 2.4, 3.6), Vector3.ZERO, .25], ["box", "ffffff", Vector3(0, 1.1, -2.0), Vector3(2.4, 1.6, 1.6), Vector3.ZERO, .6], ["box", "7fd6ff", Vector3(0, 1.5, -2.7), Vector3(1.9, .7, .4)], ["box", "3a3550", Vector3(0, 1.6, 2.45), Vector3(2.1, 1.9, .2)], ["ball", "*ffd21f", Vector3(.7, .7, -2.85), Vector3(.4, .4, .2)], ["ball", "*ffd21f", Vector3(-.7, .7, -2.85), Vector3(.4, .4, .2)], ["cyl", "3a3550", Vector3(1.25, .5, 1.5), Vector3(1, .4, 1), Vector3(0, 0, 90)], ["cyl", "3a3550", Vector3(-1.25, .5, 1.5), Vector3(1, .4, 1), Vector3(0, 0, 90)], ["cyl", "3a3550", Vector3(1.25, .5, -1.7), Vector3(1, .4, 1), Vector3(0, 0, 90)], ["cyl", "3a3550", Vector3(-1.25, .5, -1.7), Vector3(1, .4, 1), Vector3(0, 0, 90)]])
	var l := Label3D.new()
	l.text = "BANK!"
	l.font_size = 120
	l.outline_size = 40
	l.pixel_size = .012
	l.modulate = Color("8eff9a")
	l.outline_modulate = Color("21143d")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position.y = 4.6
	n.add_child(l)
	var zone := MeshInstance3D.new()
	zone.mesh = CylinderMesh.new()
	zone.mesh.top_radius = 5.0
	zone.mesh.bottom_radius = 5.0
	zone.mesh.height = .04
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(.4, 1, .5, .3)
	zone.material_override = m
	zone.position.y = .05
	n.add_child(zone)
	add_child(n)
	return n


func _process(dt: float) -> void:
	if arena.key == "": return
	var frac := Engine.get_physics_interpolation_fraction()
	banner[1] = maxf(0.0, banner[1] - dt)
	if Fx.off: return
	if truck:
		truck.position = truck_pos(clock) + Vector3.UP * maxf(0.0, water - .8)
		var ahead := truck_pos(clock + .1) - truck_pos(clock)
		truck.rotation.y = atan2(-ahead.x, -ahead.z)
		truck.scale.y = 1.0 + .03 * sin(clock * 20.0)
	for c: Car in cars.values():
		if c.look and c.look.car:
			c.look.visible = not c.has(Car.OUT) or c.has(Car.GHOST)
			if clip_time < 0.0: c.look.update(c.prev_pos.lerp(c.position, frac), c.yaw, _steer.get(c.id, 0.0), dt)
	for t: Thing in things.values(): t.present(dt, frac)
	for l: Dictionary in links:
		if l.has("node") and cars.has(l.a) and cars.has(l.b):
			var a: Vector3 = cars[l.a].look.position + Vector3.UP
			var b: Vector3 = cars[l.b].look.position + Vector3.UP
			var d := b - a
			if d.length() > .01:
				var side := d.cross(Vector3.UP).normalized() if absf(d.normalized().y) < .99 else Vector3.RIGHT
				l.node.transform = Transform3D(Basis(side, d, side.cross(d).normalized()), (a + b) * .5)
	var most := 0
	for c: Car in cars.values(): most = maxi(most, c.parts.size())
	Fx.intensity = 0.0 if phase in ["wheel", "results"] else clampf(1.0 + most / 12.0, 1.0, 2.0)
	_record(dt)


func _record(dt: float) -> void:
	if clip_time >= 0.0:
		_play_clip(dt)
		return
	_tape_t += dt
	if _tape.is_empty() or _tape_t - _tape[-1][0] > .032:
		var f := {}
		for c: Car in cars.values():
			if c.look: f[c.id] = [c.look.position, c.look.rotation.y]
		_tape.append([_tape_t, f])
		while _tape[0][0] < _tape_t - 3.2: _tape.pop_front()
	if _clip_due > 0.0 and _tape_t > _clip_due:
		_clip_due = -1.0
		_clip = _tape.filter(func(x: Array) -> bool: return x[0] > best_hit.t - 1.4)


var _clip_hit := false
func _play_clip(dt: float) -> void:
	var start: float = _clip[0][0]
	var moment: float = best_hit.t - start
	var near := absf(clip_time - moment) < .5
	clip_time += dt * (.18 if near else .5)
	if not _clip_hit and clip_time >= moment:
		_clip_hit = true
		Fx.word(best_hit.word, best_hit.pos + Vector3.UP * 1.8, Color("ff5d5d"), 2.0, 2.0)
		Fx.stars(best_hit.pos, 22)
		Fx.play("bonk2", Vector3.INF, .5)
		for k in ["a", "v"]:
			var c: Car = cars.get(best_hit[k])
			if c and c.look: c.look._panic = 2.0
	if clip_time > _clip[-1][0] - start + .2:
		clip_time = 0.0
		_clip_hit = false
	var i := 0
	while i < _clip.size() - 2 and _clip[i + 1][0] - start < clip_time: i += 1
	var k := clampf(inverse_lerp(_clip[i][0], _clip[i + 1][0], clip_time + start), 0, 1)
	for id: int in _clip[i][1]:
		var c: Car = cars.get(id)
		if c and c.look and _clip[i + 1][1].has(id):
			c.look.error = Vector3.ZERO
			c.look.yaw_error = 0.0
			c.look.update(_clip[i][1][id][0].lerp(_clip[i + 1][1][id][0], k) + Vector3.UP * c.radius, lerp_angle(_clip[i][1][id][1], _clip[i + 1][1][id][1], k), 0.0, dt * .3)
