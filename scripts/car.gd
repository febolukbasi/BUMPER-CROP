class_name Car
extends Body
## One bumper car. step() is the whole driving model and is replayed by clients for prediction,
## so it may only use this car's own state, the arena and the round's mods.

const DASH := 1
const BRACE := 2
const USE1 := 4   # USE2 = 8, USE3 = 16
const HORN := 32

const GHOST := 1
const OUT := 2
const HOT := 4   # holding the hot goose
const STATE_SIZE := 24

var id := 0
var peer := 0        # 0 = bot
var token := ""
var nick := ""
var color_i := 0
var team := -1
var design := {}
var look: CarLook

# simulated state (see get_state)
var yaw := 0.0
var spin := 0.0
var charge := 0.0
var dash_t := 0.0
var dash_cd := 0.0
var brace_t := 0.0
var brace_cd := 0.0
var stun_t := 0.0
var protect_t := 0.0
var rocket_t := 0.0
var bubble_t := 0.0
var scramble_t := 0.0
var jam_t := 0.0
var flags := 0
var buttons := 0
var big := 1.0

## parts: [type, colour index of original owner, time attached]; abilities: [type, uses left]
var parts := []
var abilities := []
var ability_cd := [0.0, 0.0, 0.0]
var score := 0
var bot: Bot
var awards := {}   # award counters, host only
var bump_time := {}   # other id -> time, stops one collision counting twice
var last_attacker := -1
var last_attack_time := -99.0
var fall_t := 0.0


func has(flag: int) -> bool:
	return flags & flag != 0


func forward() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


func refresh_stats() -> void:
	var s := Content.stats(design)
	var t := Save.tune
	var scale_: float = game.mods.scale * big * (.55 if has(GHOST) else 1.0)
	var n := 0 if has(GHOST) else parts.size()
	var w: float = .085 * s[1]
	set_radius(scale_ * (1.0 + minf(n * t.part_grow, .8)))
	mass = (1.0 + w) * (1.0 + n * t.part_weight) * scale_ * scale_


func top_speed() -> float:
	var s := Content.stats(design)
	return Save.tune.max_speed * (1.0 + .05 * s[0]) * maxf(.6, 1.0 - parts.size() * Save.tune.part_slow) * (1.0 if big < 1.5 else .85)


func step(throttle: float, steer: float, btn: int, dt: float) -> void:
	var t := Save.tune
	var mods: Dictionary = game.mods
	var pressed := btn & ~buttons
	buttons = btn
	prev_pos = position
	wall_bounce = mods.wall
	for k in ["dash_t", "dash_cd", "brace_t", "brace_cd", "stun_t", "protect_t", "rocket_t", "bubble_t", "scramble_t", "jam_t"]:
		if self[k] > 0.0:
			self[k] = maxf(0.0, self[k] - dt)
	refresh_stats()
	if scramble_t > 0.0:
		steer = -steer
	var g: float = t.gravity * mods.gravity
	if bubble_t > 0.0:
		_float_in_bubble(throttle, steer, pressed, g, dt)
		return
	var control := 1.0 if stun_t <= 0.0 else .25
	var fwd := forward()
	var side := Vector3(-fwd.z, 0, fwd.x)
	var vf := vel.dot(fwd)
	var vs := vel.dot(side)
	var stat: Array = Content.stats(design)
	var top := top_speed()
	if jam_t > 0.0: top *= .45
	if charge > 0.0: top *= .6
	if rocket_t > 0.0: top = 31.0
	var air := .6 if floating else (1.0 if grounded else .35)
	# throttle
	if rocket_t > 0.0:
		vf = move_toward(vf, top, 70.0 * dt)
	elif absf(throttle) > .05:
		var goal := throttle * top * (1.0 if throttle > 0.0 else .75)
		var same := vf * goal >= 0.0
		if same and absf(vf) > absf(goal):
			vf = move_toward(vf, goal, (4.0 if dash_t > 0.0 else 16.0) * dt)   # over top speed: bleed off gently
		else:
			vf = move_toward(vf, goal, (t.accel if same else t.brake) * control * air * dt * clampf(.55 + .45 * mods.grip, 0, 1))
	else:
		vf *= exp(-t.drag * dt * (1.0 if grounded and not floating else .3) * mods.grip)
	# sideways slip: this one number is most of the "slightly slippery" feel
	vs *= exp(-t.grip * (1.0 + .15 * stat[2]) * mods.grip * control * air * (.5 if charge > 0.0 else 1.0) * dt)
	var y := vel.y
	vel = fwd * vf + side * vs
	vel.y = y - g * dt
	# steering: turns even at a standstill, like a real bumper car
	var rate: float = t.turn * (1.0 + .035 * stat[2]) * (.72 + .28 * clampf(absf(vf) / 8.0, 0, 1)) * control * (.3 if rocket_t > 0.0 else 1.0) * (.65 if dash_t > 0.0 else 1.0)
	if vf < -1.0 and throttle < 0.0:
		steer = -steer
	spin *= exp(-3.2 * dt)
	yaw = wrapf(yaw - (steer * rate - spin) * dt, -PI, PI)
	# dash: hold to charge, let go to launch
	if btn & DASH and dash_cd <= 0.0 and stun_t <= 0.0:
		charge = minf(1.0, charge + dt / t.charge_time)
	elif charge > 0.0:
		vel += forward() * (t.dash_min + t.dash_power * charge)
		dash_t = .3 + .35 * charge
		dash_cd = t.dash_cd
		charge = 0.0
	if stun_t > 0.0:
		charge = 0.0
	if pressed & BRACE and brace_cd <= 0.0 and stun_t <= 0.0:
		brace_t = t.brace_time
		brace_cd = t.brace_cd + t.brace_time
	game.arena.affect(self, dt)
	var flat := Vector2(vel.x, vel.z).limit_length(44.0)
	vel = Vector3(flat.x, clampf(vel.y, -40, 26), flat.y)
	var hit := glide(dt)
	if hit > 6.0 and not game.replaying:
		game.on_wall_hit(self, hit)


func _float_in_bubble(throttle: float, steer: float, pressed: int, g: float, dt: float) -> void:
	if pressed & DASH:
		bubble_t = maxf(0.0, bubble_t - .45)
	charge = 0.0
	wall_bounce = 1.0
	vel += (Vector3(steer, 0, -throttle) * 3.0) * dt
	vel.y += (clampf(2.6 + radius - position.y, -1.0, 1.0) * 14.0 - vel.y * 1.5) * dt
	vel.x *= exp(-.5 * dt)
	vel.z *= exp(-.5 * dt)
	yaw += 1.5 * dt
	game.arena.affect(self, dt)
	glide(dt)


func get_state() -> PackedFloat32Array:
	return PackedFloat32Array([position.x, position.y, position.z, vel.x, vel.y, vel.z, yaw, spin, charge, dash_t, dash_cd, brace_t, brace_cd, stun_t, protect_t,
		rocket_t, bubble_t, scramble_t, jam_t, flags, buttons, big, (1.0 if grounded else 0.0) + (2.0 if floating else 0.0), wall_time])


func set_state(s: PackedFloat32Array, o := 0) -> void:
	position = Vector3(s[o], s[o + 1], s[o + 2])
	vel = Vector3(s[o + 3], s[o + 4], s[o + 5])
	yaw = s[o + 6]; spin = s[o + 7]; charge = s[o + 8]; dash_t = s[o + 9]; dash_cd = s[o + 10]
	brace_t = s[o + 11]; brace_cd = s[o + 12]; stun_t = s[o + 13]; protect_t = s[o + 14]; rocket_t = s[o + 15]
	bubble_t = s[o + 16]; scramble_t = s[o + 17]; jam_t = s[o + 18]; flags = int(s[o + 19]); buttons = int(s[o + 20]); big = s[o + 21]
	grounded = int(s[o + 22]) & 1 != 0
	floating = s[o + 22] > 1.5
	wall_time = s[o + 23]
