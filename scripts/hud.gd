class_name Hud
extends Control
## In-game screen: timer, scores, ability slots, warnings, twist wheel, chat and results.

signal leave
signal rematch
signal to_room

var game: Game
var cam: Cam
var _chat := VBoxContainer.new()
var _chat_edit := LineEdit.new()
var _results: PanelContainer
var _font: Font
var _wheel_from := 0.0
var _behind := 0.0
var _behind_side := 0.0
var _wheel_tick := 0
var unlocked := []


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = UI.theme()
	_font = get_theme_default_font()
	_chat.position = Vector2(24, 640)
	_chat.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_chat)
	_chat_edit.position = Vector2(24, 930)
	_chat_edit.size = Vector2(520, 50)
	_chat_edit.max_length = 80
	_chat_edit.placeholder_text = "Say something silly..."
	_chat_edit.visible = false
	_chat_edit.text_submitted.connect(func(t: String) -> void:
		if t.strip_edges() != "":
			if Net.host: game.ev("chat", [game.my_car, t.strip_edges().left(80)])
			else: Net.send(1, "chat", [t])
		_close_chat())
	add_child(_chat_edit)
	game.chat.connect(add_line)
	game.finished.connect(_show_results)


func _close_chat() -> void:
	_chat_edit.text = ""
	_chat_edit.release_focus()
	_chat_edit.visible = false


func add_line(text: String, color: Color) -> void:
	var l := UI.label(text, 22, color)
	_chat.add_child(l)
	if _chat.get_child_count() > 7: _chat.get_child(0).queue_free()
	var t := l.create_tween()
	t.tween_interval(7.0)
	t.tween_property(l, "modulate:a", 0.0, 1.0)
	t.tween_callback(l.queue_free)


func _unhandled_input(e: InputEvent) -> void:
	if _chat_edit.visible:
		if e.is_action_pressed("pause"):
			_close_chat()
			get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("camera"): cam.toggle()
	elif e.is_action_pressed("chat") and not _results:
		_chat_edit.visible = true
		_chat_edit.grab_focus()
		get_viewport().set_input_as_handled()
	for i in 4:
		if e.is_action_pressed("emote%d" % (i + 1)):
			if Net.host: game.ev("emote", [game.my_car, i])
			else: Net.send(1, "emote", [i])


func _process(dt: float) -> void:
	_watch_back(dt)
	if _results and game.phase != "results":
		_results.queue_free()
		_results = null
	queue_redraw()


## Finds whoever is charging at you from outside your view.
func _watch_back(dt: float) -> void:
	_behind = maxf(0.0, _behind - dt * 1.6)
	var me: Car = game.cars.get(game.my_car)
	if not me or me.has(Car.GHOST) or game.phase != "play": return
	for o: Body in game.active_cars() + game.things.values().filter(func(t: Thing) -> bool: return t.kind in ["fist", "cup", "bubble"] and t.data.owner != me.id):
		if o == me or o is Car and not game.enemies(me, o): continue
		var d := o.position - me.position
		var dist := d.length()
		var closing := (me.vel - o.vel).dot(d / maxf(dist, .01))
		var ahead := d.normalized().dot(me.forward())
		if ahead < (.35 if cam.first else -.3) and closing > 7.0 and dist < 4.0 + closing * .7:
			if _behind <= 0.0: Fx.play("warn", Vector3.INF, 1.1, -7.0)
			_behind = 1.0
			_behind_side = d.normalized().dot(Vector3(cos(me.yaw), 0, -sin(me.yaw)))


# ================================================================ drawing

func _text(t: String, pos: Vector2, px: int, color := Color.WHITE, center := true, outline := -1) -> void:
	px = UI.size(px)
	var w := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var p := pos - Vector2(w * .5 if center else 0.0, -px * .35)
	draw_string_outline(_font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, outline if outline >= 0 else maxi(8, px / 4), UI.INK)
	draw_string(_font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func _panel(r: Rect2, c: Color, radius := 16, border := 4) -> void:
	draw_style_box(UI.box(c, radius, border, 0), r)


func _draw() -> void:
	if game.arena.key == "": return
	var w := size.x
	var h := size.y
	if game.phase == "wheel":
		_draw_wheel(w, h)
		return
	if game.phase == "results":
		if game.clip_time >= 0.0: _text("FUNNIEST HIT - INSTANT REPLAY", Vector2(w * .5, h - 60), 44, UI.YELLOW)
		return
	var m: Dictionary = Content.MODES[game.mode]
	var me: Car = game.cars.get(game.my_car)
	# top bar
	if game.phase_t < 1e6 and game.phase == "play":
		var s := int(ceilf(game.phase_t))
		_text("%d:%02d" % [s / 60, s % 60], Vector2(w * .5, 46), 56, Color("ff8a7a") if s <= 10 else Color.WHITE)
	var twist := "  +  ".join(game.twists.map(func(t: String) -> String: return Content.TWISTS[t].name))
	_text(m.name + ("   |   " + twist if twist != "" else ""), Vector2(w * .5, 92), 24, UI.YELLOW)
	if game.use_teams:
		for i in 2:
			var x := w * .5 + (-170 if i == 0 else 110)
			_panel(Rect2(x, 16, 60, 60), Save.color(i))
			_text(str(game.team_score[i]), Vector2(x + 30, 46), 40)
	if game.mode == "goose": _text("GOOSE PATIENCE: %d" % int(ceilf(game.goose_t)), Vector2(w * .5, 130), 34, Color("ff5d5d") if game.goose_t < 5.0 else Color.WHITE)
	_draw_scores(h)
	_draw_markers(w, h, me)
	if me: _draw_mine(w, h, me)
	if game.banner[1] > 0.0:
		var k: float = game.banner[1]
		_text(game.banner[0], Vector2(w * .5, h * .27), int(74 * (1.0 + maxf(0.0, .2 - k) * 2.0)), UI.YELLOW)
	if _behind > 0.0: _draw_behind(w, h)
	if Net.online and not Net.host: _text("%d ms" % int(Net.rtt * 1000), Vector2(w - 60, h - 24), 18, Color("c8c0e0"))


func _draw_scores(h: float) -> void:
	if game.mode == "just": return
	var list: Array = game.cars.values()
	list.sort_custom(func(a: Car, b: Car) -> bool: return a.score > b.score or (a.score == b.score and a.id < b.id))
	var y := 40.0
	for c: Car in list:
		var mine := c.id == game.my_car
		var col := Save.color(c.team if c.team >= 0 else c.color_i)
		_panel(Rect2(18, y - 19, 38, 38), col, 12, 3)
		_text(str(c.score), Vector2(37, y), 22)
		_text(c.nick + ("  (out)" if c.has(Car.GHOST) else ""), Vector2(66, y), 24 if mine else 21, UI.YELLOW if mine else Color(1, 1, 1, .55 if c.has(Car.GHOST) else 1.0), false)
		y += 43.0


func _draw_mine(w: float, h: float, me: Car) -> void:
	if me.has(Car.GHOST):
		_text("You're a ghost! Honk to say BOO.", Vector2(w * .5, h - 50), 32, Color("d8e8ff"))
		return
	var x := w * .5 - 330
	for i in 3:
		var r := Rect2(x + i * 224, h - 104, 212, 84)
		if i < me.abilities.size():
			var a: Dictionary = Content.ABILITIES[me.abilities[i][0]]
			var ready: bool = me.ability_cd[i] <= 0.0
			var c := Color(a.col)
			_panel(r, c if ready else c.darkened(.45), 18, 5)
			_text(a.name, r.position + Vector2(106, 30), 24)
			_text("x%d" % me.abilities[i][1], r.position + Vector2(178, 62), 22)
			if Content.COMBOS.has(me.abilities[i][0]) and me.abilities.any(func(b: Array) -> bool: return b[0] == Content.COMBOS[me.abilities[i][0]][0]):
				_text("COMBO!", r.position + Vector2(106, -12), 22, UI.YELLOW)
		else:
			_panel(r, Color(.13, .08, .24, .45), 18, 3)
		_text(["1", "2", "3"][i] if Input.get_connected_joypads().is_empty() else ["X", "Y", "B"][i], r.position + Vector2(24, 62), 22, UI.CREAM)
	# dash charge and brace
	var bar := Rect2(x, h - 134, 436, 16)
	draw_style_box(UI.box(Color(.13, .08, .24, .6), 8, 2, 0), bar)
	var fill: float = me.charge if me.charge > 0.0 else 1.0 - clampf(me.dash_cd / Save.tune.dash_cd, 0, 1)
	draw_style_box(UI.box(UI.PINK if me.charge > 0.0 else Color("7fe8ff"), 8, 0, 0), Rect2(bar.position + Vector2(2, 2), Vector2(maxf(14, 432 * fill), 12)))
	var brace := Rect2(x + 448, h - 134, 212, 16)
	draw_style_box(UI.box(Color(.13, .08, .24, .6), 8, 2, 0), brace)
	draw_style_box(UI.box(Color("ffffff") if me.brace_t > 0.0 else Color("8eff9a"), 8, 0, 0), Rect2(brace.position + Vector2(2, 2), Vector2(maxf(14, 208 * (1.0 - clampf(me.brace_cd / (Save.tune.brace_cd + Save.tune.brace_time), 0, 1))), 12)))
	_text("DASH", bar.position + Vector2(40, -14), 18)
	_text("BRACE", brace.position + Vector2(40, -14), 18)
	if game.mode == "crop":
		var value := 0
		for p: Array in me.parts: value += 1 + mini(4, int((game.clock - p[2]) / 9.0))
		_text("Pile: %d part%s, worth %d" % [me.parts.size(), "" if me.parts.size() == 1 else "s", value], Vector2(w * .5, h - 178), 28, Color("8eff9a"))
	elif game.mode == "goose" and me.has(Car.HOT): _text("YOU HAVE THE GOOSE! BUMP SOMEONE!", Vector2(w * .5, h * .68), 44, Color("ff8a7a"))
	if me.bubble_t > 0.0: _text("MASH DASH!", Vector2(w * .5, h * .6), 54, Color("7fe8ff"))
	elif me.scramble_t > 0.0: _text("SCRAMBLED STEERING", Vector2(w * .5, h * .74), 32, Color("ffc23d"))


## Labels for things worth finding, pinned to the screen edge when out of view.
func _draw_markers(w: float, h: float, me: Car) -> void:
	var list := []
	if game.mode == "crop" and game.truck: list.append([game.truck.position + Vector3.UP * 4, "TRUCK", Color("8eff9a")])
	for t: Thing in game.things.values():
		if t.kind == "ball": list.append([t.show_pos, "BALL", Color.WHITE])
	for c: Car in game.cars.values():
		if c.has(Car.HOT) and c != me and c.look: list.append([c.look.position + Vector3.UP * 3.5, "GOOSE!", Color("ff8a7a")])
	for l: Array in list:
		var back := cam.is_position_behind(l[0])
		var p := cam.unproject_position(l[0])
		if back: p = Vector2(w - p.x, h)
		var inside := Rect2(60, 130, w - 120, h - 340).has_point(p) and not back
		if inside: continue
		p = Vector2(clampf(p.x, 90, w - 90), clampf(p.y, 150, h - 220))
		var dir := (p - Vector2(w, h) * .5).normalized()
		var tip := p + dir * 44
		var n := Vector2(-dir.y, dir.x) * 15
		draw_colored_polygon(PackedVector2Array([tip + dir * 5, p + dir * 15 + n * 1.5, p + dir * 15 - n * 1.5]), UI.INK)
		draw_colored_polygon(PackedVector2Array([tip, p + dir * 19 + n, p + dir * 19 - n]), l[2])
		_text(l[1], p, 24, l[2])


func _draw_behind(w: float, h: float) -> void:
	var a := clampf(_behind * 1.4, 0, 1)
	if Save.settings.flashes: a *= .7 + .3 * sin(Time.get_ticks_msec() * .025)
	var c := Color(1, .25, .25, a)
	var x := w * .5 + clampf(_behind_side, -1, 1) * w * .38
	var y := h - 235.0
	var s := 46.0 if cam.first else 30.0
	for i in 2:
		var o := Vector2(x, y - i * s * .8)
		draw_colored_polygon(PackedVector2Array([o + Vector2(0, -s * .2), o + Vector2(s * 1.5, s), o + Vector2(s * .8, s), o + Vector2(0, s * .4), o + Vector2(-s * .8, s), o + Vector2(-s * 1.5, s)]), c)
	_text("BEHIND YOU!" if absf(_behind_side) < .6 else ("ON YOUR RIGHT!" if _behind_side > 0 else "ON YOUR LEFT!"), Vector2(clampf(x, 200, w - 200), y + s + 26), 42 if cam.first else 28, Color(1, .85, .8, a))
	if cam.first:
		draw_rect(Rect2(0, 0, w, h), Color(1, .2, .2, a * .5), false, 16)


func _draw_wheel(w: float, h: float) -> void:
	var info := game.round_info
	_text(Content.MODES[game.mode].name.to_upper(), Vector2(w * .5, 80), 84, UI.YELLOW)
	_text("%s  -  Round %d of %d" % [Content.ARENAS[info.arena].name, info.index + 1, info.count], Vector2(w * .5, 150), 34)
	_text(Content.MODES[game.mode].tip, Vector2(w * .5, 196), 28, Color("d8ccff"))
	if info.twists.is_empty():
		_text("No twist this time. Suspicious.", Vector2(w * .5, h * .55), 44)
		return
	var keys := Content.TWISTS.keys()
	var n := keys.size()
	var t := clampf((Rounds.WHEEL_TIME - game.phase_t) / 2.9, 0.0, 1.0)
	var eased := 1.0 - pow(1.0 - t, 3.0)
	var goal: int = keys.find(info.twists[0])
	var c := Vector2(w * .5, h * .56)
	var r := 250.0
	# the pointer is at the top, so turn the winning slice up there
	var turn := -PI / 2 - (goal + .5) * TAU / n - TAU * 4.0 * (1.0 - eased)
	draw_circle(c, r + 20, UI.INK)
	for i in n:
		var a := turn + i * TAU / n
		var pts := PackedVector2Array([c])
		for k in 7: pts.append(c + Vector2.from_angle(a + TAU / n * k / 6.0) * r)
		draw_colored_polygon(pts, Color.from_hsv(float(i) / n, .62, 1.0 if i % 2 else .86))
		draw_set_transform(c, a + TAU / n * .5)
		var label: String = Content.TWISTS[keys[i]].name
		var px := 19
		draw_string_outline(_font, Vector2(62, 7), label, HORIZONTAL_ALIGNMENT_RIGHT, r - 76, px, 7, UI.INK)
		draw_string(_font, Vector2(62, 7), label, HORIZONTAL_ALIGNMENT_RIGHT, r - 76, px)
		draw_set_transform(Vector2.ZERO)
	draw_circle(c, 44, UI.INK)
	draw_circle(c, 36, UI.YELLOW)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-34, -r - 42), c + Vector2(34, -r - 42), c + Vector2(0, -r + 26)]), UI.INK)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-22, -r - 34), c + Vector2(22, -r - 34), c + Vector2(0, -r + 10)]), UI.PINK)
	var tick := int(floorf((turn + 100.0 * TAU) / (TAU / n)))
	if tick != _wheel_tick:
		_wheel_tick = tick
		if t < .97: Fx.play("tick", Vector3.INF, 1.0, -6.0)
	if t >= 1.0:
		var y := h - 130.0
		for k: String in info.twists:
			_text(Content.TWISTS[k].name.to_upper() + "!", Vector2(w * .5, y), 58, UI.YELLOW)
			_text(Content.TWISTS[k].tip, Vector2(w * .5, y + 46), 28)
			y -= 104.0


# ================================================================ results

func _show_results() -> void:
	if game.mode != "just": unlocked = Save.unlock_some()
	_close_chat()
	_results = PanelContainer.new()
	_results.set_anchors_preset(PRESET_CENTER_LEFT)
	_results.position = Vector2(40, 60)
	_results.custom_minimum_size = Vector2(640, 0)
	var v := VBoxContainer.new()
	_results.add_child(v)
	var r := game.results
	var names: Array = r.winners.map(func(id: int) -> String: return game.cars[id].nick if game.cars.has(id) else "?")
	var title := "NOBODY WINS!" if names.is_empty() else (", ".join(names.slice(0, 4)) + (" WIN!" if names.size() > 1 else " WINS!"))
	var head := UI.label(title, 44, UI.YELLOW)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(head)
	if not r.teams.is_empty(): v.add_child(UI.label("Team score  %d : %d" % [r.teams[0], r.teams[1]], 30))
	var ids: Array = r.scores.keys()
	ids.sort_custom(func(a: int, b: int) -> bool: return r.scores[a] > r.scores[b])
	v.add_child(UI.label("   ".join(ids.filter(func(id: int) -> bool: return game.cars.has(id)).slice(0, 4).map(func(id: int) -> String: return "%s %d" % [game.cars[id].nick, r.scores[id]])), 22, Color("d8ccff")))
	for a: Array in r.awards:
		if not game.cars.has(a[1]): continue
		v.add_child(UI.row([UI.label(a[0], 28, Color("8eff9a")), UI.label(game.cars[a[1]].nick, 28, Save.color(game.cars[a[1]].color_i).lightened(.2))]))
		v.add_child(UI.label("     " + a[2], 20, Color("d8ccff")))
	if not unlocked.is_empty():
		var u := UI.label("Unlocked: " + ", ".join(unlocked), 22, UI.YELLOW)
		u.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(u)
	if Net.host:
		var again := UI.button("Rematch!", func() -> void: rematch.emit(), Color("8eff9a"), 34)
		v.add_child(UI.row([again, UI.button("Change game", func() -> void: to_room.emit(), UI.CREAM, 34)]))
		again.ready.connect(again.grab_focus)
	else:
		v.add_child(UI.label("Waiting for the host...", 26))
		v.add_child(UI.button("Leave", func() -> void: leave.emit()))
	add_child(_results)
