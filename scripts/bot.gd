class_name Bot
extends RefCounted
## Produces the same inputs a player would. Skill 0 Sleepy, 1 Cheeky, 2 Menace.

const SKILLS := ["Sleepy", "Cheeky", "Menace"]
var skill := 1
var _goal := Vector3.ZERO
var _prey: Car = null
var _t := 0.0
var _stuck := 0.0
var _back := 0.0
var _charge := 0.0
var _brace_hold := 0.0
var _use := -1
var _last_pos := Vector3.ZERO
var _last_dt := 0.0
var _avoid := 0.0
var _phase := randf() * 9.0


func _init(s := 1) -> void:
	skill = s


func think(g: Game, c: Car, dt: float) -> Array:
	_t -= dt
	if _t <= 0.0:
		_t = [.35, .2, .1][skill] * randf_range(.8, 1.2)
		_decide(g, c)
	if c.bubble_t > 0.0:
		return [randf_range(-1, 1), randf_range(-1, 1), Car.DASH if fmod(g.clock, .4 - skill * .1) < .1 else 0]
	var btn := 0
	var to := _goal - c.position
	to.y = 0
	var dist := to.length()
	var aim := atan2(-to.x, -to.z)
	var diff := wrapf(aim - c.yaw, -PI, PI) + _avoid
	var steer := clampf(-diff * 2.2, -1, 1)
	var gas := 1.0 if absf(diff) < 1.9 else .35
	if g.mods.backwards and _prey and skill > 0 and dist < 9.0 and absf(diff) > 2.0:
		gas = -1.0   # tail-first is worth double
		steer = clampf(wrapf(diff + PI, -PI, PI) * 2.0, -1, 1)
	# stuck against something: back off and turn
	_last_dt += dt
	if _last_dt > .5:
		_stuck = _stuck + .5 if c.position.distance_to(_last_pos) < .6 and not g.frozen() else 0.0
		_last_pos = c.position
		_last_dt = 0.0
		if _stuck >= 1.0:
			_back = randf_range(.5, .9)
			_stuck = 0.0
			_phase = randf() * 9.0
	if _back > 0.0:
		_back -= dt
		return [-1.0, 1.0 if _phase > 4.5 else -1.0, 0]
	# dash when lined up
	if _prey and dist < 15.0 and dist > 3.0 and absf(diff) < .35 and c.dash_cd <= 0.0 and _charge <= 0.0 and randf() < [.01, .05, .12][skill]:
		_charge = randf_range(.25, .7)
	if _charge > 0.0:
		_charge -= dt
		if _charge > 0.0 and not _danger(g, c, c.forward() * 6.0): btn |= Car.DASH
	if _brace_hold > 0.0:
		_brace_hold -= dt
		btn |= Car.BRACE
	if _use >= 0:
		btn |= Car.USE1 << _use
		_use = -1
	if randf() < .0012: btn |= Car.HORN
	return [gas, steer, btn]


func _danger(g: Game, c: Car, ahead: Vector3) -> bool:
	return not c.has(Car.GHOST) and g.arena.state_at(c.position + ahead) != Arena.OK


func _decide(g: Game, c: Car) -> void:
	_prey = null
	if c.has(Car.GHOST):
		var v := g.nearest(c, 99.0)
		_goal = v.position if v else Vector3.ZERO
		return
	var foes := g.active_cars().filter(func(o: Car) -> bool: return o != c and g.enemies(c, o))
	var best := -INF
	for o: Car in foes:
		var s := -c.position.distance_to(o.position) + o.parts.size() * .8 - (12.0 if o.protect_t > .5 else 0.0) + sin(_phase + o.id * 2.0) * 4.0
		if s > best:
			best = s
			_prey = o
	var want: Variant = null
	match g.mode:
		"crop":
			var value := 0
			for p: Array in c.parts: value += g.rules.part_value(p)
			if value > 16 + skill * 7 + int(8.0 * sin(_phase)) or (g.phase_t < 15.0 and value > 0): want = g.truck_pos(g.clock + .4)
		"ball":
			for t: Thing in g.things.values():
				if t.kind == "ball":
					var goal := Vector3(0, 0, (g.arena.half if c.team == 0 else -g.arena.half))
					var push := (goal - t.position).normalized()
					push.y = 0
					var behind := t.position - push * (t.radius + c.radius + 1.0)
					var side := c.position - t.position
					# get behind the ball first, then drive through it
					want = t.position + push * 3.0 if side.normalized().dot(-push) > .55 else behind + Vector3(-push.z, 0, push.x) * 3.0 * signf(side.dot(Vector3(-push.z, 0, push.x)) + .01)
		"goose":
			if not c.has(Car.HOT):
				for o: Car in foes:
					if o.has(Car.HOT) and o.position.distance_to(c.position) < 13.0:
						want = c.position + (c.position - o.position).normalized() * 8.0
						want = want.limit_length(g.arena.half * .8)
						if c.position.length() > g.arena.half * .7: want = c.position.rotated(Vector3.UP, .6) * .85
		"last":
			if randf() < .6: want = null
	# nearby goodies beat fighting
	if want == null:
		var near := 11.0 if c.parts.size() < 8 else 6.0
		for t: Thing in g.things.values():
			var d := t.position.distance_to(c.position)
			if (t.kind == "gift" and c.abilities.size() < 3 or t.kind == "junk" and g.mode == "crop") and d < near and not _danger(g, c, t.position - c.position):
				near = d
				want = t.position
	if want != null: _prey = null
	if want == null and _prey: want = _prey.position + _prey.vel * clampf(c.position.distance_to(_prey.position) / 22.0, 0.0, .5) * skill * .5
	_goal = want if want != null else Vector3(sin(_phase + g.clock * .3), 0, cos(_phase + g.clock * .3)) * 9.0
	_steer_round(g, c)
	_react(g, c, foes)
	_abilities(g, c, foes)


## Look ahead for holes and blocks, and bend the path if there is one.
func _steer_round(g: Game, c: Car) -> void:
	_avoid = 0.0
	if c.has(Car.GHOST): return
	var f := c.forward()
	var look := clampf(c.vel.length() * .45, 3.0, 9.0)
	if _blocked(g, c, f * look) or _blocked(g, c, f * look * .5):
		for a: float in [.5, -.5, 1.0, -1.0, 1.6, -1.6, 2.4, -2.4]:
			if not _blocked(g, c, f.rotated(Vector3.UP, a) * look) and not _blocked(g, c, f.rotated(Vector3.UP, a) * look * .5):
				_goal = c.position + f.rotated(Vector3.UP, a) * 8.0
				_prey = null
				_charge = 0.0
				return
	if _danger(g, c, Vector3.ZERO):   # standing on something about to open
		var best := INF
		for i in Arena.N * Arena.N:
			if g.arena.tiles[i] == Arena.OK:
				var d := g.arena.tile_pos(i).distance_to(c.position + c.vel * .3)
				if d < best:
					best = d
					_goal = g.arena.tile_pos(i)
		_prey = null


func _blocked(g: Game, c: Car, ahead: Vector3) -> bool:
	if skill == 0 and randf() < .25: return false
	if _danger(g, c, ahead): return true
	var p := c.position + ahead
	for f: Dictionary in g.arena.features:
		if f.t in ["block", "syrup"] and Vector2(p.x - f.p.x, p.z - f.p.z).length() < f.r + c.radius * .8: return true
	return false


func _react(g: Game, c: Car, foes: Array) -> void:
	if c.brace_cd > 0.0 or skill == 0: return
	for o: Car in foes:
		var d := c.position - o.position
		var closing := o.vel.dot(d.normalized())
		if closing > 15.0 and d.length() < 2.4 + closing * .14 and randf() < [0.0, .22, .5][skill]: _brace_hold = .1


func _abilities(g: Game, c: Car, foes: Array) -> void:
	if c.abilities.is_empty() or randf() > [.1, .3, .55][skill]: return
	var i := randi() % c.abilities.size()
	if c.ability_cd[i] > 0.0: return
	var key: String = c.abilities[i][0]
	var near := g.nearest(c, Content.ABILITIES[key].range)
	var lined := false
	if near:
		var d := near.position + near.vel * .25 - c.position
		lined = Vector3(d.x, 0, d.z).normalized().dot(c.forward()) > .93
	var ok := false
	match key:
		"glove", "plunger", "bubble", "blower": ok = lined
		"trombone", "goose", "magnet", "decoy": ok = near != null
		"pogo": ok = near != null and (near.dash_t > 0.0 or lined)
		"jam": ok = foes.any(func(o: Car) -> bool: return (o.position - c.position).dot(c.forward()) < -2.0 and o.position.distance_to(c.position) < 9.0)
		"rocket": ok = lined and not _danger(g, c, c.forward() * 10.0)
		"swap": ok = near != null and g.rank_value(c) < g.rank_value(near) and randf() < .3
	if ok: _use = i
