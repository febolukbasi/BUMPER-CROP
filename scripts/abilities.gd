class_name Abilities
## Host-side behaviour of the twelve abilities. Names, charges, cooldowns and warnings live in content.gd.
## Each ability is one function: fire_<key>(game, car, combo).


static func use(g: Game, c: Car, slot: int) -> void:
	if slot >= c.abilities.size() or c.ability_cd[slot] > 0.0 or c.stun_t > 0.0 or c.bubble_t > 0.0 or c.has(Car.GHOST):
		return
	var key: String = c.abilities[slot][0]
	if key == "plunger" and g.release(c):
		return
	var def: Dictionary = Content.ABILITIES[key]
	var combo := false
	if Content.COMBOS.has(key):
		combo = c.abilities.any(func(a: Array) -> bool: return a[0] == Content.COMBOS[key][0])
	c.ability_cd[slot] = def.cd + def.wind
	c.abilities[slot][1] -= 1
	c.awards["used"] = c.awards.get("used", 0) + 1
	g.ev("wind", [c.id, slot, key, combo])
	g.later(def.wind, _fire.bind(g, c, key, combo))
	if c.abilities[slot][1] <= 0:
		g.later(def.wind + .05, _spent.bind(g, c, c.abilities[slot]))


static func _spent(g: Game, c: Car, entry: Array) -> void:
	# The slot may have moved, or the part may have been stolen, since it was used.
	for i in c.abilities.size():
		if is_same(c.abilities[i], entry):
			c.abilities.remove_at(i)
			c.ability_cd.remove_at(i)
			c.ability_cd.append(0.0)
			g.send_parts(c)
			return


static func _fire(g: Game, c: Car, key: String, combo: bool) -> void:
	if c.has(Car.GHOST) or (c.stun_t > 0.0 and key != "pogo") or c.bubble_t > 0.0:
		return   # knocked silly during the warning: that's the counter
	g.ev("fire", [c.id, key, combo])
	match key:
		"glove": _shoot(g, c, "fist", 34.0, {"combo": combo}, 16.0 if combo else 0.0, 1.0 if combo else .26)
		"plunger": _shoot(g, c, "cup", 34.0, {}, 0.0, .42)
		"bubble": _shoot(g, c, "bubble", 32.0 if combo else 17.0, {"combo": combo}, 18.0 if combo else 0.0, .9)
		"magnet": _magnet(g, c)
		"pogo":
			c.vel.y = 15.0 * sqrt(maxf(.5, g.mods.gravity))
		"blower": _blower(g, c, combo)
		"jam": g.jam_trails.append([c.id, 2.6, 0.0])
		"swap": _swap(g, c)
		"trombone": _trombone(g, c)
		"rocket": c.rocket_t = 1.15
		"decoy":
			g.spawn("decoy", c.position - c.forward() * 2.4, Vector3.ZERO, {"design": c.design, "yaw": c.yaw, "owner": c.id})
			c.vel += c.forward() * 6.0
		"goose":
			g.spawn("goose", c.position - c.forward() * 2.6 + Vector3.UP, -c.forward() * 8.0 + Vector3.UP * 6.0, {"owner": c.id})


static func _shoot(g: Game, c: Car, kind: String, speed: float, data: Dictionary, homing: float, life: float) -> void:
	data.owner = c.id
	data.life = life
	if homing > 0.0:
		var t := g.nearest(c, homing)
		if t: data.target = t.id
	var f := c.forward()
	g.spawn(kind, c.position + f * (c.radius + .8), f * (speed + maxf(0.0, c.vel.dot(f)) * .6), data)


## Called by the game when a projectile touches a car.
static func projectile_hit(g: Game, t: Thing, c: Car) -> void:
	var owner: Car = g.cars.get(t.data.owner)
	var dir := Vector3(t.vel.x, 0, t.vel.z).normalized()
	if c.brace_t > 0.0 and owner:
		g.ev("word", ["NOPE!", c.position + Vector3.UP * 2.5, "7fd6ff", 1.0, "boing"])
		c.awards["nope"] = c.awards.get("nope", 0) + 1
		t.vel = -t.vel
		t.data.owner = c.id
		t.data.target = owner.id
		t.age = 0.0
		t.life = .6
		return
	match t.kind:
		"fist":
			if owner: g.hit(owner, c, 17.0, dir, "POW!")
		"cup":
			if owner: g.grab(owner, c)
		"bubble":
			if c.protect_t > 0.0: return
			c.bubble_t = 3.6
			c.vel = dir * (27.0 if t.data.combo else 5.0) + Vector3.UP * (9.0 if t.data.combo else 4.0)
			g.ev("word", ["BLOOP!", c.position + Vector3.UP * 2.5, "7fd6ff", 1.0, "bubble"])
	t.life = .001


static func _magnet(g: Game, c: Car) -> void:
	g.magnets.append([c.id, 1.6])
	var near := g.active_cars().filter(func(o: Car) -> bool: return o != c and g.enemies(c, o) and o.brace_t <= 0.0 and o.position.distance_to(c.position) < 14.0)
	near.sort_custom(func(a: Car, b: Car) -> bool: return a.position.distance_squared_to(c.position) < b.position.distance_squared_to(c.position))
	if near.size() >= 2:
		g.link(near[0], near[1], "stick", 1.5)


static func _blower(g: Game, c: Car, combo: bool) -> void:
	var f := c.forward()
	var all: Array = g.active_cars().filter(func(o: Car) -> bool: return o != c and o.brace_t <= 0.0) + g.things.values()
	for b: Body in all:
		var to := b.position - c.position
		var d := to.length()
		if d > 10.0 or d < .01 or Vector3(to.x, 0, to.z).normalized().dot(f) < .55:
			continue
		b.vel += (f * 1.0 + Vector3.UP * .25) * (26.0 * (1.1 - d / 10.0)) / clampf(b.mass, .6, 2.2)
		if b is Car:
			b.last_attacker = c.id
			b.last_attack_time = g.clock
	c.vel -= f * 4.0
	if combo:
		for i in 7:
			var a := f.rotated(Vector3.UP, (i - 3) * .17)
			g.spawn("glob", c.position + f * 1.8 + Vector3.UP * .5, a * randf_range(9.0, 20.0) + Vector3.UP * randf_range(4.0, 8.0), {"owner": c.id})


static func _swap(g: Game, c: Car) -> void:
	var best: Car = null
	for o: Car in g.active_cars():
		if o != c and g.enemies(c, o) and o.bubble_t <= 0.0 and (not best or g.rank_value(o) > g.rank_value(best)):
			best = o
	if not best:
		return
	if best.brace_t > 0.0:
		g.ev("word", ["NO THANKS!", best.position + Vector3.UP * 2.5, "b45cff", 1.0, "boing"])
		return
	var p := c.position
	var v := c.vel
	g.ev("swap", [c.id, best.id, c.position, best.position])
	c.teleport(best.position + Vector3.UP * .1)
	c.vel = best.vel
	best.teleport(p + Vector3.UP * .1)
	best.vel = v
	best.protect_t = maxf(best.protect_t, .5)


static func _trombone(g: Game, c: Car) -> void:
	for o: Car in g.active_cars():
		var to := o.position - c.position
		if o == c or to.length() > 9.0:
			continue
		if o.brace_t > 0.0 or not g.enemies(c, o):
			continue
		o.vel += Vector3(to.x, 0, to.z).normalized() * 11.0 + Vector3.UP * 5.0
		o.scramble_t = 4.0
		o.last_attacker = c.id
		o.last_attack_time = g.clock
