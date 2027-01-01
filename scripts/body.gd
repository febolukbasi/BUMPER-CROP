class_name Body
extends CharacterBody3D
## Anything that moves and can be bumped: cars, balls, ducks, geese. Always a sphere, always arcade.
## Moves with Jolt sweeps, but all bouncing is ours, so the host and a predicting client get the same answer.

const FLOOR_LAYER := 1
const WALL_LAYER := 2

var game: Game
var vel := Vector3.ZERO
var radius := 1.0
var mass := 1.0
var wall_bounce := .75
var floor_bounce := 0.0
var grounded := false
var floating := false   # set by the arena while in water
var floor_normal := Vector3.UP
var wall_time := 9.0   # seconds since the last wall bounce, for trick shots
var prev_pos := Vector3.ZERO
var _shape := SphereShape3D.new()


func _init() -> void:
	var cs := CollisionShape3D.new()
	cs.shape = _shape
	add_child(cs)
	collision_layer = 0
	collision_mask = FLOOR_LAYER | WALL_LAYER
	safe_margin = .02


func set_radius(r: float) -> void:
	if absf(r - radius) < .001 and _shape.radius == r:
		return
	position.y += r - radius
	prev_pos.y += r - radius
	radius = r
	_shape.radius = r


func teleport(p: Vector3) -> void:
	position = p
	prev_pos = p


## Returns the strongest wall hit speed this step.
func glide(dt: float) -> float:
	if position.y > 16.0: vel.y = minf(vel.y, 0.0)   # the sky has a lid, well below the top of the walls
	var motion := vel * dt
	var hit := 0.0
	grounded = false
	wall_time += dt
	# Over a hole the floor simply stops existing for this body, and it stays gone once sunk in, or the slab would squeeze it out sideways.
	collision_mask = WALL_LAYER if position.y < 0.0 or game.arena.hole_at(position) else FLOOR_LAYER | WALL_LAYER
	for i in 4:
		var c := move_and_collide(motion)
		if not c:
			break
		var n := c.get_normal()
		var into := -vel.dot(n)
		if n.y > .55:
			grounded = true
			floor_normal = n
			var b := floor_bounce if into > 3.0 else 0.0
			vel += n * maxf(into, 0.0) * (1.0 + b)
			motion = c.get_remainder().slide(n)
		else:
			if into > 0.0:
				hit = maxf(hit, into)
				vel += n * into * (1.0 + (wall_bounce if into > 2.0 else 0.0))
				wall_time = 0.0
			motion = c.get_remainder().slide(n)
	return hit
