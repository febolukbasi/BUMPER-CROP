class_name CarLook
extends Node3D
## Everything you see of a car and its driver. Reads the Car, never changes it.

const MAX_PILE := 20
static var _ghost_mat: StandardMaterial3D
static var _bubble_mat: ShaderMaterial

var car: Car
var chassis := Node3D.new()
var pile := Node3D.new()
var driver := Node3D.new()
var head := Node3D.new()
var wheel := Node3D.new()
var arms := Node3D.new()
var legs := Node3D.new()
var cam_seat := Node3D.new()
var ring: MeshInstance3D
var glow: MeshInstance3D
var tag := Label3D.new()
var bubble := MeshInstance3D.new()
var flame: MeshInstance3D
var goose: MeshInstance3D
var eyes := []
var wheels := []
var first_person := false
var error := Vector3.ZERO     # network correction still being smoothed away
var yaw_error := 0.0
var _lean := Vector2.ZERO
var _lean_v := Vector2.ZERO
var _squash := 0.0
var _squash_v := 0.0
var _hold := 0.0               # tiny freeze on impact
var _last_vel := Vector3.ZERO
var _prev_yaw := 0.0
var _steer := 0.0
var _panic := 0.0
var _eject := 0.0
var _eject_dir := Vector3.BACK
var _blink := 1.0
var _smoke := 0.0
var _part_nodes := []
var _ability_nodes := []
var _sig := 0
var _ghosted := false
var dance_t := 0.0
var _t := randf() * 10.0
var _emote: Label3D


func setup(c: Car) -> void:
	car = c
	for n in get_children():
		n.queue_free()
	chassis = Node3D.new(); pile = Node3D.new(); driver = Node3D.new(); head = Node3D.new(); wheel = Node3D.new(); arms = Node3D.new(); legs = Node3D.new(); cam_seat = Node3D.new(); tag = Label3D.new(); bubble = MeshInstance3D.new()
	eyes = []; wheels = []; _part_nodes = []; _ability_nodes = []; _sig = 0; _ghosted = false; _emote = null
	var d := car.design
	var paint := {"A": Color(d.paint), "B": Color(d.paint2)}
	add_child(chassis)
	var all := []
	for slot in ["body", "bumper", "engine", "flag", "lights"]:
		all += Content.CART[slot][d[slot]].m
	var shell := Toy.node(all, paint)
	var mat: ShaderMaterial = Toy.material().duplicate()
	mat.set_shader_parameter("pattern", d.pattern)
	mat.set_shader_parameter("pattern_color", paint.B)
	shell.material_override = mat
	chassis.add_child(shell)
	var w: Array = Content.CART.wheels[d.wheels].w
	for x in [-.72, .72]:
		for z in [-.72, .72]:
			var wn := Toy.node([["cyl", w[2], Vector3.ZERO, Vector3(w[0], w[1], w[0]), Vector3(0, 0, 90)], ["cyl", w[3], Vector3.ZERO, Vector3(w[0] * .5, w[1] * 1.15, w[0] * .5), Vector3(0, 0, 90)], ["box", w[3], Vector3.ZERO, Vector3(w[1] * .8, w[0] * .96, w[0] * .2)]])
			wn.position = Vector3(x, w[0] * .5, z)
			chassis.add_child(wn)
			wheels.append(wn)
	if Content.STICKERS[d.sticker] != "":
		for s in [-1, 1]:
			var l := Label3D.new()
			l.text = Content.STICKERS[d.sticker]
			l.font_size = 64
			l.outline_size = 20
			l.pixel_size = minf(.006, 1.2 / maxf(1, l.text.length() * 36))
			l.outline_modulate = Color("21143d")
			l.position = Vector3(s * 1.06, .44, 0)
			l.rotation.y = s * PI / 2
			chassis.add_child(l)
	_build_driver(d)
	chassis.add_child(pile)
	flame = Toy.node([["cone", "*ffb52e", Vector3(0, 0, .5), Vector3(.5, 1.2, .5), Vector3(90, 0, 0), .05], ["cone", "*fff2a8", Vector3(0, 0, .35), Vector3(.3, .8, .3), Vector3(90, 0, 0), .05]], {}, false)
	flame.position = Vector3(0, .8, 1.3)
	flame.visible = false
	chassis.add_child(flame)
	goose = Toy.node(Thing.LOOKS.goose)
	goose.visible = false
	add_child(goose)
	# floor ring = player identity, so nothing else in the game may use one
	ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.22
	tm.outer_radius = 1.42
	tm.rings = 32
	tm.ring_segments = 4
	ring.mesh = tm
	ring.scale.y = .15
	ring.position.y = .06
	ring.material_override = _flat(Save.color(car.color_i))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	glow = MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(4.6, 4.6)
	glow.mesh = q
	glow.position.y = .04
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(.5, .5)
	gt.fill_to = Vector2(.5, 0)
	gt.gradient = Gradient.new()
	gt.gradient.set_color(0, Color.WHITE)
	gt.gradient.set_color(1, Color(1, 1, 1, 0))
	gm.albedo_texture = gt
	gm.albedo_color = Color(d.glow_color)
	glow.material_override = gm
	glow.visible = d.glow > 0
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glow)
	tag.text = car.nick
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 64
	tag.outline_size = 22
	tag.pixel_size = .0075 * Save.settings.text
	tag.modulate = Save.color(car.color_i).lightened(.15)
	tag.outline_modulate = Color("21143d")
	tag.no_depth_test = true
	tag.visible = car.id != car.game.my_car and car.nick != ""
	add_child(tag)
	bubble.mesh = SphereMesh.new()
	if not _bubble_mat:
		_bubble_mat = ShaderMaterial.new()
		_bubble_mat.shader = Shader.new()
		_bubble_mat.shader.code = "shader_type spatial; render_mode unshaded, blend_mix, depth_draw_never; uniform vec4 tint : source_color = vec4(.5,.9,1.,1.); void fragment(){ float r = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0); ALBEDO = mix(tint.rgb, vec3(1.0,.7,.95), sin(NORMAL.y*6.0+TIME*2.0)*.5+.5); ALPHA = .12 + r*.75; }"
	bubble.material_override = _bubble_mat
	bubble.scale = Vector3.ONE * 3.6
	bubble.position.y = 1.0
	bubble.visible = false
	add_child(bubble)
	_prev_yaw = car.yaw
	set_first_person(first_person)


func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m


func _build_driver(d: Dictionary) -> void:
	var cols := {"A": Color(d.skin), "B": Color(d.cloth), "C": Color(d.hair_color)}
	var seat: Vector3 = Content.CART.body[d.body].seat
	var sh: Vector3 = Content.CHAR.shape[d.shape].scale
	driver.position = seat
	chassis.add_child(driver)
	var torso := Toy.node(Content.CHAR.clothes[d.clothes].m, cols)
	torso.scale = sh
	driver.add_child(torso)
	head.position.y = .5 * sh.y + .34
	driver.add_child(head)
	head.add_child(Toy.node(Content.CHAR.kind[d.kind].m + Content.CHAR.face[d.face].m + Content.CHAR.hair[d.hair].m + Content.CHAR.hat[d.hat].m + Content.CHAR.glasses[d.glasses].m, cols))
	var e: Array = Content.CHAR.kind[d.kind].eye
	for s in [-1, 1]:
		var eye := Node3D.new()
		eye.position = Vector3(s * e[0], e[1], e[2])
		var white := Toy.node([["ball", "*ffffff" if d.kind in ["trench", "skeleton"] else "ffffff", Vector3.ZERO, Vector3(e[3], e[3] * 1.15, e[3] * .7)]], {}, d.kind != "skeleton")
		var pupil := Toy.node([["ball", "221a33", Vector3.ZERO, Vector3(e[3] * .48, e[3] * .56, e[3] * .3)], ["ball", "*ffffff", Vector3(.03, .04, -e[3] * .12), Vector3(e[3] * .15, e[3] * .15, e[3] * .1)]], {}, false)
		pupil.position.z = -e[3] * .28
		eye.add_child(white)
		eye.add_child(pupil)
		head.add_child(eye)
		eyes.append(eye)
	for s in [-1, 1]:
		var leg := Toy.node([["cyl", d.cloth, Vector3(0, -.12, 0), Vector3(.14, .3, .14)], ["ball", "3a3550", Vector3(0, -.28, -.06), Vector3(.18, .13, .28)]])
		leg.position.x = s * .14
		legs.add_child(leg)
	legs.visible = false
	driver.add_child(legs)
	# steering wheel and cartoon hands
	wheel.add_child(Toy.node([["ring", "3a3550", Vector3.ZERO, Vector3(.56, .1, .56), Vector3(90, 0, 0)], ["ball", "ffd21f", Vector3.ZERO, Vector3(.2, .2, .1)], ["box", "3a3550", Vector3.ZERO, Vector3(.46, .07, .05)]]))
	wheel.position = seat + Vector3(0, .42, -.56)
	wheel.rotation.x = -.5
	chassis.add_child(wheel)
	for s in [-1, 1]:
		var hand := Toy.node([["ball", "ffffff", Vector3.ZERO, Vector3(.24, .22, .22)], ["ball", "ffffff", Vector3(-s * .1, .07, 0), Vector3(.1, .13, .1)], ["ring", d.cloth, Vector3(s * .02, -.1, .06), Vector3(.2, .09, .2), Vector3(-40, 0, 0)]])
		hand.position = Vector3(s * .29, 0, .05)
		arms.add_child(hand)
	wheel.add_child(arms)
	cam_seat.position = seat + Vector3(0, 1.08 + .1 * (sh.y - 1.0), .12)
	chassis.add_child(cam_seat)


func set_first_person(on: bool) -> void:
	first_person = on
	driver.visible = not on


static func socket(i: int) -> Transform3D:
	var layer := i / 7
	var a := deg_to_rad(54.0 + 252.0 * ((i % 7) + .5 * (layer % 2)) / 6.5)
	var r := .98 - .14 * layer
	return Transform3D(Basis.from_euler(Vector3(.25 * sin(i * 3.1), -a, .3 * cos(i * 2.3))), Vector3(sin(a) * r, .78 + .48 * layer, -cos(a) * r + .1))


const ABILITY_SPOT := [Vector3(.82, .72, -.95), Vector3(-.82, .72, -.95), Vector3(0, .62, -1.32)]


func refresh_parts() -> void:
	var sig := hash([car.parts.map(func(p: Array) -> Array: return [p[0], p[1]]), car.abilities.map(func(a: Array) -> String: return a[0])])
	if sig == _sig:
		return
	_sig = sig
	for i in MAX_PILE:
		var key: Variant = [car.parts[i][0], car.parts[i][1]] if i < car.parts.size() else null
		if i < _part_nodes.size() and _part_nodes[i].key == key:
			continue
		if i < _part_nodes.size() and _part_nodes[i].node:
			_part_nodes[i].node.queue_free()
		var n: MeshInstance3D = null
		if key != null:
			n = Toy.node(Content.PARTS[key[0]].m, {"A": Save.color(key[1])})
			n.transform = socket(i)
			pile.add_child(n)
			_pop_in(n)
		if i < _part_nodes.size(): _part_nodes[i] = {"key": key, "node": n}
		else: _part_nodes.append({"key": key, "node": n})
	for n: Node in _ability_nodes:
		n.queue_free()
	_ability_nodes = []
	for i in car.abilities.size():
		var n := Toy.node(Content.ABILITIES[car.abilities[i][0]].m)
		n.position = ABILITY_SPOT[i]
		chassis.add_child(n)
		_pop_in(n)
		_ability_nodes.append(n)
	_ghosted = false


func _pop_in(n: Node3D) -> void:
	n.scale = Vector3.ONE * .05
	n.create_tween().tween_property(n, "scale", Vector3.ONE, .45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func hit(power: float, from: Vector3, victim: bool) -> void:
	_squash_v -= clampf(power * .55, 2.0, 11.0) * Save.tune.squash
	_hold = clampf(power * .003, 0.0, .07) * Save.settings.motion
	if victim:
		_panic = clampf(power * .08, .4, 1.6)
		if power > 21.0 and _eject <= 0.0:
			_eject = 1.9
			_eject_dir = from * 3.2
		if power > 14.0:
			Fx.play("scream", position, Content.VOICES[car.design.voice], -7.0)


func wind_up(slot: int) -> void:
	if slot < _ability_nodes.size():
		var n: Node3D = _ability_nodes[slot]
		var t := n.create_tween()
		t.tween_property(n, "scale", Vector3.ONE * 1.9, .2).set_trans(Tween.TRANS_BACK)
		t.tween_property(n, "scale", Vector3.ONE, .3).set_trans(Tween.TRANS_ELASTIC)


func emote(text: String) -> void:
	if is_instance_valid(_emote): _emote.queue_free()
	_emote = tag.duplicate()
	_emote.visible = true
	_emote.text = text
	_emote.font_size = 90
	_emote.modulate = Color.WHITE
	_emote.position = Vector3(0, 3.3, 0)
	add_child(_emote)
	_pop_in(_emote)
	var t := _emote.create_tween()
	t.tween_interval(2.2)
	t.tween_callback(_emote.queue_free)


## pos is the car's centre, already interpolated by the game.
func update(pos: Vector3, yaw: float, steer: float, dt: float) -> void:
	_t += dt
	var s := car.radius
	error *= exp(-9.0 * dt)
	yaw_error *= exp(-9.0 * dt)
	if _hold > 0.0:
		_hold -= dt
		error += position + Vector3.UP * s - (pos + error)   # stay put for a few frames, then catch up
	position = pos + error - Vector3.UP * s
	rotation.y = yaw + yaw_error
	var motion: float = Save.settings.motion
	# lean and wobble springs
	var local := (car.vel - _last_vel).rotated(Vector3.UP, -rotation.y)
	_last_vel = car.vel
	_lean_v += Vector2(local.x, local.z).limit_length(14.0) * .55
	_lean_v += (-_lean * 170.0 - _lean_v * 9.0) * dt
	_lean = (_lean + _lean_v * dt).limit_length(.9)
	_squash_v += (-_squash * 320.0 - _squash_v * 13.0) * dt
	_squash = clampf(_squash + _squash_v * dt, -.42, .42)
	var speed := Vector2(car.vel.x, car.vel.z).length()
	var stretch := clampf((speed - 15.0) * .016, 0.0, .3) if car.dash_t > 0.0 or car.rocket_t > 0.0 else 0.0
	stretch -= car.charge * .16
	chassis.scale = Vector3((1.0 - _squash * .55 - stretch * .4), 1.0 + _squash - stretch * .4, 1.0 - _squash * .55 + stretch) * s
	_steer = lerpf(_steer, steer, 1.0 - exp(-14.0 * dt))
	chassis.rotation.x = _lean.y * .22 * motion - car.charge * .06 + (sin(_t * 60.0) * .02 * car.charge)
	chassis.rotation.z = -_lean.x * .22 * motion - _steer * clampf(speed / 16.0, 0, 1) * .09
	if dance_t > 0.0:
		dance_t -= dt
		_dance()
	pile.rotation.x = _lean.y * .3
	pile.rotation.z = -_lean.x * .3
	for i in _part_nodes.size():
		var n: Node3D = _part_nodes[i].node
		if n: n.position.y = socket(i).origin.y + sin(_t * 9.0 + i) * .012 * minf(speed, 16.0) * .4
	# driver
	_panic = maxf(0.0, _panic - dt)
	driver.rotation.x = -_lean.y * .5
	driver.rotation.z = _lean.x * .5 + sin(_t * 34.0) * .16 * minf(_panic, 1.0)
	head.rotation.y = -_steer * .45
	head.rotation.z = -_lean.x * .6
	head.rotation.x = -_lean.y * .4
	wheel.rotation.z = -_steer * 1.1
	arms.position.y = .45 * minf(_panic, 1.0) * absf(sin(_t * 22.0))
	_blink -= dt
	if _blink < -.12: _blink = randf_range(1.5, 4.5)
	var lid: float = Content.CHAR.face[car.design.face].lid
	for e: Node3D in eyes:
		e.scale = Vector3(1, .1 if _blink < 0.0 else 1.0 - lid * .6, 1) * (1.0 + .45 * minf(_panic, 1.0))
		e.get_child(1).position.x = _steer * .035
	_run_back(dt)
	for w: Node3D in wheels:
		w.rotation.x -= car.vel.dot(car.forward()) * dt * 2.0
	# status effects
	glow.visible = car.design.glow > 0 and not _ghosted
	if car.design.glow == 2: glow.material_override.albedo_color = Color(car.design.glow_color) * (.6 + .4 * sin(_t * 5.0))
	elif car.design.glow == 3: glow.material_override.albedo_color = Color.from_hsv(fmod(_t * .2, 1.0), .8, 1.0)
	ring.scale = Vector3(s, .15, s) * (1.0 + (.12 * sin(_t * 18.0) if car.protect_t > 0.0 else 0.0))
	glow.scale = Vector3.ONE * s
	flame.visible = car.rocket_t > 0.0
	goose.visible = car.has(Car.HOT)
	if goose.visible:   # angrier the closer it is to done
		var rage := clampf(1.0 - car.game.goose_t / 12.0, 0.0, 1.0)
		goose.position = Vector3(0, 2.5 * s + absf(sin(_t * (6.0 + rage * 14.0))) * .3, .5 if not first_person else -1.6)
		goose.rotation = Vector3(sin(_t * 20.0) * .3 * rage, sin(_t * 3.0) * .8, sin(_t * 17.0) * .25 * rage)
		goose.scale = Vector3.ONE * (1.0 + rage * .35)
	flame.scale = Vector3.ONE * (1.0 + .3 * sin(_t * 50.0))
	bubble.visible = car.bubble_t > 0.0 or car.brace_t > 0.0
	bubble.scale = Vector3.ONE * s * ((3.5 + .12 * sin(_t * 8.0)) if car.bubble_t > 0.0 else 2.7)
	tag.position.y = (2.35 + .02 * mini(car.parts.size(), 20)) * s + .5
	_smoke -= dt
	if _smoke <= 0.0 and car.grounded and not Fx.off and (car.dash_t > 0.0 or car.rocket_t > 0.0 or (speed > 9.0 and absf(car.vel.dot(Vector3(cos(car.yaw), 0, -sin(car.yaw)))) > 5.0)):
		_smoke = .07
		Fx.puff(position - car.forward() * 1.1 * s + Vector3.UP * .2, 2, Color("fff6ff"), .5 * s, 2.0)
	var ghost := car.has(Car.GHOST)
	if ghost != _ghosted:
		_ghosted = ghost
		if not _ghost_mat:
			_ghost_mat = StandardMaterial3D.new()
			_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_ghost_mat.albedo_color = Color(.8, .9, 1, .38)
			_ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		for m: MeshInstance3D in chassis.find_children("*", "MeshInstance3D", true, false):
			if ghost:
				m.set_meta("mat", m.material_override)
				m.material_override = _ghost_mat
			elif m.has_meta("mat"):
				m.material_override = m.get_meta("mat")


func _dance() -> void:
	match int(car.design.dance):
		0: chassis.rotation.y = _t * 7.0
		1: chassis.position.y = absf(sin(_t * 7.0)) * 1.1
		2: chassis.rotation.z = sin(_t * 11.0) * .45
		3: chassis.rotation.x = sin(_t * 6.0) * .35; chassis.position.y = absf(sin(_t * 6.0)) * .4
	if dance_t <= 0.0:
		chassis.rotation.y = 0.0
		chassis.position.y = 0.0


## Thrown-out drivers fly off, then sprint back on tiny legs. Only for show: the car keeps driving.
func _run_back(dt: float) -> void:
	var seat: Vector3 = Content.CART.body[car.design.body].seat
	if _eject <= 0.0:
		driver.position = seat
		legs.visible = false
		return
	_eject -= dt
	var out := _eject_dir.rotated(Vector3.UP, -rotation.y) / maxf(.3, car.radius)
	legs.visible = true
	var k := 1.9 - _eject
	if k < .65:
		driver.position = seat + out * (k / .65) + Vector3.UP * sin(k / .65 * PI) * 2.6
		driver.rotation.x = k * 14.0
	else:
		var b := clampf((_eject - .15) / 1.1, 0.0, 1.0)
		driver.position = Vector3(out.x * b, lerpf(seat.y, .3, minf(1.0, b * 5.0)), out.z * b) + Vector3(seat.x, 0, seat.z) * (1.0 - b)
		driver.position.y += absf(sin(_t * 26.0)) * .12
		if b > 0.0: driver.rotation = Vector3(0, atan2(out.x, out.z), 0)
		legs.get_child(0).rotation.x = sin(_t * 40.0) * 1.1
		legs.get_child(1).rotation.x = -sin(_t * 40.0) * 1.1
	if _eject <= 0.0:
		Fx.play("pop", position)
