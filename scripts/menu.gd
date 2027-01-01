class_name Menu
extends CanvasLayer
## Title, room, settings and tuning screens. The garage has its own file.

var main: Node
var root := Control.new()
var _chat: VBoxContainer
var _lines := []
var _stage: Garage
var _where := "title"


func _init(m: Node) -> void:
	main = m


func _ready() -> void:
	root.theme = UI.theme()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func hide_all() -> void:
	_clear()
	if _stage: _stage.queue_free()
	_stage = null
	_where = "game"


func _clear() -> void:
	for c in root.get_children():
		root.remove_child(c)
		c.queue_free()
	_chat = null


func _backdrop() -> void:
	if not _stage:
		_stage = Garage.new()
		main.add_child(_stage)
	_stage.show_design(Save.design)


func refresh() -> void:
	match _where:
		"title": show_title()
		"room": show_room()


func back() -> void:
	match _where:
		"garage", "settings", "join":
			Save.store()
			if main.room.players.is_empty(): show_title()
			else: show_room()
		"room": main.quit_to_title()


func _column(x: float, y: float, w: float) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.position = Vector2(x, y)
	v.custom_minimum_size.x = w
	root.add_child(v)
	return v


func _focus(b: Control) -> void:
	b.ready.connect(b.grab_focus) if not b.is_inside_tree() else b.grab_focus()


# ================================================================ title

func show_title(error := "") -> void:
	_where = "title"
	main.room.players = []
	_backdrop()
	_clear()
	_stage.aim(-1.5)
	var v := _column(90, 60, 520)
	var t := UI.label("BUMPER\nCROP", 150, UI.YELLOW)
	t.add_theme_constant_override("line_spacing", -38)
	t.add_theme_constant_override("outline_size", 44)
	v.add_child(t)
	v.add_child(UI.label("Steal a bathtub. Now you have a bathtub.", 26))
	if error != "": v.add_child(UI.label(error, 26, Color("ff9a8a")))
	var name_edit := LineEdit.new()
	name_edit.text = Save.nick
	name_edit.max_length = 14
	name_edit.placeholder_text = "Your name"
	name_edit.text_changed.connect(func(s: String) -> void: Save.nick = s.strip_edges() if s.strip_edges() != "" else "Player")
	v.add_child(name_edit)
	var play := UI.button("Play with bots", func() -> void:
		Save.store()
		main.solo(), Color("8eff9a"), 36)
	v.add_child(play)
	v.add_child(UI.button("Host a room", func() -> void:
		Save.store()
		main.host_room(), UI.CREAM, 32))
	v.add_child(UI.button("Join a friend", _show_join, UI.CREAM, 32))
	v.add_child(UI.button("Garage", show_garage, UI.CREAM, 32))
	v.add_child(UI.row([UI.button("Settings", show_settings), UI.button("Quit", func() -> void:
		Save.store()
		main.get_tree().quit())]))
	_focus(play)


func _show_join() -> void:
	_where = "join"
	_clear()
	var v := _column(90, 260, 620)
	v.add_child(UI.label("Room code", 54, UI.YELLOW))
	var e := LineEdit.new()
	e.placeholder_text = "ABCD-EFGH"
	e.add_theme_font_size_override("font_size", UI.size(54))
	v.add_child(e)
	var go := func(_t := "") -> void:
		Net.join_room(e.text)
		if Net.online: v.add_child(UI.label("Knocking...", 28))
	e.text_submitted.connect(go)
	v.add_child(UI.row([UI.button("Join", go, Color("8eff9a"), 34), UI.button("Back", show_title, UI.CREAM, 34)]))
	_focus(e)


# ================================================================ room

func show_room() -> void:
	_where = "room"
	_backdrop()
	_clear()
	_stage.aim(-3.2 if Net.online else -2.4)
	var cfg: Dictionary = main.room.cfg
	var host: bool = Net.host
	var v := _column(60, 50, 760)
	v.add_child(UI.label("Room" if Net.online else "Play with bots", 60, UI.YELLOW))
	if Net.online and host:
		var codes := UI.row([UI.label("Same Wi-Fi: " + Net.lan_code, 32), UI.button("Copy", func() -> void: DisplayServer.clipboard_set(Net.lan_code))])
		v.add_child(codes)
		if Net.internet_code != "": v.add_child(UI.row([UI.label("Internet: " + Net.internet_code, 32, Color("8eff9a")), UI.button("Copy", func() -> void: DisplayServer.clipboard_set(Net.internet_code))]))
		else: v.add_child(UI.label("No internet code: your router hasn't opened the port (see README).", 20, Color("d8ccff")))
	var modes := Content.MODES.keys() + ["mix"]
	var set_cfg := func(k: String, val: Variant) -> void:
		cfg[k] = val
		if k == "chaos": Save.settings.chaos = val
		if k == "banned": Save.settings.banned = val
		main.share_room()
	var pick := func(text: String, items: Array, now: int, f: Callable) -> void:
		var l := UI.label(text, 28)
		l.custom_minimum_size.x = 220
		var o := UI.options(items, now, f)
		o.custom_minimum_size.x = 420
		o.disabled = not host
		v.add_child(UI.row([l, o]))
	var tip := UI.label("", 22, Color("d8ccff"))
	var set_tip := func() -> void: tip.text = Content.MODES[cfg.mode].tip if cfg.mode != "mix" else "Three random modes, arenas and twists."
	pick.call("Mode", modes.map(func(k: String) -> String: return Content.MODES[k].name if k != "mix" else "Mix It Up"), modes.find(cfg.mode), func(i: int) -> void:
		set_cfg.call("mode", modes[i])
		set_tip.call())
	set_tip.call()
	v.add_child(tip)
	var arenas := ["random"] + Content.ARENAS.keys()
	pick.call("Arena", arenas.map(func(k: String) -> String: return Content.ARENAS[k].name if k != "random" else "Surprise me"), arenas.find(cfg.arena), func(i: int) -> void: set_cfg.call("arena", arenas[i]))
	pick.call("Randomness", ["Low", "Normal", "Total Nonsense"], cfg.chaos, func(i: int) -> void: set_cfg.call("chaos", i))
	pick.call("Cars (bots fill in)", range(2, 9).map(func(i: int) -> String: return str(i)), cfg.cars - 2, func(i: int) -> void: set_cfg.call("cars", i + 2))
	pick.call("Bots", Bot.SKILLS, cfg.skill, func(i: int) -> void: set_cfg.call("skill", i))
	var team := UI.toggle("Two teams", cfg.teams, func(on: bool) -> void: set_cfg.call("teams", on))
	team.disabled = not host
	var ban := UI.button("Twists...", func() -> void: _show_twists(set_cfg))
	ban.disabled = not host
	v.add_child(UI.row([team, ban]))
	var bottom := UI.row([])
	if host:
		var go := UI.button("START!", main.start_match, Color("8eff9a"), 44)
		bottom.add_child(go)
		_focus(go)
	else: bottom.add_child(UI.label("Waiting for the host to start...", 30, UI.YELLOW))
	bottom.add_child(UI.button("Garage", show_garage, UI.CREAM, 34))
	bottom.add_child(UI.button("Leave", main.quit_to_title, UI.CREAM, 34))
	v.add_child(bottom)
	if not Net.online: return
	var r := _column(1400, 60, 460)
	r.add_child(UI.label("Players %d / 8" % main.room.players.size(), 36, UI.YELLOW))
	for i in main.room.players.size(): r.add_child(UI.label(main.room.players[i].nick, 30, Save.color(i).lightened(.15)))
	_chat = _column(1400, 560, 460)
	for l: String in _lines: _chat.add_child(UI.label(l, 20))
	var e := LineEdit.new()
	e.placeholder_text = "Chat..."
	e.position = Vector2(1400, 960)
	e.size = Vector2(460, 50)
	e.max_length = 80
	e.text_submitted.connect(func(t: String) -> void:
		e.text = ""
		if t.strip_edges() == "": return
		if host: main.say_in_room("%s: %s" % [Save.nick, t])
		else: Net.send(1, "chat", [t]))
	root.add_child(e)


func add_line(t: String) -> void:
	_lines.append(t)
	if _lines.size() > 8: _lines.pop_front()
	if _chat:
		_chat.add_child(UI.label(t, 20))
		if _chat.get_child_count() > 8: _chat.get_child(0).queue_free()


func _show_twists(set_cfg: Callable) -> void:
	var p := PanelContainer.new()
	p.position = Vector2(860, 60)
	var v := VBoxContainer.new()
	p.add_child(v)
	v.add_child(UI.label("Allowed twists", 34, UI.YELLOW))
	var banned: Array = main.room.cfg.banned.duplicate()
	for k: String in Content.TWISTS:
		v.add_child(UI.toggle(Content.TWISTS[k].name, k not in banned, func(on: bool) -> void:
			banned.erase(k)
			if not on: banned.append(k)
			set_cfg.call("banned", banned.duplicate())))
	v.add_child(UI.button("Done", p.queue_free))
	root.add_child(p)


# ================================================================ garage

func show_garage() -> void:
	_where = "garage"
	_backdrop()
	_clear()
	_stage.aim(-2.6)
	_stage.build_ui(root, back)


# ================================================================ settings, pause, tuning

func settings_list(v: VBoxContainer) -> void:
	var s: Dictionary = Save.settings
	var put := func(k: String) -> Callable: return func(x: Variant) -> void:
		s[k] = x
		Save.apply()
	for l: Array in [["Sound", "sound", 0.0, 1.0], ["Music", "music", 0.0, 1.0], ["Horns", "horns", 0.0, 1.0], ["Field of view", "fov", 60.0, 105.0], ["Field of view, first person", "fov_first", 70.0, 115.0],
			["Camera motion", "motion", 0.0, 1.0], ["Screen shake", "shake", 0.0, 1.5], ["Text size", "text", .8, 1.5]]:
		v.add_child(UI.slider(l[0], s[l[1]], l[2], l[3], put.call(l[1])))
	v.add_child(UI.toggle("Flashing lights", s.flashes, put.call("flashes")))
	v.add_child(UI.toggle("Shadows", s.shadows, put.call("shadows")))
	v.add_child(UI.toggle("Fullscreen", s.fullscreen, put.call("fullscreen")))
	var names := Content.PLAYER_COLORS.keys()
	v.add_child(UI.row([UI.label("Player colors", 22), UI.options(names, names.find(s.palette), func(i: int) -> void: put.call("palette").call(names[i]))]))


func show_settings() -> void:
	_where = "settings"
	_clear()
	var v := _column(90, 50, 760)
	v.add_child(UI.label("Settings", 60, UI.YELLOW))
	settings_list(v)
	v.add_child(UI.toggle("Unlock everything in the garage", Save.settings.unlock_all, func(on: bool) -> void: Save.settings.unlock_all = on))
	var b := UI.button("Done", func() -> void:
		root.theme = UI.theme()
		back(), Color("8eff9a"), 34)
	v.add_child(b)
	_focus(b)


func pause_panel() -> Control:
	var p := PanelContainer.new()
	p.theme = UI.theme()
	p.position = Vector2(560, 40)
	p.custom_minimum_size.x = 800
	var v := VBoxContainer.new()
	p.add_child(v)
	v.add_child(UI.label("Paused (the others aren't)" if Net.online else "Menu", 40, UI.YELLOW))
	var b := UI.button("Back to bumping", func() -> void:
		Save.store()
		main._set_pause(false), Color("8eff9a"), 30)
	v.add_child(b)
	settings_list(v)
	var h := UI.row([UI.button("Tuning (F1)", main._toggle_tuning)])
	if Net.host: h.add_child(UI.button("Change game", main.end_match))
	h.add_child(UI.button("Quit to title", main.quit_to_title))
	v.add_child(h)
	_focus(b)
	return p


func tuning_panel() -> Control:
	var p := PanelContainer.new()
	p.theme = UI.theme()
	p.position = Vector2(1130, 20)
	p.custom_minimum_size = Vector2(770, 1030)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_child(v)
	v.add_child(UI.row([UI.label("Tuning", 34, UI.YELLOW), UI.button("Reset", func() -> void:
		Save.reset_tune()
		main._toggle_tuning()
		main._toggle_tuning()), UI.button("Copy values", func() -> void: DisplayServer.clipboard_set(JSON.stringify(Save.tune))), UI.button("Close", main._toggle_tuning)]))
	v.add_child(UI.label("Changes apply at once. Online, the host's values are used from the next round.", 17, Color("d8ccff")))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 0)
	sc.add_child(list)
	v.add_child(sc)
	for k: String in Save.TUNE:
		list.add_child(UI.slider(k.replace("_", " "), Save.tune[k], Save.TUNE[k][1], Save.TUNE[k][2], func(x: float) -> void: Save.tune[k] = x))
	return p
