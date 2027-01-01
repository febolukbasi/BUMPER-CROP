class_name Cam
extends Camera3D
## Third person behind the car, or first person from the driver's seat. One button swaps them.

var game: Game
var first := false
var _yaw := 0.0
var _pos := Vector3.ZERO
var _dist := 7.0
var _kick := 0.0
var _noise := 0.0
var _watch := 0


func _ready() -> void:
	first = Save.settings.first_person
	near = .16
	far = 220.0
	current = true


func toggle() -> void:
	first = not first
	Save.settings.first_person = first


func _process(dt: float) -> void:
	if not game or game.arena.key == "": return
	var s: Dictionary = Save.settings
	_noise += dt * 34.0
	var car: Car = game.cars.get(game.my_car)
	if game.clip_time >= 0.0:
		_orbit(game.best_hit.pos, 7.5, 2.8, dt)
		return
	if game.phase in ["wheel", "results"] or not car or not car.look:
		if car and car.look: car.look.set_first_person(false)
		_orbit(car.look.position if car and game.phase == "results" else Vector3.ZERO, 9.0 if game.phase == "results" else game.arena.half * 1.15, 4.0 if game.phase == "results" else 15.0, dt)
		return
	var look := car.look
	if look.first_person != first: look.set_first_person(first)
	var speed := Vector2(car.vel.x, car.vel.z).length()
	_kick = lerpf(_kick, clampf((speed - 15.0) / 16.0, 0.0, 1.0) * s.motion, 1.0 - exp(-7.0 * dt))
	var jolt: float = Fx.shake * Fx.shake * s.shake * Save.tune.shake
	var wob := Vector3(sin(_noise * 1.1), sin(_noise * 1.37 + 2.0), sin(_noise * .9 + 4.0)) * jolt
	if first:
		var seat := look.cam_seat.global_transform
		global_position = seat.origin + wob * .18
		# Follow the seat's heading exactly, but only as much tilt as the motion setting allows.
		var tilt: Vector3 = look.chassis.rotation * .5 * s.motion
		global_basis = Basis.from_euler(Vector3(-.14 + tilt.x + wob.y * .05, look.rotation.y + look.chassis.rotation.y, tilt.z + wob.x * .06))
		_yaw = look.rotation.y
		_pos = look.position
		fov = s.fov_first + 9.0 * _kick
	else:
		_yaw = lerp_angle(_yaw, look.rotation.y, 1.0 - exp(-6.0 * dt))
		_pos = _pos.lerp(look.position, 1.0 - exp(-18.0 * dt)) if _pos.distance_to(look.position) < 14.0 else look.position
		var size := car.radius
		_dist = lerpf(_dist, Save.tune.cam_dist * (.45 + .55 * size) + car.parts.size() * .06, 1.0 - exp(-3.0 * dt))
		var back := Vector3(sin(_yaw), 0, cos(_yaw))
		var want: Vector3 = _pos + back * _dist + Vector3.UP * Save.tune.cam_height * (.5 + .5 * size)
		# stay inside the arena walls
		var lim := game.arena.half + 1.5
		want.x = clampf(want.x, -lim, lim)
		want.z = clampf(want.z, -lim, lim)
		global_position = want + wob * .35
		look_at(_pos + Vector3.UP * 1.3 * size - back * 2.2, Vector3.UP)
		rotate_object_local(Vector3.FORWARD, wob.x * .03)
		fov = s.fov + 10.0 * _kick


func _orbit(at: Vector3, dist: float, height: float, dt: float) -> void:
	_yaw += dt * .25
	var p := at + Vector3(sin(_yaw) * dist, height, cos(_yaw) * dist)
	if dist < game.arena.half:   # close-ups stay inside the walls
		p.x = clampf(p.x, -game.arena.half, game.arena.half)
		p.z = clampf(p.z, -game.arena.half, game.arena.half)
	global_position = p
	look_at(at + Vector3.UP, Vector3.UP)
	fov = 65.0
	_pos = at
