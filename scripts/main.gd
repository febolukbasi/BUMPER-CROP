extends Node
## Screens, rooms and the start and end of matches. The host owns `room`; clients get a copy.

var room := {"players": [], "cfg": {}}
var game: Game
var hud: Hud
var cam: Cam
var screen: Control
var menu: Menu
var pause: Control
var tuning: Control


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	menu = Menu.new(self)
	add_child(menu)
	Net.received.connect(_on_net)
	Net.joined.connect(func() -> void: Net.send(1, "hello", [Net.VERSION, Save.nick, Save.token, Save.design]))
	Net.failed.connect(_on_failed)
	Net.peer_left.connect(_on_left)
	Net.code_changed.connect(func() -> void: if not game: menu.refresh())
	room.cfg = {"mode": "crop", "arena": "random", "chaos": Save.settings.chaos, "banned": Save.settings.banned, "skill": 1, "teams": false, "cars": 8}
	menu.show_title()
	_auto()


## Command line helpers for local testing: --host, --join=CODE, --solo, --nick=X, --bot, --go (start right away)
func _auto() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--nick="): Save.nick = a.get_slice("=", 1)
		for k in ["mode", "arena"]:
			if a.begins_with("--%s=" % k): room.cfg[k] = a.get_slice("=", 1)
		if a.begins_with("--twist="): room.cfg.force_twists = [a.get_slice("=", 1)]
		if a.begins_with("--token="): Save.token = a.get_slice("=", 1)
		if a == "--quick": room.cfg.quick = true
	var args := OS.get_cmdline_user_args()
	if "--host" in args: host_room()
	if "--solo" in args: solo()
	if "--go" in args: start_match()
	for a in args:
		if a.begins_with("--join="): Net.join_room(Net.make_code("127.0.0.1", int(a.get_slice(":", 1))) if a.begins_with("--join=local:") else a.get_slice("=", 1))
	if "--bot" in args and game: game.bot_inputs = true


# ================================================================ rooms

func _exit_tree() -> void:
	Toy.free_cache()
	CarLook._ghost_mat = null
	CarLook._bubble_mat = null


func me() -> Dictionary:
	return {"peer": Net.my_id(), "nick": Save.nick, "token": Save.token, "design": Save.design}


func solo() -> void:
	Net.leave()
	room.players = [me()]
	menu.show_room()


func host_room() -> void:
	if Net.host_room():
		room.players = [me()]
		menu.show_room()


func share_room() -> void:
	var list: Array = room.players.map(func(p: Dictionary) -> Dictionary: return {"peer": p.peer, "nick": p.nick})   # tokens stay private
	Net.send(0, "room", [{"players": list, "cfg": room.cfg}])


func _on_net(from: int, kind: String, args: Array) -> void:
	if Net.host:
		if kind == "hello": _welcome(from, args)
		elif kind == "design":
			for p: Dictionary in room.players:
				if p.peer == from and args.size() == 1: p.design = Content.clean_design(args[0])
		elif kind == "chat" and not game and args.size() == 1:
			for p: Dictionary in room.players:
				if p.peer == from: say_in_room("%s: %s" % [p.nick, str(args[0]).left(80)])
		return
	match kind:
		"room":
			room = args[0]
			if not game: menu.show_room()
		"start": _open_game()
		"close":
			_close_game()
			menu.show_room()
		"say": menu.add_line(args[0])
		"refused":
			Net.leave()
			_on_failed(args[0])


func say_in_room(t: String) -> void:
	menu.add_line(t)
	Net.send(0, "say", [t])


func _welcome(peer: int, args: Array) -> void:
	if args.size() != 4 or not args[0] is int or args[0] != Net.VERSION:
		Net.send(peer, "refused", ["That room runs a different version of the game."])
		return
	if room.players.any(func(p: Dictionary) -> bool: return p.peer == peer): return
	if room.players.size() >= 8:
		Net.send(peer, "refused", ["That room is full."])
		return
	var nick := str(args[1]).strip_edges().left(14)
	var p := {"peer": peer, "nick": nick if nick != "" else "Player", "token": str(args[2]).left(40), "design": Content.clean_design(args[3])}
	room.players.append(p)
	share_room()
	if not game:
		menu.show_room()
		say_in_room(p.nick + " rolled in.")
		return
	# Joining a running match: take back your own car if you had one, otherwise replace a bot.
	Net.send(peer, "start", [])
	var mine: Car = null
	for c: Car in game.cars.values():
		if c.peer == 0 and c.token == p.token and p.token != "": mine = c
	var back := mine != null
	if not mine:
		for c: Car in game.cars.values():
			if c.peer == 0 and (not mine or c.score < mine.score): mine = c
	if not mine:
		var id := 0
		while game.cars.has(id): id += 1
		game._ev_roster(game._roster() + [[id, peer, p.nick, id, game.cars.size() % 2 if game.use_teams else -1, p.design]])
		mine = game.cars[id]
		game.rules._place(mine, game.rules._somewhere())
	mine.peer = peer
	mine.token = p.token
	mine.nick = p.nick
	mine.design = p.design
	mine.bot = null
	game.sync_peer(peer)
	game.ev("roster", [game._roster()])
	if mine.look: mine.look.setup(mine)
	game.ev("note", ["%s %s" % [p.nick, "is back!" if back else "joined the chaos."]])


func _on_left(peer: int) -> void:
	if not Net.host: return
	for p: Dictionary in room.players.duplicate():
		if p.peer == peer:
			room.players.erase(p)
			if not game: say_in_room(p.nick + " left.")
	share_room()
	if game:
		var c := game.car_of_peer(peer)
		if c:
			c.peer = 0   # a bot keeps the seat warm until they return
			game.ev("roster", [game._roster()])
			game.ev("note", [c.nick + " lost connection. A bot is driving."])
	else: menu.show_room()


func _on_failed(why: String) -> void:
	_close_game()
	room.players = []
	menu.show_title(why)


# ================================================================ matches

func start_match() -> void:
	if room.players.is_empty(): solo()
	for p: Dictionary in room.players:
		if p.peer == Net.my_id(): p.merge(me(), true)
	if not game:
		Net.send(0, "start", [])
		_open_game()
		game.rules = Rounds.new(game)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var list := []
	var names := Content.NAMES.duplicate()
	names.shuffle()
	for i in maxi(int(room.cfg.cars), room.players.size()):
		if i < room.players.size():
			var p: Dictionary = room.players[i]
			list.append([i, p.peer, p.nick, i, -1, p.design])
		else: list.append([i, 0, names[i], i, -1, Content.random_design(rng)])
	game.ev("roster", [list])
	for i in room.players.size(): game.cars[i].token = room.players[i].token
	game.rules.start(room.cfg)


func _open_game() -> void:
	_close_game()
	game = Game.new()
	game.process_mode = PROCESS_MODE_PAUSABLE
	add_child(game)
	cam = Cam.new()
	cam.game = game
	game.add_child(cam)
	hud = Hud.new()
	hud.game = game
	hud.cam = cam
	var layer := CanvasLayer.new()
	layer.add_child(hud)
	game.add_child(layer)
	hud.rematch.connect(start_match)
	hud.to_room.connect(end_match)
	hud.leave.connect(quit_to_title)
	menu.hide_all()
	game.bot_inputs = "--bot" in OS.get_cmdline_user_args()


func _close_game() -> void:
	if game:
		Save.return_tune()
		game.queue_free()
		game = null
	_set_pause(false)


func end_match() -> void:
	Net.send(0, "close", [])
	_close_game()
	menu.show_room()


func quit_to_title() -> void:
	_close_game()
	Net.leave()
	menu.show_title()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("tuning"): _toggle_tuning()
	elif e.is_action_pressed("pause"):
		if game: _set_pause(pause == null)
		else: menu.back()


func _set_pause(on: bool) -> void:
	get_tree().set_meta("menu_open", on)
	get_tree().paused = on and not Net.online   # friends won't wait, bots will
	if pause:
		pause.queue_free()
		pause = null
	if not on: return
	pause = menu.pause_panel()
	var layer := CanvasLayer.new()
	layer.layer = 5
	layer.add_child(pause)
	add_child(layer)
	pause.tree_exited.connect(layer.queue_free)


func _toggle_tuning() -> void:
	if tuning:
		tuning.queue_free()
		tuning = null
		Save.store()
	else:
		var layer := CanvasLayer.new()
		layer.layer = 6
		tuning = menu.tuning_panel()
		layer.add_child(tuning)
		add_child(layer)
		tuning.tree_exited.connect(layer.queue_free)
