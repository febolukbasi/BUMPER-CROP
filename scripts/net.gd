extends Node
## Autoload. The only file that knows how bytes travel. Everything goes through send(), so the connection
## can be swapped by changing _make_peer() (any MultiplayerPeer works: Steam, WebRTC, a relay) and
## fake lag and loss can be added in one place.

signal received(from: int, kind: String, args: Array)
signal peer_left(id: int)
signal joined
signal failed(why: String)
signal code_changed

const PORT := 24650
const VERSION := 1
const ALPHABET := "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"

var online := false
var host := true
var lan_code := ""
var internet_code := ""
var rtt := 0.0
## Artificial network conditions, applied to everything this instance sends.
var fake_lag := 0.0       # seconds, one way
var fake_jitter := 0.0
var fake_loss := 0.0      # 0..1
var bytes_out := 0
var _queue := []          # [time, to, kind, args, reliable]
var _last_reliable := 0.0
var _ping_t := 0.0
var _upnp_thread: Thread


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	multiplayer.peer_disconnected.connect(func(id: int) -> void: peer_left.emit(id))
	multiplayer.connected_to_server.connect(func() -> void: joined.emit())
	multiplayer.connection_failed.connect(func() -> void: _fail("Could not reach that room."))
	multiplayer.server_disconnected.connect(func() -> void: _fail("The host left."))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lag="): fake_lag = float(a.get_slice("=", 1)) / 1000.0
		if a.begins_with("--jitter="): fake_jitter = float(a.get_slice("=", 1)) / 1000.0
		if a.begins_with("--loss="): fake_loss = float(a.get_slice("=", 1)) / 100.0


func _make_peer(address := "", port := PORT) -> MultiplayerPeer:
	var p := ENetMultiplayerPeer.new()
	var err := p.create_server(port, 7) if address == "" else p.create_client(address, port)
	return p if err == OK else null


func host_room(port := PORT) -> bool:
	leave()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="): port = int(a.get_slice("=", 1))
	var p := _make_peer("", port)
	if not p:
		failed.emit("Port %d is busy. Is another copy already hosting?" % port)
		return false
	multiplayer.multiplayer_peer = p
	online = true
	lan_code = make_code(lan_address(), port)
	_upnp_thread = Thread.new()
	_upnp_thread.start(_open_router.bind(port))
	return true


func join_room(code: String) -> void:
	leave()
	var a := read_code(code)
	if a.is_empty():
		failed.emit("That code doesn't look right.")
		return
	var p := _make_peer(a[0], a[1])
	if not p:
		failed.emit("Could not start a connection.")
		return
	multiplayer.multiplayer_peer = p
	online = true
	host = false


func leave() -> void:
	if online:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	online = false
	host = true
	lan_code = ""
	internet_code = ""
	_queue.clear()
	_last_reliable = 0.0


func _fail(why: String) -> void:
	leave()
	failed.emit(why)


func my_id() -> int:
	return multiplayer.get_unique_id() if online else 1


## to = 0 sends to everyone else.
func send(to: int, kind: String, args: Array, reliable := true) -> void:
	if not online:
		return
	if fake_lag <= 0.0 and fake_loss <= 0.0 and fake_jitter <= 0.0:
		_transmit(to, kind, args, reliable)
		return
	var at := Time.get_ticks_msec() / 1000.0 + fake_lag + randf() * fake_jitter
	if randf() < fake_loss:
		if not reliable:
			return
		at += fake_lag * 2.0 + .1   # a lost reliable packet arrives late instead
	if reliable:
		at = maxf(at, _last_reliable)
		_last_reliable = at
	_queue.append([at, to, kind, args.duplicate(true), reliable])


func _transmit(to: int, kind: String, args: Array, reliable: bool) -> void:
	if multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	if to != 0 and to not in multiplayer.get_peers():
		return
	bytes_out += var_to_bytes(args).size()
	if reliable:
		_reliable.rpc_id(to, kind, args)
	else:
		_fast.rpc_id(to, kind, args)


@rpc("any_peer", "call_remote", "reliable")
func _reliable(kind: String, args: Array) -> void:
	_receive(kind, args)


@rpc("any_peer", "call_remote", "unreliable", 1)
func _fast(kind: String, args: Array) -> void:
	_receive(kind, args)


func _receive(kind: String, args: Array) -> void:
	var from := multiplayer.get_remote_sender_id()
	if not host and from != 1:
		return   # clients only ever listen to the host
	if kind == "ping":
		send(from, "pong", args, false)
	elif kind == "pong":
		if args.size() == 1 and args[0] is float:
			rtt = lerpf(rtt, Time.get_ticks_msec() / 1000.0 - args[0], .3 if rtt > 0.0 else 1.0)
	else:
		received.emit(from, kind, args)


func _process(dt: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if not _queue.is_empty():
		var later := []
		for q: Array in _queue:
			if q[0] <= now: _transmit(q[1], q[2], q[3], q[4])
			else: later.append(q)
		_queue = later
	_ping_t -= dt
	if online and not host and _ping_t <= 0.0:
		_ping_t = .5
		send(1, "ping", [now], false)
	if _upnp_thread and not _upnp_thread.is_alive():
		var ip: String = _upnp_thread.wait_to_finish()
		_upnp_thread = null
		if ip != "" and online and host:
			internet_code = make_code(ip, PORT)
			code_changed.emit()


func _exit_tree() -> void:
	if _upnp_thread:
		_upnp_thread.wait_to_finish()


## Asks the home router to let friends in. Returns the public address, or "" if the router refuses.
func _open_router(port: int) -> String:
	if DisplayServer.get_name() == "headless":
		return ""
	var u := UPNP.new()
	if u.discover(2000) != UPNP.UPNP_RESULT_SUCCESS or not u.get_gateway() or not u.get_gateway().is_valid_gateway():
		return ""
	if u.add_port_mapping(port, port, "Bumper Crop", "UDP", 14400) != UPNP.UPNP_RESULT_SUCCESS:
		return ""
	return u.query_external_address()


func lan_address() -> String:
	var best := "127.0.0.1"
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and int(a.get_slice(".", 1)) in range(16, 32)):
			if best == "127.0.0.1" or a.begins_with("192.168."): best = a
	return best


## A room code is simply the host's address and port in friendlier letters: no server or account needed.
static func make_code(ip: String, port: int) -> String:
	var p := ip.split(".")
	if p.size() != 4:
		return ""
	var n := 0
	for b in p:
		n = n * 256 + int(b)
	n = n * 64 + clampi(port - PORT, 0, 31) * 2
	n += _check(n)
	var s := ""
	for i in 8:
		s = ALPHABET[n & 31] + s
		n >>= 5
	return s.left(4) + "-" + s.right(4)


static func read_code(code: String) -> Array:
	code = code.strip_edges().to_upper().replace("-", "").replace(" ", "")
	if code.length() != 8:
		return []
	var n := 0
	for c in code:
		var i := ALPHABET.find(c)
		if i < 0:
			return []
		n = n * 32 + i
	if (n & 1) != _check(n & ~1):
		return []
	var ip := n >> 6
	return ["%d.%d.%d.%d" % [ip >> 24 & 255, ip >> 16 & 255, ip >> 8 & 255, ip & 255], PORT + (n >> 1 & 31)]


static func _check(n: int) -> int:
	var p := 0
	while n:
		p ^= n & 1
		n >>= 1
	return p
