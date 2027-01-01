extends Node
## Autoload. Settings, profile, saved designs, unlocks, tuning values and input bindings.

const PATH := "user://save.json"
## name: [default, min, max]
const TUNE := {
	"max_speed": [17.0, 8, 32], "accel": [30.0, 8, 70], "brake": [42.0, 10, 90], "turn": [3.5, 1, 7], "grip": [5.0, .5, 15], "drag": [1.6, 0, 6], "gravity": [30.0, 8, 60],
	"dash_power": [17.0, 4, 36], "dash_min": [8.0, 0, 20], "charge_time": [.7, .1, 2], "dash_cd": [.55, 0, 3],
	"brace_time": [.38, .1, 1.2], "brace_cd": [1.1, .2, 4],
	"bounce": [.95, .2, 1.8], "knock": [.34, 0, 1], "pop": [.24, 0, .7], "stun": [.45, 0, 1.5], "spin": [5.0, 0, 15], "protect": [2.0, 0, 4],
	"steal_at": [11.0, 3, 25], "steal_step": [8.0, 2, 25], "part_slow": [.022, 0, .08], "part_grow": [.035, 0, .1], "part_weight": [.09, 0, .3],
	"squash": [1.0, 0, 2.5], "shake": [1.0, 0, 3], "cam_dist": [7.2, 3, 16], "cam_height": [3.7, 1, 10],
}
const SETTINGS := {"fov": 78.0, "fov_first": 92.0, "motion": 1.0, "shake": 1.0, "flashes": true, "text": 1.0, "palette": "Toy box", "sound": .8, "music": .6, "horns": 1.0, "chaos": 1, "banned": [], "unlock_all": false, "first_person": false, "fullscreen": true, "shadows": true}
const KEYS := {
	"gas": [KEY_W, KEY_UP], "brake": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "dash": [KEY_SPACE], "brace": [KEY_SHIFT],
	"use1": [KEY_1, KEY_J], "use2": [KEY_2, KEY_K], "use3": [KEY_3, KEY_L], "horn": [KEY_H], "camera": [KEY_C], "chat": [KEY_T, KEY_ENTER],
	"emote1": [KEY_Z], "emote2": [KEY_X], "emote3": [KEY_V], "emote4": [KEY_B], "pause": [KEY_ESCAPE], "tuning": [KEY_F1],
}
const PADS := {
	"dash": JOY_BUTTON_A, "brace": JOY_BUTTON_LEFT_SHOULDER, "use1": JOY_BUTTON_X, "use2": JOY_BUTTON_Y, "use3": JOY_BUTTON_B, "horn": JOY_BUTTON_RIGHT_SHOULDER, "camera": JOY_BUTTON_RIGHT_STICK,
	"emote1": JOY_BUTTON_DPAD_UP, "emote2": JOY_BUTTON_DPAD_RIGHT, "emote3": JOY_BUTTON_DPAD_DOWN, "emote4": JOY_BUTTON_DPAD_LEFT, "pause": JOY_BUTTON_START,
}
const AXES := {"gas": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "brake": [JOY_AXIS_TRIGGER_LEFT, 1.0], "left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0]}

var settings := SETTINGS.duplicate(true)
var tune := {}
var _my_tune := {}   # kept safe while playing with a host's values
var nick := "Player"
var token := ""
var design := {}
var garage := {}   # name -> design
var unlocked := []  # "slot/option"


func _ready() -> void:
	for a: String in KEYS:
		InputMap.add_action(a, .3)
		for k: Key in KEYS[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
		if PADS.has(a):
			var b := InputEventJoypadButton.new()
			b.button_index = PADS[a]
			InputMap.action_add_event(a, b)
		if AXES.has(a):
			var m := InputEventJoypadMotion.new()
			m.axis = AXES[a][0]
			m.axis_value = AXES[a][1]
			InputMap.action_add_event(a, m)
	reset_tune()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	design = Content.random_design(rng)
	token = "%x%x" % [rng.randi(), rng.randi()]
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
	if d is Dictionary:
		for k: String in settings:
			var v: Variant = d.get("settings", {}).get(k)
			if typeof(v) == typeof(settings[k]): settings[k] = v
			elif v is float and settings[k] is int: settings[k] = int(v)
		for k: String in tune:
			tune[k] = float(d.get("tune", {}).get(k, tune[k]))
		nick = str(d.get("nick", nick)).left(14)
		token = str(d.get("token", token))
		design = Content.clean_design(d.get("design"))
		for n: String in d.get("garage", {}):
			garage[n] = Content.clean_design(d.garage[n])
		unlocked = d.get("unlocked", [])
	apply()


func reset_tune() -> void:
	for k: String in TUNE:
		tune[k] = float(TUNE[k][0])


## In someone else's room, prediction only works if everybody drives by the host's numbers.
func borrow_tune(t: Dictionary) -> void:
	if _my_tune.is_empty(): _my_tune = tune.duplicate()
	for k: String in tune:
		if t.get(k) is float and is_finite(t[k]): tune[k] = clampf(t[k], TUNE[k][1], TUNE[k][2])


func return_tune() -> void:
	if not _my_tune.is_empty(): tune = _my_tune
	_my_tune = {}


func store() -> void:
	if DisplayServer.get_name() == "headless":
		return
	# Write beside the old save, then swap, so a crash can't destroy it.
	var f := FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	if not f:
		push_warning("Could not save settings")
		return
	f.store_string(JSON.stringify({"settings": settings, "tune": tune if _my_tune.is_empty() else _my_tune, "nick": nick, "token": token, "design": design, "garage": garage, "unlocked": unlocked}))
	f.close()
	DirAccess.rename_absolute(PATH + ".tmp", PATH)


func apply() -> void:
	for b: String in ["Sound", "Music", "Horns"]:
		var i := AudioServer.get_bus_index(b)
		if i < 0:
			i = AudioServer.bus_count
			AudioServer.add_bus(i)
			AudioServer.set_bus_name(i, b)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(.0001, settings[b.to_lower()])))
	if DisplayServer.get_name() != "headless" and not OS.has_feature("editor_hint") and "--windowed" not in OS.get_cmdline_user_args():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


func color(i: int) -> Color:
	return Color(Content.PLAYER_COLORS[settings.palette][i % 8])


func is_unlocked(slot: String, option: String) -> bool:
	var keys: Array = (Content.CART[slot] if Content.CART.has(slot) else Content.CHAR[slot]).keys()
	return settings.unlock_all or keys.find(option) < Content.FREE or unlocked.has(slot + "/" + option)


## Called after every finished match. Returns the display names of what was unlocked.
func unlock_some(count := 3) -> Array:
	var locked := []
	for set_: Dictionary in [Content.CART, Content.CHAR]:
		for slot: String in set_:
			for o: String in set_[slot]:
				if not is_unlocked(slot, o): locked.append([slot + "/" + o, set_[slot][o].name])
	locked.shuffle()
	var got := []
	for l: Array in locked.slice(0, count):
		unlocked.append(l[0])
		got.append(l[1])
	store()
	return got
