class_name Thing
extends Body
## Every loose object: pickups, ball, ducks, geese, projectiles, jam. The host simulates, clients only show.

## r radius, m mass, b bounce, life seconds (0 = forever), still = never moves, fly = ignores gravity
const KINDS := {
	"junk": {"r": .42, "m": .1, "b": .45, "life": 30.0},
	"gift": {"r": .7, "m": .3, "b": .5, "life": 0.0},
	"ball": {"r": 1.6, "m": .55, "b": .75, "life": 0.0},
	"beachball": {"r": 3.0, "m": .5, "b": .8, "life": 20.0},
	"duck": {"r": .5, "m": .18, "b": .6, "life": 16.0},
	"goose": {"r": .6, "m": .8, "b": .2, "life": 14.0},
	"bomb": {"r": .6, "m": .35, "b": .4, "life": 3.4},
	"toast": {"r": .7, "m": .3, "b": .5, "life": 6.0},
	"decoy": {"r": 1.0, "m": .6, "b": .3, "life": 14.0},
	"marcher": {"r": 1.2, "m": 6.0, "b": .0, "life": 12.0},
	"jam": {"r": 1.15, "m": 1.0, "b": 0.0, "life": 9.0, "still": true},
	"glob": {"r": .4, "m": .2, "b": 0.0, "life": 2.0},
	"fist": {"r": .65, "m": 1.0, "b": 0.0, "life": .26, "fly": true},
	"cup": {"r": .5, "m": 1.0, "b": 0.0, "life": .42, "fly": true},
	"bubble": {"r": 1.1, "m": 1.0, "b": 1.0, "life": .9, "fly": true},
}
const LOOKS := {
	"gift": [["box", "b45cff", Vector3.ZERO, Vector3(1.2, 1.1, 1.2), Vector3.ZERO, .35], ["box", "ffd21f", Vector3.ZERO, Vector3(.28, 1.14, 1.24), Vector3.ZERO, .2], ["box", "ffd21f", Vector3.ZERO, Vector3(1.24, 1.14, .28), Vector3.ZERO, .2], ["ring", "ffd21f", Vector3(.22, .66, 0), Vector3(.5, .16, .34), Vector3(70, 0, 30)], ["ring", "ffd21f", Vector3(-.22, .66, 0), Vector3(.5, .16, .34), Vector3(70, 0, -30)]],
	"ball": [["ball", "ffffff", Vector3.ZERO, Vector3(2, 2, 2)], ["ball", "3a3550", Vector3(0, .82, 0), Vector3(.9, .5, .9)], ["ball", "3a3550", Vector3(0, -.82, 0), Vector3(.9, .5, .9)], ["ball", "3a3550", Vector3(.82, 0, 0), Vector3(.5, .9, .9)], ["ball", "3a3550", Vector3(-.82, 0, 0), Vector3(.5, .9, .9)], ["ball", "3a3550", Vector3(0, 0, .82), Vector3(.9, .9, .5)], ["ball", "3a3550", Vector3(0, 0, -.82), Vector3(.9, .9, .5)]],
	"beachball": [["ball", "ffffff", Vector3.ZERO, Vector3(2, 2, 2)], ["ball", "ff3b54", Vector3(.07, 0, 0), Vector3(1.9, 1.9, 1.2)], ["ball", "2f8cff", Vector3(0, 0, .07), Vector3(1.2, 1.9, 1.9)], ["ball", "ffd21f", Vector3(0, .9, 0), Vector3(.7, .3, .7)], ["ball", "ffd21f", Vector3(0, -.9, 0), Vector3(.7, .3, .7)]],
	"duck": [["ball", "ffd21f", Vector3(0, -.1, .05), Vector3(.85, .65, 1.0)], ["ball", "ffd21f", Vector3(0, .35, -.25), Vector3(.55, .5, .5)], ["ball", "ff8a1f", Vector3(0, .3, -.52), Vector3(.3, .1, .22)], ["ball", "221a33", Vector3(.14, .44, -.45), Vector3(.1, .12, .07)], ["ball", "221a33", Vector3(-.14, .44, -.45), Vector3(.1, .12, .07)]],
	"goose": [["ball", "ffffff", Vector3(0, .1, .1), Vector3(.95, .8, 1.3)], ["cone", "ffffff", Vector3(0, .25, .75), Vector3(.5, .5, .35), Vector3(60, 0, 0)], ["cyl", "ffffff", Vector3(0, .7, -.42), Vector3(.26, 1.0, .26), Vector3(-8, 0, 0)], ["ball", "ffffff", Vector3(0, 1.25, -.52), Vector3(.46, .42, .5)], ["cone", "ff8a1f", Vector3(0, 1.2, -.86), Vector3(.24, .38, .2), Vector3(-90, 0, 0), .3], ["ball", "221a33", Vector3(.17, 1.33, -.68), Vector3(.1, .12, .08)], ["ball", "221a33", Vector3(-.17, 1.33, -.68), Vector3(.1, .12, .08)], ["box", "221a33", Vector3(.15, 1.44, -.68), Vector3(.18, .05, .06), Vector3(0, 0, 25)], ["box", "221a33", Vector3(-.15, 1.44, -.68), Vector3(.18, .05, .06), Vector3(0, 0, -25)], ["cyl", "ff8a1f", Vector3(.2, -.42, 0), Vector3(.1, .4, .1)], ["cyl", "ff8a1f", Vector3(-.2, -.42, 0), Vector3(.1, .4, .1)]],
	"bomb": [["ball", "3a3550", Vector3.ZERO, Vector3(1.2, 1.2, 1.2)], ["cyl", "8a90ab", Vector3(0, .6, 0), Vector3(.35, .2, .35)], ["cyl", "ffffff", Vector3(.08, .78, 0), Vector3(.09, .35, .09), Vector3(0, 0, -25)], ["ball", "*ffb52e", Vector3(.16, .96, 0), Vector3(.24, .24, .24)], ["ball", "ffffff", Vector3(.2, .1, -.5), Vector3(.28, .34, .2)], ["ball", "ffffff", Vector3(-.2, .1, -.5), Vector3(.28, .34, .2)], ["ball", "221a33", Vector3(.18, .08, -.6), Vector3(.12, .15, .08)], ["ball", "221a33", Vector3(-.18, .08, -.6), Vector3(.12, .15, .08)]],
	"toast": [["box", "d9903d", Vector3.ZERO, Vector3(1.4, 1.3, .35), Vector3.ZERO, .5], ["box", "ffe0a0", Vector3.ZERO, Vector3(1.1, 1.0, .42), Vector3.ZERO, .4], ["ball", "221a33", Vector3(.2, .12, -.2), Vector3(.14, .2, .08)], ["ball", "221a33", Vector3(-.2, .12, -.2), Vector3(.14, .2, .08)]],
	"marcher": [["ball", "ff5d8f", Vector3(0, .1, 0), Vector3(1.9, 1.7, 2.4)], ["ball", "ff5d8f", Vector3(0, .7, -1.2), Vector3(1.3, 1.2, 1.1)], ["ball", "ff9ac0", Vector3(.75, .75, -1.0), Vector3(.25, 1.0, .9)], ["ball", "ff9ac0", Vector3(-.75, .75, -1.0), Vector3(.25, 1.0, .9)], ["cyl", "ff5d8f", Vector3(0, .3, -1.85), Vector3(.3, 1.0, .3), Vector3(25, 0, 0)], ["ball", "221a33", Vector3(.3, .95, -1.65), Vector3(.16, .2, .1)], ["ball", "221a33", Vector3(-.3, .95, -1.65), Vector3(.16, .2, .1)], ["cone", "ffd21f", Vector3(0, 1.6, -1.1), Vector3(.7, .9, .7)], ["cyl", "ff5d8f", Vector3(.5, -.8, -.6), Vector3(.5, .8, .5)], ["cyl", "ff5d8f", Vector3(-.5, -.8, -.6), Vector3(.5, .8, .5)], ["cyl", "ff5d8f", Vector3(.5, -.8, .7), Vector3(.5, .8, .5)], ["cyl", "ff5d8f", Vector3(-.5, -.8, .7), Vector3(.5, .8, .5)], ["box", "2f8cff", Vector3(0, .85, .1), Vector3(1.2, .3, 1.2)]],
	"jam": [["ball", "d1265f", Vector3.ZERO, Vector3(2.3, .16, 2.2)], ["ball", "ff6a98", Vector3(.3, .05, -.2), Vector3(.7, .1, .4)]],
	"glob": [["ball", "d1265f", Vector3.ZERO, Vector3(.8, .7, .9)]],
	"fist": [["ball", "ff3b54", Vector3(0, 0, -.2), Vector3(1.4, 1.3, 1.4)], ["ball", "ff3b54", Vector3(.55, .1, 0), Vector3(.5, .5, .8)], ["cyl", "ffffff", Vector3(0, 0, .55), Vector3(.95, .35, .95), Vector3(90, 0, 0)], ["ring", "b9c0d6", Vector3(0, 0, .95), Vector3(.7, .15, .7), Vector3(90, 0, 0)], ["ring", "b9c0d6", Vector3(0, 0, 1.35), Vector3(.7, .15, .7), Vector3(90, 0, 0)], ["ring", "b9c0d6", Vector3(0, 0, 1.75), Vector3(.7, .15, .7), Vector3(90, 0, 0)], ["ring", "b9c0d6", Vector3(0, 0, 2.15), Vector3(.7, .15, .7), Vector3(90, 0, 0)]],
	"cup": [["cone", "e0453d", Vector3(0, 0, -.3), Vector3(1.1, .7, 1.1), Vector3(90, 0, 0), .45], ["cyl", "e0b27a", Vector3(0, 0, .7), Vector3(.2, 1.6, .2), Vector3(90, 0, 0)]],
}

var id := 0
var kind := ""
var data := {}        # junk: type/col or ability; projectiles: owner, target, combo
var yaw := 0.0
var life := 0.0
var age := 0.0
var scale_ := 1.0
var node: Node3D
var show_pos := Vector3.ZERO
var show_yaw := 0.0
var _sent := Vector3.INF
var _think := 0.0
var target := -1
var touched := {}     # car id -> time, stops double hits


func setup(g: Game, tid: int, k: String, p: Vector3, v: Vector3, d: Dictionary) -> void:
	game = g
	id = tid
	kind = k
	data = d
	var def: Dictionary = KINDS[k]
	scale_ = d.get("scale", 1.0)
	radius = def.r * scale_
	_shape.radius = radius
	mass = def.m
	floor_bounce = def.b
	wall_bounce = maxf(.3, def.b)
	life = d.get("life", def.life)
	yaw = d.get("yaw", atan2(-v.x, -v.z) if v.length() > .1 else 0.0)
	teleport(p)
	vel = v
	show_pos = p
	show_yaw = yaw
	if not Fx.off:
		node = _make_look()
		game.add_child(node)
		node.position = p


func _make_look() -> Node3D:
	if kind == "junk":
		if data.has("ability"):
			return Toy.node(Content.ABILITIES[data.ability].m)
		return Toy.node(Content.PARTS[data.type].m, {"A": Save.color(data.col)})
	if kind == "decoy":
		var d: Dictionary = data.design
		return Toy.node(Content.CART.body[d.body].m + Content.CART.bumper[d.bumper].m, {"A": Color("c9995e"), "B": Color("efe0b8")})
	if kind == "bubble":
		var m := MeshInstance3D.new()
		m.mesh = SphereMesh.new()
		m.scale = Vector3.ONE * 2.4
		m.material_override = CarLook._bubble_mat
		return m
	return Toy.node(LOOKS[kind])


func moved() -> bool:
	if position.distance_squared_to(_sent) < .0009:
		return false
	_sent = position
	return true


## Host only. Returns false when the thing is finished.
func step(dt: float) -> bool:
	var def: Dictionary = KINDS[kind]
	age += dt
	prev_pos = position
	if life > 0.0 and age > life:
		return false
	if def.get("still", false):
		return true
	match kind:
		"goose": _goose(dt)
		"marcher":
			vel.x = data.dir.x * 7.0
			vel.z = data.dir.z * 7.0
			if grounded: vel.y = 4.0
		"fist", "bubble":
			var t: Car = game.cars.get(data.get("target", -1))
			if t:
				var want := (t.position - position).normalized()
				vel = vel.lerp(want * vel.length(), 1.0 - exp(-7.0 * dt))
				yaw = atan2(-vel.x, -vel.z)
	if not def.get("fly", false):
		vel.y -= 30.0 * game.mods.gravity * (.4 if kind in ["beachball", "ball"] else 1.0) * dt
		if grounded and kind != "marcher":
			var drag := exp(-(.5 if kind in ["ball", "beachball"] else 2.2) * dt)
			vel.x *= drag
			vel.z *= drag
		if kind != "marcher": game.arena.affect(self, dt)
	vel = vel.limit_length(45.0)
	glide(dt)
	if kind in ["duck", "ball", "beachball"] and Vector2(vel.x, vel.z).length() > 1.0:
		yaw = lerp_angle(yaw, atan2(-vel.x, -vel.z), 1.0 - exp(-5.0 * dt))
	return position.y > -14.0


## Nobody controls the goose.
func _goose(dt: float) -> void:
	_think -= dt
	if _think <= 0.0:
		_think = randf_range(.5, 1.6)
		var live := game.active_cars()
		target = live.pick_random().id if not live.is_empty() and randf() < .8 else -1
		if randf() < .35: game.ev("sound", ["goose", position, randf_range(.85, 1.2)])
		if target < 0: yaw = randf() * TAU
	var t: Car = game.cars.get(target)
	if t:
		yaw = lerp_angle(yaw, atan2(position.x - t.position.x, position.z - t.position.z), 1.0 - exp(-6.0 * dt))
	var f := Vector3(-sin(yaw), 0, -cos(yaw)) * 12.5
	# Geese respect holes, if nothing else.
	if game.arena.hole_at(position + f * .25): f = -f
	vel.x = move_toward(vel.x, f.x, 50.0 * dt)
	vel.z = move_toward(vel.z, f.z, 50.0 * dt)
	if grounded: vel.y = 4.0


func present(dt: float, frac: float) -> void:
	if not node:
		return
	if Net.host:
		show_pos = prev_pos.lerp(position, frac)
		show_yaw = yaw
	else:
		var k := 1.0 - exp(-16.0 * dt)
		show_pos = show_pos.lerp(position, k)
		show_yaw = lerp_angle(show_yaw, yaw, k)
	age += 0.0 if Net.host else dt
	node.position = show_pos
	var s := scale_
	match kind:
		"junk":
			node.rotation.y += dt * 2.2
			node.position.y += .2 + .12 * sin(age * 4.0)
			if life - age < 4.0: s *= .75 + .25 * signf(sin(age * 14.0))
		"gift":
			node.rotation.y = sin(age * 2.0) * .4
			node.position.y += absf(sin(age * 4.0)) * .45
			s *= 1.0 + .08 * sin(age * 8.0)
		"ball", "beachball":
			s = radius
			node.rotate(Vector3(1, 0, 0).rotated(Vector3.UP, show_yaw), -vel.length() / maxf(radius, .1) * dt if Net.host else -6.0 * dt * clampf((position - show_pos).length(), 0, 1))
		"goose", "marcher":
			node.rotation = Vector3(0, show_yaw, sin(age * 16.0) * .14)
		"bomb":
			s *= 1.0 + .18 * absf(sin(age * age * 3.0))
		"jam":
			s *= minf(1.0, age * 4.0) * clampf((life - age) * 2.0, 0.0, 1.0)
		"toast":
			node.rotation = Vector3(age * 5.0, show_yaw, 0)
		"bubble":
			s = 2.4
		"decoy":
			node.position.y -= radius
			node.rotation.y = show_yaw
			node.rotation.z = sin(age * 3.0) * .05
		_:
			node.rotation.y = show_yaw
	node.scale = Vector3.ONE * maxf(.01, s)


func remove() -> void:
	if node: node.queue_free()
	queue_free()
