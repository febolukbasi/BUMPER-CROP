class_name Arena
extends Node3D
## Builds an arena from a name and a seed (same seed = same layout on every machine), and applies its
## forces to bodies. affect() is replayed by predicting clients, so it only reads synced game state.

const N := 10   # floor tiles per side
const OK := 0
const WARN := 1
const OPEN := 2
const GONE := 3

var game: Game
var key := ""
var half := 21.0
var cell := 4.2
var tiles := PackedByteArray()
var features: Array[Dictionary] = []
var gift_spots: Array[Vector3] = []
var spawn_r := 13.0
var prop := Vector3.ZERO        # toaster position
var _mm := MultiMesh.new()
var _tile_y := PackedFloat32Array()
var _colors: Array[Color] = []
var _bulbs: MultiMesh
var _water: MeshInstance3D
var _warn_mat: ShaderMaterial
var _clock := 0.0
var _taken: Array[Vector3] = []


func build(g: Game, arena: String, seed_: int, mode: String) -> void:
	game = g
	key = arena
	var d: Dictionary = Content.ARENAS[key]
	half = d.half
	cell = half * 2.0 / N
	spawn_r = half * .62
	tiles.resize(N * N)
	_tile_y.resize(N * N)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	_box(Vector3(0, -1, 0), Vector3(half * 2 + 4, 2, half * 2 + 4), 0.0, Body.FLOOR_LAYER)
	for i in 8:
		var a := i * PI / 4
		var out := half + 2.0 if i % 2 == 0 else half * 1.414 + 2.0 - 3.6
		_box(Vector3(sin(a) * out, 8, cos(a) * out), Vector3(half * 2 + 4 if i % 2 == 0 else 14.0, 24, 4), a, Body.WALL_LAYER)
	_layout(rng, mode)
	if not Fx.off:
		_decorate(d, rng)


func _box(pos: Vector3, size: Vector3, yaw: float, layer: int, pitch := 0.0) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = layer
	b.collision_mask = 0
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = size
	b.add_child(c)
	b.position = pos
	b.rotation = Vector3(pitch, yaw, 0)
	add_child(b)


# ---------------------------------------------------------------- layout

func _free_spot(rng: RandomNumberGenerator, gap: float, inner := 5.0) -> Vector3:
	var best := Vector3.ZERO
	for i in 40:
		var p := Vector3(rng.randf_range(-.8, .8) * half, 0, rng.randf_range(-.8, .8) * half)
		best = p
		if p.length() > inner and absf(p.x) + absf(p.z) < half * 1.35 and _taken.all(func(q: Vector3) -> bool: return q.distance_to(p) > gap and q.distance_to(-p) > gap) and p.distance_to(-p) > gap:
			break
	_taken.append(best)
	_taken.append(-best)
	return best


## Everything is placed in mirrored pairs so no side of the arena is luckier.
func _pair(rng: RandomNumberGenerator, type: String, r: float, extra := {}) -> void:
	var p := _free_spot(rng, r + 4.0)
	var yaw := rng.randf() * TAU
	for s: float in [1.0, -1.0]:
		_add(type, p * s, r, {"yaw": yaw + (0.0 if s > 0 else PI)}.merged(extra))


func _add(type: String, p: Vector3, r: float, extra := {}) -> void:
	var f := {"t": type, "p": p, "r": r, "yaw": 0.0, "pop": 0.0}.merged(extra, true)
	match type:
		"bumper":
			_cyl(p, r, 2.0)
		"ramp":
			_box(p + Vector3(0, .35, 0), Vector3(r * 1.7, .5, r * 2.2), f.yaw, Body.WALL_LAYER, .3)
		"block":
			_box(p + Vector3(0, 1, 0), Vector3(r * 2, 2, r * 1.1), f.yaw, Body.WALL_LAYER)
	features.append(f)


func _cyl(p: Vector3, r: float, h: float) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = Body.WALL_LAYER
	b.collision_mask = 0
	var c := CollisionShape3D.new()
	c.shape = CylinderShape3D.new()
	c.shape.radius = r
	c.shape.height = h
	b.add_child(c)
	b.position = p + Vector3.UP * h * .5
	add_child(b)


func _layout(rng: RandomNumberGenerator, mode: String) -> void:
	var open := mode == "ball"   # keep football pitches clear
	if open:
		_taken.append_array([Vector3(0, 0, half * .8), Vector3(0, 0, -half * .8), Vector3.ZERO])
	match key:
		"carnival":
			if not open: _add("bumper", Vector3.ZERO, 1.6)
			for i in rng.randi_range(1, 2): _pair(rng, "bumper", 1.2)
			for i in rng.randi_range(1, 2): _pair(rng, "ramp", 2.2)
			if not open: _pair(rng, "block", 1.6)
		"breakfast":
			prop = Vector3(half + 4.5, 0, 0) if not open else Vector3(half + 4.5, 0, 0)
			for i in rng.randi_range(1, 2): _pair(rng, "pad", 2.1)
			for i in rng.randi_range(1, 2): _pair(rng, "syrup", rng.randf_range(2.6, 3.8))
			_pair(rng, "block", 1.5)
			if not open: _pair(rng, "ramp", 2.0)
		"bath":
			if not open: _add("plug", Vector3.ZERO, 1.5)
			for i in rng.randi_range(1, 2): _pair(rng, "block", 1.5)
			_pair(rng, "ramp", 2.3)
			_pair(rng, "bumper", 1.1)
		"pinball":
			for s in [-1, 1]:
				_add("flipper", Vector3(s * 10.5, 0, half - 5.5), 7.0, {"side": s})
				_add("flipper", Vector3(s * 10.5, 0, -2.0 if not open else -half + 5.5), 5.0, {"side": s, "phase": 1.3})
			for s in [-1, 0, 1]:
				if not (open and s == 0):
					_add("bumper", Vector3(s * 5.5 + rng.randf_range(-.8, .8), 0, -9.0 - (3.5 if s == 0 else 0.0)), 1.5)
			if rng.randf() < .5 and not open: _add("bumper", Vector3(rng.randf_range(-3, 3), 0, 4), 1.2)
			_add("ramp", Vector3(-half + 4, 0, 6), 2.0, {"yaw": 0.0})
			_add("ramp", Vector3(half - 4, 0, 6), 2.0, {"yaw": 0.0})
			if not open:
				set_tiles([94, 95], OPEN)
				_tile_y[94] = -30
				_tile_y[95] = -30
			for f in features: _taken.append(f.p)
	for i in rng.randi_range(2, 3):
		var p := _free_spot(rng, 4.0, 3.0)
		gift_spots.append(p)
		gift_spots.append(-p)


func spawn_point(i: int, count: int) -> Vector3:
	var a := TAU * i / maxi(count, 1) + .4
	var p := Vector3(sin(a), 0, cos(a)) * spawn_r
	return safe_near(p)


## The nearest spot to p that has floor and no obstacle.
func safe_near(p: Vector3) -> Vector3:
	for ring in 9:
		for k in maxi(1, ring * 5):
			var q := p + Vector3(sin(k * TAU / maxi(1, ring * 5)), 0, cos(k * TAU / maxi(1, ring * 5))) * ring * 2.2
			if absf(q.x) > half - 2.5 or absf(q.z) > half - 2.5 or absf(q.x) + absf(q.z) > half * 1.45 or state_at(q) != OK:
				continue
			if features.all(func(f: Dictionary) -> bool: return f.t in ["syrup", "plug"] or Vector2(f.p.x - q.x, f.p.z - q.z).length() > f.r + 1.8):
				return Vector3(q.x, 0, q.z)
	return Vector3(0, 0, 3)


# ---------------------------------------------------------------- tiles

func tile_index(p: Vector3) -> int:
	var x := int(floorf((p.x + half) / cell))
	var z := int(floorf((p.z + half) / cell))
	return z * N + x if x >= 0 and z >= 0 and x < N and z < N else -1


func tile_pos(i: int) -> Vector3:
	return Vector3((i % N + .5) * cell - half, 0, (i / N + .5) * cell - half)


func state_at(p: Vector3) -> int:
	var i := tile_index(p)
	return tiles[i] if i >= 0 else OK


func hole_at(p: Vector3) -> bool:
	return state_at(p) >= OPEN


func set_tiles(list: Array, state: int) -> void:
	for i: int in list:
		if i >= 0 and i < tiles.size():
			tiles[i] = state


# ---------------------------------------------------------------- forces

func flipper_angle(f: Dictionary, t: float) -> float:
	var k := fposmod(t + f.get("phase", 0.0), 2.6)
	var up := smoothstep(0.0, .13, k) - smoothstep(.5, .9, k)
	if k > 2.3: up = -.12 * sin((k - 2.3) * 40.0)   # twitch just before it fires
	return lerpf(.42, -.5, up)


func flipper_dir(f: Dictionary, t: float) -> Vector3:
	var a := flipper_angle(f, t)
	return Vector3(-f.side * cos(a), 0, sin(a))


func affect(b: Body, dt: float) -> void:
	var t := game.clock
	b.floating = false
	var feet := b.position.y - b.radius
	match key:
		"pinball":
			b.vel.z += 3.5 * dt
		"bath":
			var w := game.water
			if w > .05:
				w += sin(t * 2.0 + b.position.x * .4) * .12
				var deep := w - feet
				if deep > 0.0:
					b.floating = true
					b.vel.y += (deep * 42.0 - b.vel.y * 4.0) * dt
					b.vel.x *= exp(-.35 * dt)
					b.vel.z *= exp(-.35 * dt)
					if game.draining:
						var flat := Vector3(-b.position.x, 0, -b.position.z)
						var near := clampf(flat.length() / 4.0, 0, 1)
						b.vel += (flat.normalized() * 11.0 + Vector3(-flat.z, 0, flat.x).normalized() * 9.0) * near * dt
	if game.disco > 0.0 and b.grounded:
		var beat := fmod(t, .75)
		if beat < dt * 1.5 and (tile_index(b.position) % N + tile_index(b.position) / N + int(t / .75)) % 2 == 0:
			b.vel.y = 9.0
			b.grounded = false
	for i in features.size():
		var f := features[i]
		var to := Vector3(b.position.x - f.p.x, 0, b.position.z - f.p.z)
		var dist := to.length()
		if f.t == "flipper":
			if feet < 1.6 and dist < f.r + 2.5:
				_flip(b, f, i, t)
			continue
		if dist > f.r + b.radius + .15:
			continue
		match f.t:
			"bumper":
				if feet < 2.0 and dist > .01:
					var n := to / dist
					var out := b.vel.dot(n)
					if out < 12.0:
						b.vel += n * (13.0 - out)
						game.on_feature(i, b)
			"pad":
				if dist < f.r and feet < .25 and b.vel.y < 2.0:
					b.vel.y = 13.5 * sqrt(maxf(.5, game.mods.gravity))
					game.on_feature(i, b)
			"syrup":
				if dist < f.r and feet < .2:
					b.vel.x *= exp(-2.6 * dt)
					b.vel.z *= exp(-2.6 * dt)


func _flip(b: Body, f: Dictionary, i: int, t: float) -> void:
	var dir := flipper_dir(f, t)
	var rel := Vector3(b.position.x - f.p.x, 0, b.position.z - f.p.z)
	var along := clampf(rel.dot(dir), 0.0, f.r)
	var away := rel - dir * along
	var d := away.length()
	var reach := b.radius + .5
	if d > reach or d < .001:
		return
	var n := away / d
	b.position += n * (reach - d)
	var swing := (flipper_dir(f, t) - flipper_dir(f, t - .02)) / .02 * along   # surface speed at the contact
	var into := (b.vel - swing).dot(n)
	if into < 0.0:
		b.vel -= n * into * 1.3
		if swing.length() > 6.0:
			b.vel.y = maxf(b.vel.y, 4.0)
			game.on_feature(i, b)


# ---------------------------------------------------------------- looks

func _prop(recipe: Array, pos: Vector3, yaw := 0.0, scale_ := 1.0, outlined := true) -> MeshInstance3D:
	var n := Toy.node(recipe, {}, outlined)
	n.position = pos
	n.rotation.y = yaw
	n.scale = Vector3.ONE * scale_
	add_child(n)
	return n


func _decorate(d: Dictionary, rng: RandomNumberGenerator) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color(d.sky[0])
	sky.sky_horizon_color = Color(d.sky[1])
	sky.ground_bottom_color = Color(d.sky[0]).darkened(.4)
	sky.ground_horizon_color = Color(d.sky[1])
	sky.sun_angle_max = 1.0
	e.sky.sky_material = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(d.sky[1]).lerp(Color("b9a8ff"), .5)
	e.ambient_light_energy = .75
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, 35, 0)
	sun.light_color = Color(d.sun)
	sun.light_energy = 1.05
	sun.shadow_enabled = Save.settings.shadows
	sun.shadow_blur = 1.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 75
	add_child(sun)
	# floor tiles
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = Toy.mesh([["box", "ffffff", Vector3(0, -.4, 0), Vector3(cell - .04, .8, cell - .04), Vector3.ZERO, .14]])
	_mm.instance_count = N * N
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.material_override = Toy.material(false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	for i in N * N:
		_colors.append(Color(d.floor[(i % N + i / N) % 2]))
	# walls
	for i in 8:
		var a := i * PI / 4
		var out := half + .5 if i % 2 == 0 else half * 1.414 - 3.1
		var len_ := half * 2 - 9.0 if i % 2 == 0 else 8.5
		var wall := _prop([["box", d.wall, Vector3(0, .55, 0), Vector3(len_, 1.1, 1.1), Vector3.ZERO, .9], ["box", d.trim, Vector3(0, 1.25, .1), Vector3(len_, .35, .6), Vector3.ZERO, .9]], Vector3(sin(a) * out, 0, cos(a) * out), a)
		wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# light bulbs all round, chasing in two colours
	_bulbs = MultiMesh.new()
	_bulbs.transform_format = MultiMesh.TRANSFORM_3D
	_bulbs.use_colors = true
	_bulbs.mesh = Toy.mesh([["ball", "ffffff", Vector3.ZERO, Vector3.ONE * .42]])
	_bulbs.instance_count = 72
	for i in 72:
		var p := Vector2.from_angle(TAU * i / 72)
		var k := minf(half / maxf(absf(p.x), absf(p.y)), (half * 1.414 - 3.6) * 1.0 / ((absf(p.x) + absf(p.y)) / 1.414))
		p *= k + .6
		_bulbs.set_instance_transform(i, Transform3D(Basis(), Vector3(p.x, 1.6, p.y)))
	var bi := MultiMeshInstance3D.new()
	bi.multimesh = _bulbs
	bi.material_override = Toy.material(false)
	bi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bi)
	for f in features:
		f.node = _feature_look(f, d)
	if game.mode == "ball":
		for s in [-1, 1]:
			var c: String = Save.color(0 if s < 0 else 1).to_html(false)
			_prop([["cyl", c, Vector3(-6, 1.6, 0), Vector3(.5, 3.4, .5)], ["cyl", c, Vector3(6, 1.6, 0), Vector3(.5, 3.4, .5)], ["cyl", c, Vector3(0, 3.3, 0), Vector3(.5, 12.4, .5), Vector3(0, 0, 90)], ["box", c, Vector3(0, .03, -s * 1.4), Vector3(12, .06, 2.6), Vector3.ZERO, .2]], Vector3(0, 0, s * (half - .3)))
	_scenery(rng)


func _feature_look(f: Dictionary, d: Dictionary) -> Node3D:
	var r: float = f.r
	match f.t:
		"bumper":
			return _prop([["cyl", "ffffff", Vector3(0, .25, 0), Vector3(r * 2.1, .5, r * 2.1)], ["cyl", "ff3b54", Vector3(0, .95, 0), Vector3(r * 1.8, 1.1, r * 1.8)], ["cyl", "ffffff", Vector3(0, 1.55, 0), Vector3(r * 2.1, .4, r * 2.1)], ["ball", "*ffd21f", Vector3(0, 1.75, 0), Vector3(r * 1.2, .6, r * 1.2)]], f.p)
		"ramp":
			var n := _prop([["box", d.trim, Vector3.ZERO, Vector3(r * 1.7, .5, r * 2.2), Vector3.ZERO, .3], ["box", "ff8a1f", Vector3(0, .24, -.5), Vector3(r * .9, .06, .35), Vector3(0, 0, 0)], ["box", "ff8a1f", Vector3(0, .24, .3), Vector3(r * .9, .06, .35)]], f.p + Vector3(0, .35, 0), f.yaw)
			n.rotation.x = .3
			return n
		"block":
			var looks := {"carnival": [["box", "35c94a", Vector3(0, .6, 0), Vector3(r * 2, 1.2, r * 1.1)], ["box", "ffd21f", Vector3(-.5, 1.5, 0), Vector3(r, .8, r)], ["ball", "ff5d5d", Vector3(.8, 1.5, 0), Vector3(.8, .8, .8)]],
				"breakfast": [["box", "ffe27a", Vector3(0, .8, 0), Vector3(r * 2, 1.6, r * 1.1), Vector3.ZERO, .2], ["box", "ffffff", Vector3(0, .1, 0), Vector3(r * 2.5, .2, r * 1.6)], ["ball", "fff3b0", Vector3(.3, 1.6, 0), Vector3(r, .3, r * .8)]],
				"bath": [["box", "ff9ac0", Vector3(0, .8, 0), Vector3(r * 2, 1.6, r * 1.1), Vector3.ZERO, .9], ["ball", "ffffff", Vector3(.3, 1.6, 0), Vector3(.9, .6, .8)], ["ball", "ffffff", Vector3(-.4, 1.6, .1), Vector3(.7, .5, .7)]]}
			return _prop(looks.get(key, looks.carnival), f.p, f.yaw)
		"pad":
			var top := [["cyl", "ffe27a", Vector3(.2, .62, 0), Vector3(r * .5, .14, r * .5)]]
			return _prop([["cyl", "d9903d", Vector3(0, .12, 0), Vector3(r * 2, .24, r * 2)], ["cyl", "eab566", Vector3(.05, .32, 0), Vector3(r * 1.9, .22, r * 1.9)], ["cyl", "d9903d", Vector3(-.04, .5, 0), Vector3(r * 1.85, .2, r * 1.85)]] + top, f.p)
		"syrup":
			return _prop([["ball", "b5651d", Vector3(0, 0, 0), Vector3(r * 2, .14, r * 2)], ["ball", "b5651d", Vector3(r * .7, 0, r * .4), Vector3(r, .12, r)], ["ball", "d98a35", Vector3(-r * .3, .04, -r * .2), Vector3(r * .7, .09, r * .4)]], f.p, 0.0, 1.0, false)
		"plug":
			return _prop([["cyl", "8a90ab", Vector3(0, .03, 0), Vector3(r * 2, .1, r * 2)], ["cyl", "3a3550", Vector3(0, .15, 0), Vector3(r * 1.3, .25, r * 1.3)], ["ring", "ffc23d", Vector3(0, .5, 0), Vector3(.7, .16, .7), Vector3(90, 0, 0)]], f.p)
		"flipper":
			return _prop([["ball", "ffffff", Vector3(0, .6, 0), Vector3(1.6, 1.2, 1.6)], ["box", "ff3b54", Vector3(0, .6, -f.r * .5), Vector3(.9, .9, f.r), Vector3.ZERO, .9], ["ball", "ffd21f", Vector3(0, 1.1, 0), Vector3(.7, .4, .7)]], f.p)
	return null


func _scenery(rng: RandomNumberGenerator) -> void:
	var far := half + 12.0
	match key:
		"carnival":
			for i in 8:
				var a := TAU * i / 8 + .3
				var c: String = ["ff5d8f", "ffd21f", "2fc8ff", "8ee02f"][i % 4]
				_prop([["cyl", c, Vector3(0, 2, 0), Vector3(7, 4, 7)], ["cone", "ffffff", Vector3(0, 5.6, 0), Vector3(8.4, 3.6, 8.4)], ["ball", c, Vector3(0, 7.6, 0), Vector3(.9, .9, .9)], ["box", "3a2a78", Vector3(0, 1.3, -3.4), Vector3(2, 2.6, .4)]], Vector3(sin(a) * (far + 4), -1, cos(a) * (far + 4)), a, rng.randf_range(.8, 1.3))
			var wheel_recipe := [["ring", "ffd21f", Vector3.ZERO, Vector3(18, .8, 18), Vector3(90, 0, 0)], ["ball", "ff5d8f", Vector3.ZERO, Vector3(2, 2, 1.4)]]
			for i in 8:
				var a := TAU * i / 8
				wheel_recipe.append(["box", "ffffff", Vector3(sin(a), cos(a), 0) * 4.4, Vector3(.35, 8.6, .35), Vector3(0, 0, -rad_to_deg(a))])
				wheel_recipe.append(["ball", ["2fc8ff", "ff5d5d", "8ee02f", "b45cff"][i % 4], Vector3(sin(a), cos(a), 0) * 8.8, Vector3(2, 2, 2)])
			var w := _prop(wheel_recipe, Vector3(-8, 11, -far - 16))
			w.set_meta("spin", .25)
		"breakfast":
			_prop([["box", "c8d4e8", Vector3(0, 2.6, 0), Vector3(5, 5.2, 9), Vector3.ZERO, .6], ["box", "3a3550", Vector3(0, 5.1, 0), Vector3(1.2, .4, 7)], ["ball", "ff5d5d", Vector3(-2.6, 2.4, 3), Vector3(.8, .8, .8)], ["cyl", "3a3550", Vector3(0, 2.6, 4.9), Vector3(.5, 1, .5), Vector3(90, 0, 0)]], prop)
			_prop([["cyl", "ff5d8f", Vector3(0, 4, 0), Vector3(8, 8, 8)], ["ring", "ff5d8f", Vector3(5, 4, 0), Vector3(5, 1.1, 5), Vector3(90, 0, 0)], ["cyl", "6a3d22", Vector3(0, 7.9, 0), Vector3(7, .4, 7)]], Vector3(-far - 4, 0, -10), .5)
			_prop([["box", "ffffff", Vector3(0, 6, 0), Vector3(7, 12, 7), Vector3.ZERO, .15], ["box", "2f8cff", Vector3(0, 5, 0), Vector3(7.1, 4, 7.1), Vector3.ZERO, .1], ["cone", "ffffff", Vector3(0, 13, 0), Vector3(8, 3, 7), Vector3.ZERO, .2]], Vector3(-8, 0, -far - 9), .3)
			_prop([["box", "ffb52e", Vector3(0, 7, 0), Vector3(9, 14, 3), Vector3.ZERO, .15], ["ball", "ff3b54", Vector3(0, 8, 1.5), Vector3(6, 6, 1)], ["ball", "ffffff", Vector3(-1, 9, 2), Vector3(1.4, 1.6, .5)], ["ball", "ffffff", Vector3(1, 9, 2), Vector3(1.4, 1.6, .5)]], Vector3(12, 0, -far - 8), -.3)
			_prop([["cyl", "e8f0ff", Vector3(0, -3, 0), Vector3(120, 2, 120)]], Vector3.ZERO, 0.0, 1.0, false).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"bath":
			_prop([["cyl", "c8d4e8", Vector3(0, 5, 0), Vector3(3, 10, 3)], ["cyl", "c8d4e8", Vector3(0, 9.4, 5), Vector3(2.6, 10, 2.6), Vector3(90, 0, 0)], ["cyl", "c8d4e8", Vector3(0, 8, 9.4), Vector3(2.8, 3, 2.8)], ["ball", "ff5d5d", Vector3(-4, 6, 0), Vector3(3, 3, 3)], ["ball", "2f8cff", Vector3(4, 6, 0), Vector3(3, 3, 3)]], Vector3(0, 0, -half - 9))
			_prop([["cyl", "8ee02f", Vector3(0, 5, 0), Vector3(6, 10, 6)], ["cyl", "ffffff", Vector3(0, 11, 0), Vector3(3, 2.5, 3)], ["box", "ffffff", Vector3(0, 5, 2.9), Vector3(4, 4, .5)]], Vector3(-half - 9, 0, -8), .8)
			_prop([["ball", "ffd21f", Vector3(0, 3, 0), Vector3(9, 7, 11)], ["ball", "ffd21f", Vector3(0, 8, -3.5), Vector3(5.5, 5.5, 5.5)], ["ball", "ff8a1f", Vector3(0, 7.5, -6.5), Vector3(3, 1, 2.4)], ["ball", "221a33", Vector3(1.6, 9, -5.6), Vector3(.9, 1.1, .6)], ["ball", "221a33", Vector3(-1.6, 9, -5.6), Vector3(.9, 1.1, .6)]], Vector3(half + 11, 0, -6), -2.0)
			_water = MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(half * 2.05, half * 2.05)
			pm.subdivide_width = 40
			pm.subdivide_depth = 40
			_water.mesh = pm
			var wm := ShaderMaterial.new()
			wm.shader = Shader.new()
			wm.shader.code = "shader_type spatial; render_mode cull_disabled, depth_draw_never; uniform float swirl = 0.0; varying vec3 w; void vertex(){ w = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; VERTEX.y += sin(TIME*2.0+w.x*.4)*.12 - swirl*2.5*exp(-length(w.xz)*.35); } void fragment(){ float a = atan(w.z,w.x); float r = length(w.xz); vec2 p = mix(w.xz*.5, vec2(a*3.0+TIME*4.0, r - TIME*3.0), swirl); float f = sin(p.x*2.0+TIME)+sin(p.y*2.3-TIME*1.3)+sin((p.x+p.y)*1.4+TIME*.7); ALBEDO = mix(vec3(.12,.55,.8), vec3(.85,.97,1.0), smoothstep(1.7,2.0,f)); ALPHA = .62; ROUGHNESS = .3; }"
			_water.material_override = wm
			_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(_water)
		"pinball":
			_prop([["box", "3b2a7a", Vector3(0, 9, 0), Vector3(half * 2, 18, 3), Vector3.ZERO, .2], ["box", "*35d0c8", Vector3(0, 17, 1.4), Vector3(half * 1.8, .7, .6)], ["box", "*ff5d8f", Vector3(0, 3, 1.4), Vector3(half * 1.8, .7, .6)], ["ball", "*ffd21f", Vector3(-12, 10, 1.6), Vector3(6, 6, 1)], ["ball", "*ff5d8f", Vector3(12, 10, 1.6), Vector3(6, 6, 1)]], Vector3(0, 0, -half - 9), 0.0, 1.0)
			var l := Label3D.new()
			l.text = "BUMPER\nCROP"
			l.font_size = 200
			l.outline_size = 50
			l.pixel_size = .022
			l.modulate = Color("ffe14d")
			l.outline_modulate = Color("21143d")
			l.position = Vector3(0, 10, -half - 7)
			add_child(l)
			for s in [-1, 1]:
				_prop([["cyl", "*b45cff", Vector3(0, 3, 0), Vector3(.8, half * 2, .8), Vector3(90, 0, 0)], ["cyl", "*35d0c8", Vector3(0, 1.8, 0), Vector3(.5, half * 2, .5), Vector3(90, 0, 0)]], Vector3(s * (half + 3), 0, 0), 0.0, 1.0, false)


func cue_feature(i: int) -> void:
	if i >= 0 and i < features.size():
		features[i].pop = 1.0


func _process(dt: float) -> void:
	if Fx.off or _mm.instance_count == 0:
		return
	_clock += dt
	var flashing: bool = Save.settings.flashes
	for i in N * N:
		var st := tiles[i]
		var goal := -30.0 if st >= OPEN else 0.0
		if _tile_y[i] > goal: _tile_y[i] = maxf(goal, _tile_y[i] - dt * (4.0 - _tile_y[i] * 3.0))
		elif _tile_y[i] < goal: _tile_y[i] = move_toward(_tile_y[i], goal, dt * 60.0)
		var p := tile_pos(i)
		p.y = _tile_y[i]
		var c := _colors[i]
		if st == WARN:
			var on := fmod(_clock * 5.0, 1.0) < .5 if flashing else true
			c = Color("ff9a1f") if on else Color("ffe9a8")
			c.a = .5
			p.x += sin(_clock * 50.0 + i) * .05
			p.y -= .06
		elif game.disco > 0.0:
			var on := (i % N + i / N + int(game.clock / .75)) % 2 == 1
			c = Color.from_hsv(fmod(i * .17 + floorf(game.clock / .75) * (.13 if flashing else 0.0), 1.0), .65, 1.0 if on else .45)
			c.a = .55 if on else 1.0
		_mm.set_instance_transform(i, Transform3D(Basis(), p))
		_mm.set_instance_color(i, c)
	for i in 72:
		var on := (i + int(_clock * 4.0)) % 3 == 0 if flashing else i % 2 == 0
		var c := Color(Content.ARENAS[key].trim) if i % 2 else Color("ff5d8f")
		c.a = .1 if on else 1.0
		_bulbs.set_instance_color(i, c if on else c.darkened(.35))
	for f in features:
		var n: Node3D = f.get("node")
		if not n: continue
		f.pop = maxf(0.0, f.pop - dt * 3.0)
		if f.t == "flipper":
			var dir := flipper_dir(f, game.clock)
			n.rotation.y = atan2(-dir.x, -dir.z)
		elif f.t != "ramp":
			var k: float = sin(f.pop * 18.0) * f.pop * .3
			n.scale = Vector3(1 + k, 1 - k, 1 + k)
	for c in get_children():
		if c.has_meta("spin"): c.rotation.z += float(c.get_meta("spin")) * dt
	if _water:
		_water.visible = game.water > .03
		_water.position.y = game.water
		_water.material_override.set_shader_parameter("swirl", 1.0 if game.draining else 0.0)
