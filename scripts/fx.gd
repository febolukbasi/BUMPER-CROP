extends Node
## Autoload. Sound, music, stars, puffs, shake and floating words. Purely cosmetic, so headless runs skip it.

const MAX_WORDS := 14
var off := DisplayServer.get_name() == "headless"
var shake := 0.0
var world: Node3D
var _sounds := {}
var _players: Array[AudioStreamPlayer3D] = []
var _ui: AudioStreamPlayer
var _music: Array[AudioStreamPlayer] = []
var _bursts: Array[CPUParticles3D] = []
var _next_burst := 0
var _next_player := 0
var _words: Array[Label3D] = []
var _star: ArrayMesh
var _puff: Mesh
var intensity := 0.0   # 0..2, how many music layers are in


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	if off:
		return
	for f in DirAccess.get_files_at("res://assets/audio"):
		f = f.trim_suffix(".import").trim_suffix(".remap")
		if f.ends_with(".wav") and not _sounds.has(f.get_basename()):
			_sounds[f.get_basename()] = load("res://assets/audio/" + f)
	for i in 24:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 14.0
		p.max_db = 2.0
		p.attenuation_filter_cutoff_hz = 20500
		add_child(p)
		_players.append(p)
	_ui = AudioStreamPlayer.new()
	_ui.bus = "Sound"
	_ui.max_polyphony = 6
	add_child(_ui)
	for i in 3:
		var m := AudioStreamPlayer.new()
		var s: AudioStreamWAV = _sounds["music%d" % i]
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = s.data.size() / 2
		m.stream = s
		m.bus = "Music"
		m.volume_db = -60
		add_child(m)
		_music.append(m)
	for m in _music:
		m.play()
	_star = _make_star()
	_puff = Toy.mesh([["ball", "ffffff", Vector3.ZERO, Vector3.ONE]])
	for i in 28:
		var b := CPUParticles3D.new()
		b.emitting = false
		b.one_shot = true
		b.explosiveness = .95
		b.local_coords = false
		b.material_override = StandardMaterial3D.new()
		b.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		b.material_override.vertex_color_use_as_albedo = true
		b.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.scale_amount_curve = Curve.new()
		b.scale_amount_curve.add_point(Vector2(0, .4))
		b.scale_amount_curve.add_point(Vector2(.15, 1))
		b.scale_amount_curve.add_point(Vector2(1, 0))
		b.angle_max = 360
		b.angular_velocity_max = 400
		b.angular_velocity_min = -400
		b.spread = 180
		add_child(b)
		_bursts.append(b)


func _process(dt: float) -> void:
	shake = move_toward(shake, 0.0, dt * (1.4 + shake * 2.0))
	for l in _words:
		if is_instance_valid(l) and l.is_inside_tree(): _fit(l)
	for i in _music.size():
		var want := 0.0 if intensity >= i else -60.0
		_music[i].volume_db = move_toward(_music[i].volume_db, want, dt * (90.0 if want == 0.0 else 30.0))


func play(name: String, pos := Vector3.INF, pitch := 1.0, db := 0.0, bus := "Sound") -> void:
	if off or not _sounds.has(name):
		return
	if pos == Vector3.INF:
		_ui.stream = _sounds[name]
		_ui.pitch_scale = pitch
		_ui.volume_db = db
		_ui.play()
		return
	_next_player = (_next_player + 1) % _players.size()
	var p := _players[_next_player]
	p.stream = _sounds[name]
	p.position = pos
	p.pitch_scale = pitch * randf_range(.94, 1.06)
	p.volume_db = db
	p.bus = bus
	p.play()


func add_shake(amount: float, pos: Vector3) -> void:
	if off or not world:
		return
	var cam := world.get_viewport().get_camera_3d()
	if cam:
		shake = minf(1.2, maxf(shake, amount * clampf(1.4 - cam.global_position.distance_to(pos) / 32.0, 0, 1)))


func _burst(mesh: Mesh, pos: Vector3, count: int, color: Color, speed: float, size: float, life: float, grav: float) -> void:
	if off:
		return
	_next_burst = (_next_burst + 1) % _bursts.size()
	var b := _bursts[_next_burst]
	b.mesh = mesh
	b.amount = count
	b.position = pos
	b.material_override.albedo_color = color
	b.initial_velocity_min = speed * .4
	b.initial_velocity_max = speed
	b.scale_amount_min = size * .6
	b.scale_amount_max = size
	b.lifetime = life
	b.gravity = Vector3.DOWN * grav
	b.restart()


func stars(pos: Vector3, count := 10, color := Color("ffe14d"), speed := 9.0) -> void:
	_burst(_star, pos, count, color, speed, .55, .7, 12.0)


func puff(pos: Vector3, count := 6, color := Color.WHITE, size := .55, speed := 3.0) -> void:
	_burst(_puff, pos, count, color, speed, size, .55, -1.5)


func word(text: String, pos: Vector3, color := Color("ffe14d"), size := 1.0, time := .9) -> void:
	if off or not is_instance_valid(world):
		return
	_words = _words.filter(func(w: Variant) -> bool: return is_instance_valid(w))
	for w: Label3D in _words:   # the newest word wins its spot, or they pile up unreadable
		if w.position.distance_to(pos) < 4.0: w.queue_free()
	if _words.size() >= MAX_WORDS:
		_words.pop_front().queue_free()
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 10
	l.outline_render_priority = 9
	l.font_size = 150
	l.outline_size = 44
	l.modulate = color
	l.outline_modulate = Color("21143d")
	l.set_meta("size", .009 * size * Save.settings.text)
	_fit(l)
	l.position = pos
	l.scale = Vector3.ONE * .2
	l.rotation.z = randf_range(-.25, .25)
	world.add_child(l)
	_words.append(l)
	var t := l.create_tween()
	t.tween_property(l, "scale", Vector3.ONE * 1.25, .1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "scale", Vector3.ONE, .12)
	t.parallel().tween_property(l, "position:y", pos.y + 1.6, time)
	t.tween_property(l, "modulate:a", 0.0, .2)
	t.parallel().tween_property(l, "outline_modulate:a", 0.0, .2)
	t.tween_callback(l.queue_free)


## Keeps words readable: never wallpaper when close, never specks when far.
func _fit(l: Label3D) -> void:
	var cam := world.get_viewport().get_camera_3d()
	l.pixel_size = l.get_meta("size") * (clampf(cam.global_position.distance_to(l.position) / 12.0, .18, 1.5) if cam else 1.0)


func _make_star() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_normal(Vector3.BACK)
	s.set_color(Color.WHITE)
	for i in 10:
		for k in [-1, i, i + 1]:
			var r := .5 if k % 2 == 0 else .22
			s.add_vertex(Vector3.ZERO if k < 0 else Vector3(sin(TAU * k / 10.0), cos(TAU * k / 10.0), 0) * r)
	return s.commit()
