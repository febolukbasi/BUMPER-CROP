class_name Garage
extends Node3D
## The turntable behind the menus, and the editor for your cart and character.

const LABELS := {"body": "Body", "bumper": "Bumper", "wheels": "Wheels", "engine": "Engine", "flag": "Flag", "lights": "Lights", "kind": "Who", "shape": "Shape", "face": "Face", "hair": "Hair", "clothes": "Clothes", "hat": "Hat", "glasses": "Glasses"}

var look: CarLook
var _car: Car
var _game: Game
var _cam := Camera3D.new()
var _root: Control
var _back: Callable
var _stats: Label
var _tab := 0
var _x := -2.0
var _spin := 0.0


func _ready() -> void:
	# A tiny stand-in match, so the garage shows cars with exactly the code the game uses.
	_game = Game.new()
	_game.set_process(false)
	_game.set_physics_process(false)
	add_child(_game)
	_car = Car.new()
	_car.game = _game
	_game.add_child(_car)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("7a5be0")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("d8c8ff")
	env.environment.ambient_light_energy = .45
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 40, 0)
	sun.light_energy = .74
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 25
	add_child(sun)
	add_child(Toy.node([["cyl", "ffd21f", Vector3(0, -.25, 0), Vector3(5.4, .5, 5.4)], ["cyl", "ff5d8f", Vector3(0, -.6, 0), Vector3(6.2, .5, 6.2)], ["cyl", "5b3fc0", Vector3(0, -1.2, 0), Vector3(60, .8, 60)]]))
	_cam.fov = 42
	add_child(_cam)
	_cam.current = true


func aim(x: float) -> void:
	_x = x


func show_design(d: Dictionary) -> void:
	_car.design = d
	_car.refresh_stats()
	if not look:
		look = CarLook.new()
		add_child(look)
	look.setup(_car)
	look.tag.visible = false


func _process(dt: float) -> void:
	_spin += dt * .5
	_cam.position = _cam.position.lerp(Vector3(_x, 2.6, 9.0), 1.0 - exp(-6.0 * dt)) if _cam.position != Vector3.ZERO else Vector3(_x, 2.6, 9.0)
	_cam.look_at(Vector3(_x, 1.15, 0))
	_car.grounded = false
	if look: look.update(Vector3.UP * _car.radius, PI + .5 * sin(_spin) + .35, sin(_spin * 1.7) * .6, dt)


func _change(k: String, v: Variant) -> void:
	Save.design[k] = v
	show_design(Save.design)
	_show_stats()


func build_ui(root: Control, back: Callable) -> void:
	_root = root
	_back = back
	for c in root.get_children():
		root.remove_child(c)
		c.queue_free()
	var v := VBoxContainer.new()
	v.position = Vector2(50, 30)
	v.custom_minimum_size.x = 800
	v.add_theme_constant_override("separation", 7)
	root.add_child(v)
	var tabs := UI.row([UI.label("Garage", 54, UI.YELLOW)])
	for i in 2: tabs.add_child(UI.button(["Cart", "Character"][i], func() -> void:
		_tab = i
		build_ui(root, back), UI.YELLOW if _tab == i else UI.CREAM))
	v.add_child(tabs)
	var d := Save.design
	if _tab == 0:
		for s: String in Content.CART: _picker(v, s, Content.CART[s])
		_colors(v, "Paint", "paint")
		_colors(v, "Second paint", "paint2")
		_choice(v, "Pattern", "pattern", Content.PATTERNS)
		_choice(v, "Stickers", "sticker", Content.STICKERS.map(func(s: String) -> String: return s if s != "" else "None"))
		_choice(v, "Underglow", "glow", Content.GLOWS)
		_colors(v, "Glow color", "glow_color")
	else:
		for s: String in Content.CHAR: _picker(v, s, Content.CHAR[s])
		_colors(v, "Skin / fur / tin", "skin")
		_colors(v, "Clothes color", "cloth")
		_colors(v, "Hair color", "hair_color")
		var voices := Content.VOICES.keys()
		_line(v, "Voice", UI.options(voices, voices.find(d.voice), func(i: int) -> void:
			_change("voice", voices[i])
			Fx.play("scream", Vector3.INF, Content.VOICES[voices[i]], -6.0)))
		_line(v, "Horn", UI.options(Content.HORNS, d.horn, func(i: int) -> void:
			_change("horn", i)
			Fx.play("horn%d" % i)))
		_line(v, "Victory dance", UI.options(Content.DANCES, d.dance, func(i: int) -> void:
			_change("dance", i)
			look.dance_t = 3.0))
	_stats = UI.label("", 26, Color("8eff9a"))
	v.add_child(_stats)
	_show_stats()
	var done := UI.button("Done", back, Color("8eff9a"), 32)
	v.add_child(UI.row([done, UI.button("Random Me!", _random_me, UI.PINK.lightened(.4), 32)]))
	done.grab_focus()
	# saved designs
	var g := VBoxContainer.new()
	g.position = Vector2(1480, 40)
	g.custom_minimum_size.x = 400
	root.add_child(g)
	g.add_child(UI.label("Saved designs", 32, UI.YELLOW))
	for n: String in Save.garage:
		var load_ := UI.button(n, func() -> void:
			Save.design = Save.garage[n].duplicate()
			show_design(Save.design)
			build_ui(root, back))
		load_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(UI.row([load_, UI.button("X", func() -> void:
			Save.garage.erase(n)
			Save.store()
			build_ui(root, back))]))
	if Save.garage.size() < 8:
		var e := LineEdit.new()
		e.placeholder_text = "Name this design"
		e.max_length = 16
		e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(UI.row([e, UI.button("Save", func() -> void:
			var n := e.text.strip_edges()
			if n == "": n = "Design %d" % (Save.garage.size() + 1)
			Save.garage[n] = Save.design.duplicate()
			Save.store()
			build_ui(root, back))]))
	g.add_child(UI.label("Finish matches to unlock more,\nor unlock everything in Settings.", 18, Color("e6dcff")))


func _random_me() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var d := Content.random_design(rng)
	for s: String in LABELS:   # only from what you own
		var all: Dictionary = Content.CART[s] if Content.CART.has(s) else Content.CHAR[s]
		if not Save.is_unlocked(s, d[s]): d[s] = all.keys().filter(func(o: String) -> bool: return Save.is_unlocked(s, o)).pick_random()
	d.skin = Content.CHAR.kind[d.kind].skin
	Save.design = d
	show_design(d)
	look._squash_v = -9.0
	Fx.play("horn%d" % d.horn)
	build_ui(_root, _back)


func _line(v: VBoxContainer, text: String, c: Control) -> void:
	var l := UI.label(text, 24)
	l.custom_minimum_size.x = 230
	c.custom_minimum_size.x = 440
	v.add_child(UI.row([l, c]))


func _picker(v: VBoxContainer, slot: String, options: Dictionary) -> void:
	var keys := options.keys()
	var names := []
	for k: String in keys:
		var t: String = options[k].name
		if options[k].has("s"):
			var s: Array = options[k].s
			var bits := []
			for i in 3:
				if s[i] != 0: bits.append("%+d %s" % [s[i], ["speed", "weight", "grip"][i]])
			t += "   (" + (", ".join(bits) if not bits.is_empty() else "balanced") + ")"
		names.append(t if Save.is_unlocked(slot, k) else t + "  [locked]")
	var o := UI.options(names, keys.find(Save.design[slot]), func(i: int) -> void:
		if slot == "kind": Save.design.skin = Content.CHAR.kind[keys[i]].skin
		_change(slot, keys[i]))
	for i in keys.size(): o.set_item_disabled(i, not Save.is_unlocked(slot, keys[i]))
	_line(v, LABELS[slot], o)


func _choice(v: VBoxContainer, text: String, key: String, names: Array) -> void:
	_line(v, text, UI.options(names, Save.design[key], func(i: int) -> void: _change(key, i)))


func _colors(v: VBoxContainer, text: String, key: String) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 3)
	for p: String in Content.PAINTS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(33, 33)
		for s in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(s, UI.box(Color(p), 9, 3, 0))
		b.pressed.connect(func() -> void:
			Fx.play("pop")
			_change(key, p))
		h.add_child(b)
	_line(v, text, h)


func _show_stats() -> void:
	var s := Content.stats(Save.design)
	var bar := func(n: int) -> String: return "%+d" % n if n != 0 else "0"
	_stats.text = "Speed %s     Weight %s     Grip %s" % [bar.call(s[0]), bar.call(s[1]), bar.call(s[2])]
