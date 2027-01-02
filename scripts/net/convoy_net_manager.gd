class_name ConvoyNetManager
extends Node

## Persistent Online Convoy manager (2-4 players) supporting BOTH:
##   1. Direct ENet UDP (LAN / Tailscale / Radmin VPN)
##   2. Steam Lobby + Valve SDR via GodotSteam 4.24 SteamMultiplayerPeer (AppID 480 Spacewar)
## Attaches directly to SceneTree.root via ConvoyNetManager.get_or_create(tree) so it
## survives route/seed scene reloads with zero project.godot autoload edits.

const TRANSPORT_SCRIPT: Script = preload("res://scripts/net/convoy_transport.gd")
const PACKET_SCRIPT: Script = preload("res://scripts/net/convoy_packet.gd")
const REMOTE_CAR_SCRIPT: Script = preload("res://scripts/net/remote_car_proxy.gd")
const REMOTE_PLAYER_SCRIPT: Script = preload("res://scripts/net/remote_player_proxy.gd")
const CARGO_SCENE: PackedScene = preload("res://scenes/cargo/cargo_box.tscn")

const PREFS_PATH: String = "user://coastline94_net.json"
const DEFAULT_PORT: int = 24594
const STEAM_APP_ID: int = 480
const MAX_PLAYERS: int = 4
const SEND_INTERVAL_MOVING: float = 0.05   # 20 Hz
const SEND_INTERVAL_IDLE: float = 0.25     # 4 Hz
const WORLD_SYNC_INTERVAL: float = 5.0
const PING_INTERVAL: float = 1.5
const SLEEP_VOTE_TIMEOUT: float = 25.0
const HUD_REFRESH_INTERVAL: float = 0.25
const MAX_BUMP_IMPULSE: float = 1400.0
const MAX_BUMP_DELTA_V: float = 2.6
const DRIVER_STYLES: Array[String] = ["leather", "denim", "flannel", "windbreaker"]

var _transport: RefCounted = null
var _local_player_name: String = "Driver"
var _local_driver_style: String = "leather"
var _last_address: String = "127.0.0.1"
var _last_port: int = DEFAULT_PORT
var _seq: int = 0
var _send_accum: float = 0.0
var _world_sync_accum: float = 0.0
var _ping_accum: float = 0.0
var _hud_accum: float = 0.0
var _last_sync_tod: float = -999.0
var _last_sync_weather: String = ""
var _last_sync_frozen: bool = false
var _last_sync_speed: float = 1.0
var _last_local_pos: Vector3 = Vector3.ZERO
var _joining_in_progress: bool = false
var _pending_safe_join_sep: bool = false
var _join_sep_done: bool = false
var _route_mismatch_warned: bool = false
var _measured_rtt_ms: int = 0
var _peer_rtts: Dictionary = {} # peer_id (int) -> int ms

var _sleep_vote_active: bool = false
var _sleep_vote_kind: String = "" # "motel" or "car_nap"
var _sleep_vote_cost: int = 0
var _sleep_vote_requester_id: int = 0
var _sleep_vote_requester_name: String = ""
var _sleep_vote_approvals: Dictionary = {} # peer_id (int) -> true
var _sleep_vote_timer: float = 0.0
var _sleep_banner: PanelContainer = null
var _sleep_banner_lbl: Label = null

var _steam_initialized: bool = false
var _steam_running: bool = false
var _steam_id: int = 0
var _steam_persona_name: String = ""
var _steam_error_msg: String = ""
var _steam_lobby_id: int = 0
var _steam_signals_connected: bool = false
var _steam_pending_action: String = "" # "", "host", "join"
var _steam_pending_lobby_id: int = 0
var _pending_cli_lobby_id: int = 0
var _last_steam_init_attempt_msec: int = -10000

var _proxy_root: Node3D = null
var _attached_world: Node = null
var _peer_names: Dictionary = {}        # peer_id (int) -> String
var _peer_styles: Dictionary = {}       # peer_id (int) -> String
var _car_proxies: Dictionary = {}       # peer_id (int) -> RemoteCarProxy (AnimatableBody3D)
var _player_proxies: Dictionary = {}    # peer_id (int) -> RemotePlayerProxy (Node3D)
var _last_peer_states: Dictionary = {}  # peer_id (int) -> Dictionary
var _net_cargo_registry: Dictionary = {} # net_cargo_id (String) -> CargoItem
var _cargo_seq: int = 0
var _tx_kbs: float = 0.0
var _rx_kbs: float = 0.0

var _hud_layer: CanvasLayer = null
var _hud_panel: PanelContainer = null
var _hud_title_lbl: Label = null
var _hud_peers_lbl: Label = null


static func get_or_create(tree: SceneTree) -> Node:
	if tree == null or tree.root == null:
		return null
	var existing: Node = tree.root.get_node_or_null("ConvoyNetManager")
	if existing != null and existing.has_method("host_convoy"):
		return existing
	var self_script: Script = load("res://scripts/net/convoy_net_manager.gd") as Script
	var mgr: Node = self_script.new() as Node
	mgr.name = "ConvoyNetManager"
	mgr.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child(mgr)
	return mgr


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_transport = TRANSPORT_SCRIPT.new() as RefCounted
	var prefs: Dictionary = load_net_prefs()
	_local_player_name = str(prefs.get("player_name", "Driver"))
	_local_driver_style = _sanitize_driver_style(str(prefs.get("driver_style", "leather")))
	_last_address = str(prefs.get("address", "127.0.0.1"))
	_last_port = int(prefs.get("port", DEFAULT_PORT))

	_connect_multiplayer_signals()
	_build_hud_pill()
	_check_cli_lobby_arg()
	_refresh_hud_pill()


func _exit_tree() -> void:
	_disconnect_multiplayer_signals()
	disconnect_convoy()
	_disconnect_steam_signals()


func _connect_multiplayer_signals() -> void:
	var mp: MultiplayerAPI = multiplayer
	if mp == null:
		return
	if not mp.peer_connected.is_connected(_on_peer_connected):
		mp.peer_connected.connect(_on_peer_connected)
	if not mp.peer_disconnected.is_connected(_on_peer_disconnected):
		mp.peer_disconnected.connect(_on_peer_disconnected)
	if not mp.connected_to_server.is_connected(_on_connected_to_server):
		mp.connected_to_server.connect(_on_connected_to_server)
	if not mp.connection_failed.is_connected(_on_connection_failed):
		mp.connection_failed.connect(_on_connection_failed)
	if not mp.server_disconnected.is_connected(_on_server_disconnected):
		mp.server_disconnected.connect(_on_server_disconnected)


func _disconnect_multiplayer_signals() -> void:
	var mp: MultiplayerAPI = multiplayer
	if mp == null:
		return
	if mp.peer_connected.is_connected(_on_peer_connected):
		mp.peer_connected.disconnect(_on_peer_connected)
	if mp.peer_disconnected.is_connected(_on_peer_disconnected):
		mp.peer_disconnected.disconnect(_on_peer_disconnected)
	if mp.connected_to_server.is_connected(_on_connected_to_server):
		mp.connected_to_server.disconnect(_on_connected_to_server)
	if mp.connection_failed.is_connected(_on_connection_failed):
		mp.connection_failed.disconnect(_on_connection_failed)
	if mp.server_disconnected.is_connected(_on_server_disconnected):
		mp.server_disconnected.disconnect(_on_server_disconnected)


func _check_cli_lobby_arg() -> void:
	if GameState._is_audit_mode():
		return
	var all_args: PackedStringArray = PackedStringArray()
	all_args.append_array(OS.get_cmdline_args())
	all_args.append_array(OS.get_cmdline_user_args())
	for i: int in range(all_args.size() - 1):
		if all_args[i] == "+connect_lobby" and all_args[i + 1].is_valid_int():
			var lid: int = int(all_args[i + 1])
			if lid > 0:
				_pending_cli_lobby_id = lid
				_ensure_steam_initialized()
				return


func _ensure_steam_initialized() -> bool:
	if GameState._is_audit_mode():
		_steam_error_msg = "Disabled in audit mode."
		return false
	if not Engine.has_singleton("Steam") or not ClassDB.class_exists("SteamMultiplayerPeer"):
		_steam_running = false
		_steam_error_msg = "GodotSteam extension not installed."
		return false
	if _steam_initialized:
		return true

	_last_steam_init_attempt_msec = Time.get_ticks_msec()
	OS.set_environment("SteamAppId", str(STEAM_APP_ID))
	OS.set_environment("SteamGameId", str(STEAM_APP_ID))

	var st: Object = Engine.get_singleton("Steam")
	# Never call restartAppIfNecessary — allow launching directly from Godot/desktop.
	# Let steamInitEx() be the authoritative check (isSteamRunning() can return false before init).
	var res: Dictionary = st.call("steamInitEx", STEAM_APP_ID, false) as Dictionary
	var status: int = int(res.get("status", -1))
	if status != 0:
		_steam_running = false
		_steam_error_msg = str(res.get("verbal", "Steam init failed (%d)" % status))
		return false

	_steam_initialized = true
	_steam_running = true
	_steam_error_msg = ""
	_steam_id = int(st.call("getSteamID"))
	_steam_persona_name = _sanitize_name(str(st.call("getPersonaName")))
	if st.has_method("initRelayNetworkAccess"):
		st.call("initRelayNetworkAccess")
	_connect_steam_signals()

	if _pending_cli_lobby_id > 0:
		var auto_lid: int = _pending_cli_lobby_id
		_pending_cli_lobby_id = 0
		call_deferred("join_steam_lobby", _steam_persona_name, str(auto_lid))
	return true


func _connect_steam_signals() -> void:
	if _steam_signals_connected or not Engine.has_singleton("Steam"):
		return
	var st: Object = Engine.get_singleton("Steam")
	if st.has_signal("lobby_created") and not st.is_connected("lobby_created", _on_steam_lobby_created):
		st.connect("lobby_created", _on_steam_lobby_created)
	if st.has_signal("lobby_joined") and not st.is_connected("lobby_joined", _on_steam_lobby_joined):
		st.connect("lobby_joined", _on_steam_lobby_joined)
	if st.has_signal("lobby_chat_update") and not st.is_connected("lobby_chat_update", _on_steam_lobby_chat_update):
		st.connect("lobby_chat_update", _on_steam_lobby_chat_update)
	if st.has_signal("join_requested") and not st.is_connected("join_requested", _on_steam_join_requested):
		st.connect("join_requested", _on_steam_join_requested)
	_steam_signals_connected = true


func _disconnect_steam_signals() -> void:
	if not _steam_signals_connected or not Engine.has_singleton("Steam"):
		return
	var st: Object = Engine.get_singleton("Steam")
	if st.has_signal("lobby_created") and st.is_connected("lobby_created", _on_steam_lobby_created):
		st.disconnect("lobby_created", _on_steam_lobby_created)
	if st.has_signal("lobby_joined") and st.is_connected("lobby_joined", _on_steam_lobby_joined):
		st.disconnect("lobby_joined", _on_steam_lobby_joined)
	if st.has_signal("lobby_chat_update") and st.is_connected("lobby_chat_update", _on_steam_lobby_chat_update):
		st.disconnect("lobby_chat_update", _on_steam_lobby_chat_update)
	if st.has_signal("join_requested") and st.is_connected("join_requested", _on_steam_join_requested):
		st.disconnect("join_requested", _on_steam_join_requested)
	_steam_signals_connected = false


func get_steam_status() -> Dictionary:
	var installed: bool = Engine.has_singleton("Steam") and ClassDB.class_exists("SteamMultiplayerPeer")
	var running: bool = _steam_initialized and _steam_running
	var err_msg: String = _steam_error_msg
	if not installed:
		running = false
		err_msg = "GodotSteam extension not installed."
	elif GameState._is_audit_mode():
		running = false
		err_msg = "Disabled in audit mode."
	elif not _steam_initialized:
		var now_ms: int = Time.get_ticks_msec()
		if now_ms - _last_steam_init_attempt_msec >= 2000:
			_ensure_steam_initialized()
		running = _steam_initialized and _steam_running
		err_msg = _steam_error_msg
	return {
		"installed": installed,
		"running": running,
		"initialized": _steam_initialized,
		"app_id": STEAM_APP_ID,
		"steam_id": _steam_id,
		"persona_name": _steam_persona_name,
		"error_msg": err_msg
	}


func host_steam_lobby(player_name: String) -> Dictionary:
	disconnect_convoy()
	if not _ensure_steam_initialized():
		return {"ok": false, "msg": _steam_error_msg, "lobby_id": ""}
	var clean_name: String = _sanitize_name(player_name)
	if clean_name == "Driver" and not _steam_persona_name.is_empty():
		clean_name = _steam_persona_name
	_local_player_name = clean_name
	save_net_prefs(_local_player_name, _last_address, _last_port)

	var st: Object = Engine.get_singleton("Steam")
	var lobby_type: int = int(st.get("LOBBY_TYPE_FRIENDS_ONLY"))
	_steam_pending_action = "host"
	_steam_pending_lobby_id = 0
	st.call("createLobby", lobby_type, MAX_PLAYERS)
	GameState.show_toast("Creating Steam Friends lobby (AppID %d)..." % STEAM_APP_ID)
	return {"ok": true, "msg": "Creating Steam lobby...", "lobby_id": ""}


func _extract_lobby_id(raw_str: String) -> String:
	var stripped: String = raw_str.strip_edges()
	if stripped.is_valid_int():
		return stripped
	var best_digits: String = ""
	var cur_digits: String = ""
	for i: int in range(stripped.length()):
		var ch: String = stripped[i]
		if ch >= "0" and ch <= "9":
			cur_digits += ch
			if cur_digits.length() > best_digits.length():
				best_digits = cur_digits
		else:
			cur_digits = ""
	return best_digits


func join_steam_lobby(player_name: String, lobby_id_str: String) -> Dictionary:
	var clean_id: String = _extract_lobby_id(lobby_id_str)
	if clean_id.is_empty() or not clean_id.is_valid_int():
		return {"ok": false, "msg": "Enter a valid numeric Steam Lobby ID.", "lobby_id": ""}
	var lobby_id: int = int(clean_id)
	if lobby_id <= 0:
		return {"ok": false, "msg": "Invalid Steam Lobby ID.", "lobby_id": ""}

	disconnect_convoy()
	if not _ensure_steam_initialized():
		return {"ok": false, "msg": _steam_error_msg, "lobby_id": ""}
	var clean_name: String = _sanitize_name(player_name)
	if clean_name == "Driver" and not _steam_persona_name.is_empty():
		clean_name = _steam_persona_name
	_local_player_name = clean_name
	save_net_prefs(_local_player_name, _last_address, _last_port)

	_steam_pending_action = "join"
	_steam_pending_lobby_id = lobby_id
	_joining_in_progress = true
	Engine.get_singleton("Steam").call("joinLobby", lobby_id)
	GameState.show_toast("Joining Steam lobby %d..." % lobby_id)
	return {"ok": true, "msg": "Joining Steam lobby %d..." % lobby_id, "lobby_id": str(lobby_id)}


func invite_steam_friend() -> bool:
	if not _steam_initialized or _steam_lobby_id <= 0 or not Engine.has_singleton("Steam"):
		return false
	Engine.get_singleton("Steam").call("activateGameOverlayInviteDialog", _steam_lobby_id)
	return true


func get_steam_lobby_id() -> String:
	return str(_steam_lobby_id) if _steam_lobby_id > 0 else ""


func _on_steam_lobby_created(connect_result: int, lobby_id: int) -> void:
	if _steam_pending_action != "host":
		return
	_steam_pending_action = ""
	if connect_result != 1 or lobby_id <= 0:
		GameState.show_toast("Steam lobby creation failed (code %d)." % connect_result)
		_refresh_hud_pill()
		return

	var st: Object = Engine.get_singleton("Steam")
	_steam_lobby_id = lobby_id
	st.call("setLobbyData", lobby_id, "game", "coastline94")
	st.call("setLobbyData", lobby_id, "host_name", _local_player_name)
	st.call("setLobbyData", lobby_id, "expedition_id", GameState.expedition_id)
	st.call("setLobbyData", lobby_id, "world_seed", str(GameState.world_seed))

	var err: int = int(_transport.call("host_steam_lobby_peer", lobby_id))
	if err != OK:
		st.call("leaveLobby", lobby_id)
		_steam_lobby_id = 0
		GameState.show_toast("SteamMultiplayerPeer host failed (err %d)." % err)
		return

	multiplayer.multiplayer_peer = _transport.call("get_peer") as MultiplayerPeer
	_joining_in_progress = false
	_seq = 0
	_send_accum = 0.0
	_world_sync_accum = 0.0
	_last_sync_tod = -999.0
	_last_sync_weather = ""
	_last_sync_frozen = false
	_last_sync_speed = 1.0
	_ensure_proxy_root()
	_set_world_traffic_suppressed(true)
	_refresh_hud_pill()
	GameState.show_toast("Steam lobby ready! ID: %d (Invite via Steam Overlay)" % lobby_id)


func _on_steam_lobby_joined(lobby_id: int, _permissions: int, _locked: bool, response: int) -> void:
	# Steam also fires lobby_joined for the host immediately after createLobby.
	if is_host() and _steam_lobby_id == lobby_id:
		return
	_steam_pending_action = ""
	_steam_pending_lobby_id = 0

	var st: Object = Engine.get_singleton("Steam")
	var ok_code: int = int(st.get("CHAT_ROOM_ENTER_RESPONSE_SUCCESS"))
	if response != ok_code or lobby_id <= 0:
		_joining_in_progress = false
		GameState.show_toast("Could not join Steam lobby (code %d)." % response)
		_refresh_hud_pill()
		return

	_steam_lobby_id = lobby_id
	var err: int = int(_transport.call("join_steam_lobby_peer", lobby_id))
	if err != OK:
		st.call("leaveLobby", lobby_id)
		_steam_lobby_id = 0
		_joining_in_progress = false
		GameState.show_toast("SteamMultiplayerPeer connect failed (err %d)." % err)
		return

	multiplayer.multiplayer_peer = _transport.call("get_peer") as MultiplayerPeer
	_joining_in_progress = true
	_seq = 0
	_send_accum = 0.0
	_ensure_proxy_root()
	_refresh_hud_pill()
	GameState.show_toast("Connecting to Steam lobby %d via Valve SDR..." % lobby_id)


func _on_steam_lobby_chat_update(_lobby_id: int, _changed_id: int, _making_change_id: int, _chat_state: int) -> void:
	_refresh_hud_pill()


func _on_steam_join_requested(lobby_id: int, _steam_id_from: int) -> void:
	if lobby_id <= 0:
		return
	var name_to_use: String = _steam_persona_name if not _steam_persona_name.is_empty() else _local_player_name
	join_steam_lobby(name_to_use, str(lobby_id))


func host_convoy(player_name: String, port: int = DEFAULT_PORT) -> Dictionary:
	disconnect_convoy()
	_local_player_name = _sanitize_name(player_name)
	_last_port = clampi(port, 1024, 65535)
	_last_address = "0.0.0.0"

	var err: int = int(_transport.call("host", _last_port, MAX_PLAYERS - 1))
	if err != OK:
		return {"ok": false, "msg": "Host failed on port %d (err %d)" % [_last_port, err]}

	multiplayer.multiplayer_peer = _transport.call("get_peer") as MultiplayerPeer
	_joining_in_progress = false
	_seq = 0
	_send_accum = 0.0
	_world_sync_accum = 0.0
	_last_sync_tod = -999.0
	_last_sync_weather = ""
	_last_sync_frozen = false
	_last_sync_speed = 1.0
	save_net_prefs(_local_player_name, _last_address, _last_port)

	_ensure_proxy_root()
	_set_world_traffic_suppressed(true)
	_refresh_hud_pill()
	GameState.show_toast("Convoy hosted on UDP :%d (waiting for friends)" % _last_port)
	return {"ok": true, "msg": "Hosting on UDP :%d" % _last_port}


func join_convoy(player_name: String, address: String, port: int = DEFAULT_PORT) -> Dictionary:
	disconnect_convoy()
	_local_player_name = _sanitize_name(player_name)
	_last_address = address.strip_edges()
	if _last_address.is_empty():
		_last_address = "127.0.0.1"
	_last_port = clampi(port, 1024, 65535)

	var err: int = int(_transport.call("join", _last_address, _last_port))
	if err != OK:
		return {"ok": false, "msg": "Join failed for %s:%d (err %d)" % [_last_address, _last_port, err]}

	multiplayer.multiplayer_peer = _transport.call("get_peer") as MultiplayerPeer
	_joining_in_progress = true
	_seq = 0
	_send_accum = 0.0
	save_net_prefs(_local_player_name, _last_address, _last_port)

	_ensure_proxy_root()
	_refresh_hud_pill()
	GameState.show_toast("Connecting to %s:%d..." % [_last_address, _last_port])
	return {"ok": true, "msg": "Connecting to %s:%d" % [_last_address, _last_port]}


func disconnect_convoy() -> void:
	var was_active: bool = is_online()
	var was_host: bool = is_host()
	_joining_in_progress = false
	_pending_safe_join_sep = false
	_join_sep_done = false
	_route_mismatch_warned = false
	_measured_rtt_ms = 0
	_peer_rtts.clear()
	_clear_sleep_vote_local()
	_steam_pending_action = ""
	_steam_pending_lobby_id = 0
	var old_lobby: int = _steam_lobby_id
	_steam_lobby_id = 0
	_clear_all_proxies()
	_peer_names.clear()
	_last_peer_states.clear()
	_net_cargo_registry.clear()
	_eject_local_from_remote_seat_if_needed(0)
	_clear_remote_occupants_on_local_car(0)
	_tx_kbs = 0.0
	_rx_kbs = 0.0

	if multiplayer != null:
		multiplayer.multiplayer_peer = null
	if _transport != null:
		_transport.call("close")
	if old_lobby > 0 and _steam_initialized and Engine.has_singleton("Steam"):
		Engine.get_singleton("Steam").call("leaveLobby", old_lobby)

	if was_active:
		_set_world_traffic_suppressed(false)
		if not was_host:
			GameState.time_frozen = false
			GameState.time_speed_scale = 1.0
			GameState.admin_world_state_changed.emit()
		GameState.show_toast("Disconnected from convoy.")
	_refresh_hud_pill()


func is_online() -> bool:
	return _transport != null and bool(_transport.call("is_active"))


func is_host() -> bool:
	return _transport != null and bool(_transport.call("is_host"))


func get_status_summary() -> Dictionary:
	var active: bool = is_online()
	var host_flag: bool = is_host()
	var mode_str: String = str(_transport.call("get_mode")) if _transport != null else "enet"
	var peers_out: Array[Dictionary] = []
	var avg_rtt: int = 0
	var local_ref: Vector3 = _get_local_reference_pos()

	if active:
		var rtt_sum: int = 0
		var rtt_count: int = 0
		if not host_flag:
			var host_rtt: int = _measured_rtt_ms if _measured_rtt_ms > 0 else int(_transport.call("get_peer_rtt_ms", 1))
			if host_rtt > 0:
				avg_rtt = host_rtt
		for pid_var: Variant in _peer_names.keys():
			var pid: int = int(pid_var)
			var pname: String = str(_peer_names[pid])
			var dist_m: int = 0
			var on_foot: bool = false
			if _last_peer_states.has(pid):
				var st: Dictionary = _last_peer_states[pid] as Dictionary
				on_foot = bool(st.get("on_foot", false))
				var ref_target: Vector3 = (st.get("player_pos", st.get("pos", local_ref)) as Vector3) if on_foot else (st.get("pos", local_ref) as Vector3)
				dist_m = int(round(local_ref.distance_to(ref_target)))
			var prtt: int = int(_peer_rtts.get(pid, 0))
			if prtt <= 0:
				prtt = int(_transport.call("get_peer_rtt_ms", pid))
			if host_flag and prtt > 0:
				rtt_sum += prtt
				rtt_count += 1
			peers_out.append({
				"peer_id": pid,
				"name": pname,
				"distance_m": dist_m,
				"rtt_ms": prtt,
				"on_foot": on_foot
			})
		if host_flag and rtt_count > 0:
			avg_rtt = int(round(float(rtt_sum) / float(rtt_count)))

	var peer_count: int = (1 + _peer_names.size()) if active else 0
	return {
		"active": active,
		"is_host": host_flag,
		"transport_mode": mode_str,
		"lobby_id": get_steam_lobby_id(),
		"peer_count": peer_count,
		"max_players": MAX_PLAYERS,
		"rtt_ms": avg_rtt,
		"tx_kbs": _tx_kbs,
		"rx_kbs": _rx_kbs,
		"peers": peers_out,
		"address": _last_address,
		"port": _last_port
	}


func regroup_to_friend() -> bool:
	if not is_online() or _car_proxies.is_empty():
		return false
	var target_pid: int = -1
	if _car_proxies.has(1):
		target_pid = 1
	else:
		for pid_var: Variant in _car_proxies.keys():
			target_pid = int(pid_var)
			break
	if target_pid < 0:
		return false

	var proxy: Node3D = _car_proxies[target_pid] as Node3D
	if not is_instance_valid(proxy):
		return false
	var target_origin: Vector3 = proxy.call("get_target_world_position") as Vector3
	var p_basis: Basis = proxy.global_basis
	var back_dir: Vector3 = p_basis.z
	back_dir.y = 0.0
	if back_dir.length_squared() < 0.001:
		back_dir = Vector3(0.0, 0.0, 1.0)
	back_dir = back_dir.normalized()
	var right_dir: Vector3 = p_basis.x
	right_dir.y = 0.0
	if right_dir.length_squared() < 0.001:
		right_dir = Vector3(1.0, 0.0, 0.0)
	right_dir = right_dir.normalized()

	var spawn_pos: Vector3 = target_origin + back_dir * 8.0 + right_dir * 3.4 + Vector3(0.0, 0.45, 0.0)
	var spawn_yaw: float = atan2(-(-back_dir).x, -(-back_dir).z)

	var world: Node = _get_current_world()
	if world != null and world.has_method("force_stream_around"):
		world.call("force_stream_around", spawn_pos)

	var car: RigidBody3D = GameState.get_active_vehicle() as RigidBody3D
	if is_instance_valid(car):
		car.global_transform = Transform3D(Basis(Vector3.UP, spawn_yaw), spawn_pos)
		car.linear_velocity = Vector3.ZERO
		car.angular_velocity = Vector3.ZERO
		car.sleeping = false
		car.reset_physics_interpolation()
		var chase: Node3D = car.get_node_or_null("ChaseCameraPivot") as Node3D
		if chase != null:
			chase.global_position = spawn_pos + Vector3(0.0, 1.35, 0.0)
			chase.reset_physics_interpolation()

	var player: Node = get_tree().get_first_node_in_group("player")
	if player is CharacterBody3D:
		var pnode: CharacterBody3D = player as CharacterBody3D
		if not GameState.is_driving:
			pnode.global_position = spawn_pos + right_dir * 2.2 + Vector3(0.0, 0.25, 0.0)
			pnode.rotation.y = spawn_yaw
			pnode.velocity = Vector3.ZERO
			pnode.reset_physics_interpolation()

	var friend_name: String = str(_peer_names.get(target_pid, "Friend"))
	GameState.show_toast("Regrouped behind %s!" % friend_name)
	return true


func on_world_ready(world_node: Node) -> void:
	_attached_world = world_node
	_clear_proxy_nodes_only()
	_proxy_root = null
	if is_online():
		_ensure_proxy_root()
		for pid_var: Variant in _peer_names.keys():
			var pid: int = int(pid_var)
			_ensure_peer_proxies(pid, str(_peer_names[pid]))
			if _last_peer_states.has(pid):
				_apply_state_to_proxies(pid, _last_peer_states[pid] as Dictionary)
		_set_world_traffic_suppressed(true)
		if _pending_safe_join_sep and not is_host():
			_pending_safe_join_sep = false
			call_deferred("_apply_safe_join_separation", _last_local_pos)
	else:
		_set_world_traffic_suppressed(false)
	_refresh_hud_pill()


func load_net_prefs() -> Dictionary:
	var defaults: Dictionary = {
		"player_name": "Driver",
		"driver_style": "leather",
		"address": "127.0.0.1",
		"port": DEFAULT_PORT
	}
	if not FileAccess.file_exists(PREFS_PATH):
		return defaults
	var f: FileAccess = FileAccess.open(PREFS_PATH, FileAccess.READ)
	if f == null:
		return defaults
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return defaults
	var d: Dictionary = parsed as Dictionary
	return {
		"player_name": _sanitize_name(str(d.get("player_name", "Driver"))),
		"driver_style": _sanitize_driver_style(str(d.get("driver_style", "leather"))),
		"address": str(d.get("address", "127.0.0.1")).strip_edges(),
		"port": clampi(int(d.get("port", DEFAULT_PORT)), 1024, 65535)
	}


func save_net_prefs(player_name: String, address: String, port: int) -> void:
	if GameState._is_audit_mode():
		return
	var f: FileAccess = FileAccess.open(PREFS_PATH, FileAccess.WRITE)
	if f == null:
		return
	var payload: Dictionary = {
		"player_name": _sanitize_name(player_name),
		"driver_style": _sanitize_driver_style(_local_driver_style),
		"address": address.strip_edges(),
		"port": clampi(port, 1024, 65535)
	}
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()


func get_local_driver_style() -> String:
	return _local_driver_style


func set_local_driver_style(style_id: String) -> void:
	_local_driver_style = _sanitize_driver_style(style_id)
	save_net_prefs(_local_player_name, _last_address, _last_port)
	if get_tree() != null:
		get_tree().call_group("local_driver_visual", "set_driver_style", _local_driver_style)
	if is_online() and multiplayer != null and not multiplayer.get_peers().is_empty():
		if is_host():
			rx_peer_style.rpc(multiplayer.get_unique_id(), _local_driver_style)
		else:
			rx_driver_style.rpc_id(1, _local_driver_style)


func _sanitize_driver_style(raw_style: String) -> String:
	var clean: String = raw_style.strip_edges().to_lower()
	return clean if DRIVER_STYLES.has(clean) else "leather"


func _apply_peer_style(peer_id: int, style_id: String) -> void:
	var clean_style: String = _sanitize_driver_style(style_id)
	_peer_styles[peer_id] = clean_style
	if _car_proxies.has(peer_id) and is_instance_valid(_car_proxies[peer_id] as Node):
		var cp: Node = _car_proxies[peer_id] as Node
		if cp.has_method("set_driver_style"):
			cp.call("set_driver_style", clean_style)
	if _player_proxies.has(peer_id) and is_instance_valid(_player_proxies[peer_id] as Node):
		var pp: Node = _player_proxies[peer_id] as Node
		if pp.has_method("set_driver_style"):
			pp.call("set_driver_style", clean_style)


func _process(delta: float) -> void:
	if _steam_initialized and Engine.has_singleton("Steam"):
		Engine.get_singleton("Steam").call("run_callbacks")

	if not is_online():
		return

	var bw: Vector2 = _transport.call("sample_bandwidth_kbps", delta) as Vector2
	_tx_kbs = bw.x
	_rx_kbs = bw.y

	var mp: MultiplayerAPI = multiplayer
	var connected_peers: PackedInt32Array = mp.get_peers() if mp != null else PackedInt32Array()

	if not connected_peers.is_empty():
		var state: Dictionary = _build_local_state_dict()
		var moving: bool = _is_local_state_active(state)
		var interval: float = SEND_INTERVAL_MOVING if moving else SEND_INTERVAL_IDLE
		_send_accum += delta
		if _send_accum >= interval:
			_send_accum = 0.0
			_seq = (_seq + 1) & 0xFFFF
			state["seq"] = _seq
			var raw: PackedByteArray = PACKET_SCRIPT.call("encode_state", state) as PackedByteArray
			if not raw.is_empty():
				var my_id: int = mp.get_unique_id()
				if is_host():
					for pid: int in connected_peers:
						rx_state_packet.rpc_id(pid, my_id, raw)
						_transport.call("record_tx", raw.size())
				elif not _joining_in_progress:
					rx_state_packet.rpc_id(1, my_id, raw)
					_transport.call("record_tx", raw.size())

			# Relay driving inputs when locally driving a teammate's car
			var lplayer: Node = get_tree().get_first_node_in_group("player")
			if lplayer != null and bool(lplayer.get("is_in_remote_vehicle")) and int(lplayer.get("remote_vehicle_seat_index")) == 1:
				var target_owner: int = int(lplayer.get("remote_vehicle_owner_id"))
				var dinp: Dictionary = lplayer.call("get_remote_drive_inputs") as Dictionary
				var thr: float = float(dinp.get("throttle", 0.0))
				var str_v: float = float(dinp.get("steer", 0.0))
				var hb_v: bool = bool(dinp.get("handbrake", false))
				var hrn_v: bool = bool(dinp.get("horn", false))
				if is_host() or target_owner == 1:
					rx_remote_drive_input.rpc_id(target_owner, target_owner, thr, 0.0, str_v, hb_v, hrn_v)
				else:
					rx_remote_drive_input.rpc_id(1, target_owner, thr, 0.0, str_v, hb_v, hrn_v)

		if is_host():
			_world_sync_accum += delta
			var tod_changed: bool = absf(GameState.time_of_day - _last_sync_tod) > 0.25
			var w_changed: bool = GameState.weather_mode != _last_sync_weather
			var frz_changed: bool = GameState.time_frozen != _last_sync_frozen
			var spd_changed: bool = absf(GameState.time_speed_scale - _last_sync_speed) > 0.01
			if _world_sync_accum >= WORLD_SYNC_INTERVAL or tod_changed or w_changed or frz_changed or spd_changed:
				_world_sync_accum = 0.0
				_broadcast_world_sync(0)
		elif not _joining_in_progress:
			_ping_accum += delta
			if _ping_accum >= PING_INTERVAL:
				_ping_accum = 0.0
				rx_ping.rpc_id(1, Time.get_ticks_msec())

	if _sleep_vote_active:
		_sleep_vote_timer -= delta
		if is_host() and _sleep_vote_timer <= 0.0:
			_broadcast_sleep_cancel("Sleep request timed out.")
		else:
			_refresh_sleep_banner()

	_hud_accum += delta
	if _hud_accum >= HUD_REFRESH_INTERVAL:
		_hud_accum = 0.0
		_refresh_distance_labels()
		_refresh_hud_pill()


func _unhandled_input(event: InputEvent) -> void:
	if not _sleep_vote_active or not is_online():
		return
	if GameState.is_map_editor_active or get_tree().paused:
		return
	if get_viewport() != null and get_viewport().gui_get_focus_owner() != null:
		return
	if not (event is InputEventKey):
		return
	var ke: InputEventKey = event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	if ke.keycode == KEY_Y:
		_submit_local_sleep_approval()
		get_viewport().set_input_as_handled()
	elif ke.keycode == KEY_BACKSPACE:
		_cancel_local_sleep_vote()
		get_viewport().set_input_as_handled()


@rpc("any_peer", "call_remote", "unreliable_ordered")
func rx_state_packet(sender_id: int, raw: PackedByteArray) -> void:
	if not is_online() or raw.is_empty():
		return
	var rpc_sender: int = multiplayer.get_remote_sender_id()
	var actual_sender: int = sender_id
	if is_host():
		actual_sender = rpc_sender
	elif rpc_sender != 1:
		return
	if actual_sender <= 0 or actual_sender == multiplayer.get_unique_id():
		return

	_transport.call("record_rx", raw.size())
	var state: Dictionary = PACKET_SCRIPT.call("decode_state", raw) as Dictionary
	if state.is_empty():
		return

	if not _peer_names.has(actual_sender):
		_peer_names[actual_sender] = "Driver %d" % actual_sender
	_last_peer_states[actual_sender] = state
	_apply_state_to_proxies(actual_sender, state)

	# Host relays client snapshots to all other connected clients (3-4 player mesh)
	if is_host():
		for other_id: int in multiplayer.get_peers():
			if other_id != actual_sender:
				rx_state_packet.rpc_id(other_id, actual_sender, raw)
				_transport.call("record_tx", raw.size())


func _canonical_expedition_id(raw_id: String) -> String:
	return "timber_ridge_highway" if raw_id == "safranbolu_bartin" else raw_id


func _get_local_route_checksum() -> int:
	var world: Node = _get_current_world()
	if world != null:
		var rules: Variant = world.get("peninsula")
		if rules != null and rules.has_method("get_route_checksum"):
			return int(rules.call("get_route_checksum"))
	return 0


func _apply_safe_join_separation(host_pos: Vector3) -> void:
	var car: RigidBody3D = GameState.get_active_vehicle() as RigidBody3D
	if not is_instance_valid(car):
		return
	for pid_var: Variant in _car_proxies.keys():
		var cp: Node3D = _car_proxies[pid_var] as Node3D
		if is_instance_valid(cp) and cp.has_method("trigger_ghost_grace"):
			cp.call("trigger_ghost_grace", 3.0)
	var world_guest: Node = _get_current_world()
	if world_guest != null and world_guest.has_method("relocate_local_trio_to_guest_garage"):
		if bool(world_guest.call("relocate_local_trio_to_guest_garage", true)):
			_join_sep_done = true
			return
	if host_pos.distance_to(car.global_position) > 5.5:
		return
	var right_dir: Vector3 = car.global_basis.x
	right_dir.y = 0.0
	if right_dir.length_squared() < 0.001:
		right_dir = Vector3(1.0, 0.0, 0.0)
	right_dir = right_dir.normalized()
	var back_dir: Vector3 = car.global_basis.z
	back_dir.y = 0.0
	if back_dir.length_squared() < 0.001:
		back_dir = Vector3(0.0, 0.0, 1.0)
	back_dir = back_dir.normalized()
	var target_pos: Vector3 = host_pos + right_dir * 5.0 + back_dir * 6.5
	var world: Node = _get_current_world()
	if world != null:
		var rules: Variant = world.get("peninsula")
		if rules != null and rules.has_method("sample_terrain_y"):
			var gy: float = float(rules.call("sample_terrain_y", target_pos.x, target_pos.z))
			target_pos.y = maxf(gy + 0.55, host_pos.y + 0.35)
		else:
			target_pos.y = host_pos.y + 0.45
		if world.has_method("force_stream_around"):
			world.call("force_stream_around", target_pos)
	else:
		target_pos.y = host_pos.y + 0.45
	var yaw: float = car.global_rotation.y
	car.global_transform = Transform3D(Basis(Vector3.UP, yaw), target_pos)
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	car.sleeping = false
	car.reset_physics_interpolation()
	_join_sep_done = true


@rpc("any_peer", "call_remote", "unreliable")
func rx_ping(sent_msec: int) -> void:
	if not is_host() or not is_online():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if sender > 0:
		rx_pong.rpc_id(sender, sent_msec)


@rpc("authority", "call_remote", "unreliable")
func rx_pong(sent_msec: int) -> void:
	if is_host() or not is_online():
		return
	var sample_ms: int = clampi(Time.get_ticks_msec() - sent_msec, 1, 2000)
	if _measured_rtt_ms <= 0:
		_measured_rtt_ms = sample_ms
	else:
		_measured_rtt_ms = int(round(lerpf(float(_measured_rtt_ms), float(sample_ms), 0.35)))
	rx_peer_rtt.rpc_id(1, _measured_rtt_ms)


@rpc("any_peer", "call_remote", "unreliable")
func rx_peer_rtt(rtt_ms: int) -> void:
	if not is_host() or not is_online():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if sender > 0:
		_peer_rtts[sender] = clampi(rtt_ms, 1, 2000)


@rpc("authority", "call_remote", "reliable")
func rx_world_sync(
	expedition_id: String,
	world_seed: int,
	time_of_day: float,
	weather_mode: String,
	host_pos: Vector3,
	route_checksum: int = 0,
	time_frozen: bool = false,
	time_speed_scale: float = 1.0
) -> void:
	if is_host():
		return
	var canon_exp_id: String = _canonical_expedition_id(expedition_id)
	var world: Node = _get_current_world()
	var cur_exp_id: String = _canonical_expedition_id(GameState.expedition_id)
	var cur_seed: int = GameState.world_seed
	if world != null:
		var rules: Variant = world.get("peninsula")
		if rules != null:
			cur_exp_id = _canonical_expedition_id(str(rules.get("expedition_id")))
			cur_seed = int(rules.get("world_seed"))

	var clamped_speed: float = clampf(time_speed_scale, 0.0, 50.0)
	if cur_exp_id != canon_exp_id or cur_seed != world_seed:
		GameState.time_of_day = time_of_day
		GameState.weather_mode = weather_mode
		GameState.time_frozen = time_frozen
		GameState.time_speed_scale = clamped_speed
		_last_local_pos = host_pos
		_pending_safe_join_sep = true
		_join_sep_done = false
		_route_mismatch_warned = false
		GameState.start_expedition(canon_exp_id, world_seed)
		return

	var local_checksum: int = _get_local_route_checksum()
	if route_checksum != 0 and local_checksum != 0 and route_checksum != local_checksum and not _route_mismatch_warned:
		_route_mismatch_warned = true
		GameState.show_toast("Route geometry mismatch with host! Both players must be on the same git version.")

	if not _join_sep_done:
		_join_sep_done = true
		_apply_safe_join_separation(host_pos)

	GameState.time_of_day = time_of_day
	GameState.weather_mode = weather_mode
	GameState.time_frozen = time_frozen
	GameState.time_speed_scale = clamped_speed
	var atm: Node = get_tree().get_first_node_in_group("atmosphere_controller")
	if atm != null and atm.has_method("set_admin_world_state"):
		atm.call("set_admin_world_state", time_of_day, weather_mode, time_frozen, clamped_speed, true)
	elif atm != null and atm.has_method("set_time_and_weather"):
		atm.call("set_time_and_weather", time_of_day, weather_mode)


@rpc("any_peer", "call_remote", "reliable")
func rx_hello(sender_name: String, driver_style: String = "leather") -> void:
	var rpc_sender: int = multiplayer.get_remote_sender_id()
	if rpc_sender <= 0:
		return
	var clean_name: String = _sanitize_name(sender_name)
	var clean_style: String = _sanitize_driver_style(driver_style)
	_peer_names[rpc_sender] = clean_name
	_peer_styles[rpc_sender] = clean_style
	_ensure_peer_proxies(rpc_sender, clean_name)
	if _car_proxies.has(rpc_sender):
		(_car_proxies[rpc_sender] as Node3D).call("set_display_name", clean_name)
	if _player_proxies.has(rpc_sender):
		(_player_proxies[rpc_sender] as Node3D).call("set_display_name", clean_name)
	_apply_peer_style(rpc_sender, clean_style)

	if is_host():
		for other_id: int in multiplayer.get_peers():
			if other_id != rpc_sender:
				rx_peer_name.rpc_id(other_id, rpc_sender, clean_name, clean_style)
				if _peer_names.has(other_id):
					rx_peer_name.rpc_id(rpc_sender, other_id, str(_peer_names[other_id]), str(_peer_styles.get(other_id, "leather")))
		_broadcast_world_sync(rpc_sender)
	_sync_local_car_and_cargo_to_peer(rpc_sender)
	GameState.show_toast("%s joined the convoy!" % clean_name)
	_refresh_hud_pill()


@rpc("authority", "call_remote", "reliable")
func rx_peer_name(target_peer_id: int, peer_name: String, driver_style: String = "leather") -> void:
	if is_host() or target_peer_id == multiplayer.get_unique_id():
		return
	var clean_name: String = _sanitize_name(peer_name)
	var clean_style: String = _sanitize_driver_style(driver_style)
	_peer_names[target_peer_id] = clean_name
	_peer_styles[target_peer_id] = clean_style
	if _car_proxies.has(target_peer_id):
		(_car_proxies[target_peer_id] as Node3D).call("set_display_name", clean_name)
	if _player_proxies.has(target_peer_id):
		(_player_proxies[target_peer_id] as Node3D).call("set_display_name", clean_name)
	_apply_peer_style(target_peer_id, clean_style)


@rpc("any_peer", "call_remote", "reliable")
func rx_driver_style(style_id: String) -> void:
	if not is_online():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if sender <= 0:
		return
	var clean_style: String = _sanitize_driver_style(style_id)
	_apply_peer_style(sender, clean_style)
	if is_host():
		for other_id: int in multiplayer.get_peers():
			if other_id != sender:
				rx_peer_style.rpc_id(other_id, sender, clean_style)


@rpc("authority", "call_remote", "reliable")
func rx_peer_style(target_peer_id: int, style_id: String) -> void:
	if is_host() or target_peer_id == multiplayer.get_unique_id():
		return
	_apply_peer_style(target_peer_id, style_id)


@rpc("any_peer", "call_remote", "reliable")
func rx_bump_impulse(impulse: Vector3) -> void:
	if not is_online():
		return
	var car: RigidBody3D = GameState.get_active_vehicle() as RigidBody3D
	if not is_instance_valid(car):
		return
	var safe_imp: Vector3 = impulse
	safe_imp.y = clampf(safe_imp.y, -150.0, 220.0)
	if safe_imp.length() > MAX_BUMP_IMPULSE:
		safe_imp = safe_imp.normalized() * MAX_BUMP_IMPULSE
	var safe_mass: float = maxf(car.mass, 500.0)
	var dv: Vector3 = safe_imp / safe_mass
	if dv.length() > MAX_BUMP_DELTA_V:
		safe_imp = dv.normalized() * MAX_BUMP_DELTA_V * safe_mass
	car.sleeping = false
	car.apply_central_impulse(safe_imp)


func _on_proxy_bump_detected(target_peer_id: int, impulse: Vector3) -> void:
	if not is_online():
		return
	var local_car: RigidBody3D = GameState.get_active_vehicle() as RigidBody3D
	if is_instance_valid(local_car):
		var local_imp: Vector3 = impulse * 0.45
		local_imp.y = clampf(local_imp.y, -120.0, 160.0)
		var safe_mass: float = maxf(local_car.mass, 500.0)
		if (local_imp / safe_mass).length() > MAX_BUMP_DELTA_V:
			local_imp = local_imp.normalized() * MAX_BUMP_DELTA_V * safe_mass
		local_car.sleeping = false
		local_car.apply_central_impulse(local_imp)
	rx_bump_impulse.rpc_id(target_peer_id, -impulse * 0.65)


func _on_peer_connected(peer_id: int) -> void:
	if not is_online():
		return
	if not _peer_names.has(peer_id):
		_peer_names[peer_id] = "Driver %d" % peer_id
	_ensure_peer_proxies(peer_id, str(_peer_names[peer_id]))
	rx_hello.rpc_id(peer_id, _local_player_name, _local_driver_style)
	if is_host():
		_broadcast_world_sync(peer_id)
	_refresh_hud_pill()


func _on_peer_disconnected(peer_id: int) -> void:
	var old_name: String = str(_peer_names.get(peer_id, "Driver"))
	_peer_names.erase(peer_id)
	_peer_styles.erase(peer_id)
	_peer_rtts.erase(peer_id)
	_last_peer_states.erase(peer_id)
	_eject_local_from_remote_seat_if_needed(peer_id)
	_clear_remote_occupants_on_local_car(peer_id)
	_remove_peer_proxies(peer_id)
	if _sleep_vote_active:
		if is_host():
			_broadcast_sleep_cancel("%s left — sleep cancelled." % old_name)
		else:
			_clear_sleep_vote_local()
	if is_online():
		GameState.show_toast("%s left the convoy." % old_name)
	_refresh_hud_pill()


func _on_connected_to_server() -> void:
	_joining_in_progress = false
	_set_world_traffic_suppressed(true)
	rx_hello.rpc_id(1, _local_player_name, _local_driver_style)
	if _steam_lobby_id > 0:
		GameState.show_toast("Joined Steam convoy (Valve SDR)!")
	else:
		GameState.show_toast("Joined convoy at %s:%d!" % [_last_address, _last_port])
	_refresh_hud_pill()


func _on_connection_failed() -> void:
	_joining_in_progress = false
	var was_steam: bool = _steam_lobby_id > 0
	disconnect_convoy()
	if was_steam:
		GameState.show_toast("Could not connect to Steam lobby host.")
	else:
		GameState.show_toast("Could not connect to %s:%d." % [_last_address, _last_port])


func _on_server_disconnected() -> void:
	disconnect_convoy()
	GameState.show_toast("Convoy host closed the session.")


func broadcast_admin_world_state_now() -> void:
	if not is_online() or not is_host() or multiplayer == null:
		return
	_world_sync_accum = 0.0
	_broadcast_world_sync(0)


func _broadcast_world_sync(target_peer_id: int) -> void:
	var exp_id: String = _canonical_expedition_id(GameState.expedition_id)
	var seed_val: int = GameState.world_seed
	var route_checksum: int = _get_local_route_checksum()
	var world: Node = _get_current_world()
	if world != null:
		var rules: Variant = world.get("peninsula")
		if rules != null:
			exp_id = _canonical_expedition_id(str(rules.get("expedition_id")))
			seed_val = int(rules.get("world_seed"))
	var tod: float = GameState.time_of_day
	var weather: String = GameState.weather_mode
	var frozen: bool = GameState.time_frozen
	var speed_scale: float = clampf(GameState.time_speed_scale, 0.0, 50.0)
	var host_pos: Vector3 = _get_local_reference_pos()
	_last_sync_tod = tod
	_last_sync_weather = weather
	_last_sync_frozen = frozen
	_last_sync_speed = speed_scale

	if target_peer_id > 0:
		rx_world_sync.rpc_id(target_peer_id, exp_id, seed_val, tod, weather, host_pos, route_checksum, frozen, speed_scale)
	else:
		rx_world_sync.rpc(exp_id, seed_val, tod, weather, host_pos, route_checksum, frozen, speed_scale)


func is_local_player_stopped() -> bool:
	if GameState.is_driving:
		var car: RigidBody3D = GameState.get_active_vehicle() as RigidBody3D
		if is_instance_valid(car) and car.linear_velocity.length() * 3.6 > 3.5:
			return false
		return true
	var player: Node = get_tree().get_first_node_in_group("player")
	if player is CharacterBody3D:
		var hv: Vector3 = (player as CharacterBody3D).velocity
		if Vector2(hv.x, hv.z).length() > 2.0:
			return false
	var parked_car: RigidBody3D = GameState.get_active_vehicle() as RigidBody3D
	if is_instance_valid(parked_car) and parked_car.linear_velocity.length() * 3.6 > 3.5:
		return false
	return true


func try_request_coop_sleep(sleep_kind: String, cost: int = 0) -> bool:
	if not is_online() or multiplayer == null or multiplayer.get_peers().is_empty():
		return false
	if not is_local_player_stopped():
		GameState.show_toast("Pull over and stop completely before requesting sleep!")
		return true
	if cost > 0 and GameState.money < cost:
		GameState.show_toast("Not enough cash! ($%d needed)" % cost)
		return true
	var my_id: int = multiplayer.get_unique_id()
	if _sleep_vote_active:
		if not _sleep_vote_approvals.has(my_id):
			_submit_local_sleep_approval()
		else:
			GameState.show_toast("Waiting for friend(s) to approve sleep (%d/%d)..." % [_sleep_vote_approvals.size(), 1 + multiplayer.get_peers().size()])
		return true

	if is_host():
		_start_sleep_vote_as_host(my_id, _local_player_name, sleep_kind, cost)
	else:
		rx_sleep_propose.rpc_id(1, my_id, _local_player_name, sleep_kind, cost)
	return true


func _start_sleep_vote_as_host(requester_id: int, requester_name: String, sleep_kind: String, cost: int) -> void:
	_sleep_vote_active = true
	_sleep_vote_kind = sleep_kind
	_sleep_vote_cost = cost
	_sleep_vote_requester_id = requester_id
	_sleep_vote_requester_name = _sanitize_name(requester_name)
	_sleep_vote_approvals.clear()
	_sleep_vote_approvals[requester_id] = true
	_sleep_vote_timer = SLEEP_VOTE_TIMEOUT
	for pid: int in multiplayer.get_peers():
		rx_sleep_propose.rpc_id(pid, requester_id, _sleep_vote_requester_name, sleep_kind, cost)
	_refresh_sleep_banner()
	_check_sleep_vote_complete()


func _submit_local_sleep_approval() -> void:
	if not _sleep_vote_active or not is_online():
		return
	var my_id: int = multiplayer.get_unique_id()
	if _sleep_vote_approvals.has(my_id):
		return
	if not is_local_player_stopped():
		GameState.show_toast("Stop your car first to approve sleep!")
		return
	_sleep_vote_approvals[my_id] = true
	if is_host():
		for pid: int in multiplayer.get_peers():
			rx_sleep_vote.rpc_id(pid, my_id, true)
		_refresh_sleep_banner()
		_check_sleep_vote_complete()
	else:
		rx_sleep_vote.rpc_id(1, my_id, true)
		_refresh_sleep_banner()


func _cancel_local_sleep_vote() -> void:
	if not _sleep_vote_active or not is_online():
		return
	if is_host():
		_broadcast_sleep_cancel("%s declined sleep." % _local_player_name)
	else:
		rx_sleep_vote.rpc_id(1, multiplayer.get_unique_id(), false)


func _broadcast_sleep_cancel(reason: String) -> void:
	_clear_sleep_vote_local()
	if is_online():
		for pid: int in multiplayer.get_peers():
			rx_sleep_cancel.rpc_id(pid, reason)
	GameState.show_toast(reason)


func _clear_sleep_vote_local() -> void:
	_sleep_vote_active = false
	_sleep_vote_kind = ""
	_sleep_vote_cost = 0
	_sleep_vote_requester_id = 0
	_sleep_vote_requester_name = ""
	_sleep_vote_approvals.clear()
	_sleep_vote_timer = 0.0
	if _sleep_banner != null:
		_sleep_banner.visible = false


func _check_sleep_vote_complete() -> void:
	if not is_host() or not _sleep_vote_active:
		return
	var needed: int = 1 + multiplayer.get_peers().size()
	if _sleep_vote_approvals.size() < needed:
		return
	var kind: String = _sleep_vote_kind
	var cost: int = _sleep_vote_cost
	var payer_id: int = _sleep_vote_requester_id
	var target_tod: float = 7.5 if kind == "motel" else fposmod(GameState.time_of_day + 2.5, 24.0)
	var new_weather: String = GameState.weather_mode
	if kind == "motel":
		var morning_pool: Array[String] = ["sunny", "sunny", "mist"]
		new_weather = morning_pool[randi() % morning_pool.size()]
	_clear_sleep_vote_local()
	for pid: int in multiplayer.get_peers():
		rx_sleep_execute.rpc_id(pid, kind, target_tod, new_weather, cost, payer_id)
	_apply_sleep_execution(kind, target_tod, new_weather, cost, payer_id)


func _apply_sleep_execution(sleep_kind: String, target_tod: float, new_weather: String, cost: int, payer_id: int) -> void:
	if multiplayer != null and payer_id == multiplayer.get_unique_id() and cost > 0:
		GameState.spend_money(cost)
	GameState.time_of_day = target_tod
	GameState.weather_mode = new_weather
	_last_sync_tod = target_tod
	_last_sync_weather = new_weather
	var atm: Node = get_tree().get_first_node_in_group("atmosphere_controller")
	if atm != null and atm.has_method("set_time_and_weather"):
		atm.call("set_time_and_weather", target_tod, new_weather)
	if sleep_kind == "motel":
		GameState.reset_fatigue()
		GameState.buzz_level = 0.0
		GameState.buzz_changed.emit(0.0)
		GameState.request_nap_fade(1.1)
		AudioManager.play_sfx("box_drop", -12.0, 0.68)
		GameState.save_game()
		GameState.show_toast("All drivers rested! A fresh morning begins (07:30).")
	else:
		GameState.fatigue_level = maxf(0.35, GameState.fatigue_level - 0.45)
		GameState.fatigue_changed.emit(GameState.fatigue_level)
		GameState.reduce_buzz(0.35)
		GameState.request_nap_fade(0.95)
		AudioManager.play_sfx("box_drop", -12.0, 0.72)
		GameState.show_toast("Convoy seat nap complete (+2.5h).")


@rpc("any_peer", "call_remote", "reliable")
func rx_sleep_propose(requester_id: int, requester_name: String, sleep_kind: String, cost: int) -> void:
	if not is_online():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if is_host():
		if _sleep_vote_active:
			return
		var actual_name: String = str(_peer_names.get(sender, requester_name))
		_start_sleep_vote_as_host(sender, actual_name, sleep_kind, cost)
	elif sender == 1:
		_sleep_vote_active = true
		_sleep_vote_kind = sleep_kind
		_sleep_vote_cost = cost
		_sleep_vote_requester_id = requester_id
		_sleep_vote_requester_name = _sanitize_name(requester_name)
		_sleep_vote_approvals.clear()
		_sleep_vote_approvals[requester_id] = true
		_sleep_vote_timer = SLEEP_VOTE_TIMEOUT
		_refresh_sleep_banner()


@rpc("any_peer", "call_remote", "reliable")
func rx_sleep_vote(voter_id: int, approved: bool) -> void:
	if not is_online() or not _sleep_vote_active:
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if is_host():
		if not approved:
			var dname: String = str(_peer_names.get(sender, "Driver"))
			_broadcast_sleep_cancel("%s declined sleep." % dname)
			return
		_sleep_vote_approvals[sender] = true
		for pid: int in multiplayer.get_peers():
			if pid != sender:
				rx_sleep_vote.rpc_id(pid, sender, true)
		_refresh_sleep_banner()
		_check_sleep_vote_complete()
	elif sender == 1 and approved:
		_sleep_vote_approvals[voter_id] = true
		_refresh_sleep_banner()


@rpc("authority", "call_remote", "reliable")
func rx_sleep_cancel(reason: String) -> void:
	if is_host():
		return
	_clear_sleep_vote_local()
	GameState.show_toast(reason)


@rpc("authority", "call_remote", "reliable")
func rx_sleep_execute(sleep_kind: String, target_tod: float, new_weather: String, cost: int, payer_id: int) -> void:
	if is_host():
		return
	_clear_sleep_vote_local()
	_apply_sleep_execution(sleep_kind, target_tod, new_weather, cost, payer_id)


func get_sleep_vote_state() -> Dictionary:
	return {
		"active": _sleep_vote_active,
		"kind": _sleep_vote_kind,
		"requester_name": _sleep_vote_requester_name,
		"approvals": _sleep_vote_approvals.size(),
		"needed": (1 + multiplayer.get_peers().size()) if (is_online() and multiplayer != null) else 1
	}


func _build_local_state_dict() -> Dictionary:
	var car: RigidBody3D = GameState.get_active_vehicle() as RigidBody3D
	var on_foot: bool = not GameState.is_driving
	var pos: Vector3 = Vector3.ZERO
	var vel: Vector3 = Vector3.ZERO
	var rot: Vector3 = Vector3.ZERO
	var steer: float = 0.0
	var hl_mode: int = 0
	var braking: bool = false
	var hazards: bool = false
	var door_l: bool = false
	var door_r: bool = false
	var hood: bool = false
	var trunk: bool = false
	var driver_window_open: float = 0.0
	var passenger_window_open: float = 0.0
	var window_arm: bool = false
	var handbrake_anim: bool = false
	var seated_owner_id: int = 0
	var seat_index: int = 0
	var head_yaw: float = 0.0
	var overheat_steam: bool = false
	var horn: bool = false
	var spec_id: String = "wagon"
	var paint_color: Color = GameState.get_paint_color(GameState.car_paint_id)
	var my_id: int = multiplayer.get_unique_id() if multiplayer != null else 1

	if is_instance_valid(car):
		pos = car.global_position
		vel = car.linear_velocity
		rot = car.global_rotation
		steer = float(car.get("_steer_angle"))
		hl_mode = int(car.get("headlight_mode"))
		hazards = bool(car.get("hazards_on"))
		door_l = bool(car.get("is_door_l_open"))
		door_r = bool(car.get("is_door_r_open"))
		hood = bool(car.get("is_hood_open"))
		trunk = bool(car.get("is_trunk_open"))
		driver_window_open = float(car.get("driver_window_open"))
		passenger_window_open = float(car.get("passenger_window_open"))
		window_arm = bool(car.get("window_arm_resting"))
		handbrake_anim = (float(car.get("handbrake_anim_timer")) > 0.0) or bool(car.get("handbrake_key_held"))
		if bool(car.get("is_occupied")) and handbrake_anim:
			window_arm = false
		spec_id = str(car.get("car_spec_id"))
		var temp_c: float = float(car.get("engine_temp"))
		overheat_steam = bool(car.get("engine_overheat_stalled")) or temp_c >= 105.0
		braking = bool(car.get("_is_braking_lights"))
		if bool(car.get("is_occupied")) and not GameState.is_map_editor_active:
			on_foot = false
			seated_owner_id = my_id
			seat_index = 1
			head_yaw = float(car.call("get_cockpit_look_yaw")) if car.has_method("get_cockpit_look_yaw") else 0.0
			var fwd_spd: float = vel.dot(-car.global_basis.z)
			if Input.is_action_pressed("jump_handbrake") or (Input.is_action_pressed("move_backward") and fwd_spd > 0.35) or (Input.is_action_pressed("move_forward") and fwd_spd < -0.35):
				braking = true
			if DisplayServer.get_name() != "headless" and get_viewport().gui_get_focus_owner() == null and Input.is_physical_key_pressed(KEY_X):
				horn = true
		elif bool(car.get("is_passenger_occupied")) and not GameState.is_map_editor_active:
			on_foot = false
			seated_owner_id = my_id
			seat_index = 2
			window_arm = bool(car.get("passenger_window_arm_resting"))
			head_yaw = float(car.call("get_cockpit_look_yaw")) if car.has_method("get_cockpit_look_yaw") else 0.0
		var paint_mats_var: Variant = car.get("_body_paint_mats")
		if paint_mats_var is Array and not (paint_mats_var as Array).is_empty():
			var first_mat: Variant = (paint_mats_var as Array)[0]
			if first_mat is ShaderMaterial:
				var col_var: Variant = (first_mat as ShaderMaterial).get_shader_parameter("paint_color")
				if col_var is Color:
					paint_color = col_var as Color

	var p_pos: Vector3 = pos
	var p_yaw: float = rot.y
	var flashlight: bool = false
	var player: Node = get_tree().get_first_node_in_group("player")
	if player is Node3D:
		var pn: Node3D = player as Node3D
		p_pos = pn.global_position
		p_yaw = pn.rotation.y
		if bool(player.get("is_in_remote_vehicle")):
			on_foot = false
			seated_owner_id = int(player.get("remote_vehicle_owner_id"))
			seat_index = int(player.get("remote_vehicle_seat_index"))
			if seat_index == 1 and Input.is_action_pressed("jump_handbrake"):
				handbrake_anim = true
				window_arm = false
			head_yaw = float(player.call("get_remote_seat_look_yaw")) if player.has_method("get_remote_seat_look_yaw") else 0.0
	var rv: Node = get_tree().get_first_node_in_group("road_vices")
	if rv != null:
		flashlight = bool(rv.get("flashlight_on"))

	return {
		"pos": pos,
		"vel": vel,
		"rot_euler": rot,
		"steer": steer,
		"headlight_mode": hl_mode,
		"braking": braking,
		"hazards": hazards,
		"door_l": door_l,
		"door_r": door_r,
		"hood": hood,
		"trunk": trunk,
		"driver_window_open": driver_window_open,
		"passenger_window_open": passenger_window_open,
		"window_arm": window_arm,
		"handbrake_anim": handbrake_anim,
		"seated_owner_id": seated_owner_id,
		"seat_index": seat_index,
		"head_yaw": head_yaw,
		"on_foot": on_foot,
		"overheat_steam": overheat_steam,
		"horn": horn,
		"flashlight": flashlight,
		"spec_id": spec_id,
		"paint_color": paint_color,
		"player_pos": p_pos,
		"player_yaw": p_yaw
	}


func _is_local_state_active(state: Dictionary) -> bool:
	var vel: Vector3 = state.get("vel", Vector3.ZERO) as Vector3
	var cur_ref: Vector3 = (state.get("player_pos", Vector3.ZERO) as Vector3) if bool(state.get("on_foot", false)) else (state.get("pos", Vector3.ZERO) as Vector3)
	var moved: bool = cur_ref.distance_squared_to(_last_local_pos) > 0.0025
	_last_local_pos = cur_ref
	if vel.length() > 0.25 or moved:
		return true
	if absf(float(state.get("steer", 0.0))) > 0.03:
		return true
	if bool(state.get("horn", false)) or bool(state.get("braking", false)) or bool(state.get("hazards", false)) or bool(state.get("window_arm", false)) or bool(state.get("handbrake_anim", false)):
		return true
	return false


func _apply_state_to_proxies(peer_id: int, state: Dictionary) -> void:
	var pname: String = str(_peer_names.get(peer_id, "Driver %d" % peer_id))
	_ensure_peer_proxies(peer_id, pname)
	var now_sec: float = float(Time.get_ticks_msec()) * 0.001
	var on_foot: bool = bool(state.get("on_foot", false))
	var seated_owner_id: int = int(state.get("seated_owner_id", 0))
	var seat_index: int = int(state.get("seat_index", 0))
	var head_yaw: float = float(state.get("head_yaw", 0.0))
	if not on_foot and seated_owner_id == 0:
		seated_owner_id = peer_id
		seat_index = 1

	var driving_own_car: bool = (not on_foot and seated_owner_id == peer_id and seat_index == 1)
	if _car_proxies.has(peer_id):
		var cp: Node3D = _car_proxies[peer_id] as Node3D
		if is_instance_valid(cp):
			cp.call("apply_snapshot", state, now_sec)
			if cp.has_method("set_nametag_visible"):
				cp.call("set_nametag_visible", driving_own_car)
	if _player_proxies.has(peer_id):
		var pp: Node3D = _player_proxies[peer_id] as Node3D
		if is_instance_valid(pp):
			var my_id: int = multiplayer.get_unique_id() if multiplayer != null else 1
			var seated_veh: Node3D = null
			var veh_steer: float = float(state.get("steer", 0.0))
			if not on_foot and seat_index > 0:
				if seated_owner_id == my_id:
					seated_veh = GameState.get_active_vehicle() as Node3D
					if is_instance_valid(seated_veh):
						veh_steer = float(seated_veh.get("_steer_angle"))
				elif _car_proxies.has(seated_owner_id):
					seated_veh = _car_proxies[seated_owner_id] as Node3D
					if is_instance_valid(seated_veh):
						veh_steer = float(seated_veh.get("_smoothed_steer"))
			pp.call(
				"apply_convoy_state",
				on_foot,
				state.get("player_pos", state.get("pos", Vector3.ZERO)) as Vector3,
				float(state.get("player_yaw", 0.0)),
				bool(state.get("flashlight", false)),
				seated_veh,
				seat_index,
				head_yaw,
				veh_steer,
				driving_own_car,
				bool(state.get("window_arm", false)),
				bool(state.get("handbrake_anim", false))
			)
	_refresh_proxy_seat_occupants()


func _ensure_proxy_root() -> Node3D:
	if is_instance_valid(_proxy_root):
		return _proxy_root
	var world: Node = _get_current_world()
	if world == null:
		return null
	var existing: Node = world.get_node_or_null("ConvoyProxies")
	if existing is Node3D:
		_proxy_root = existing as Node3D
		return _proxy_root
	_proxy_root = Node3D.new()
	_proxy_root.name = "ConvoyProxies"
	world.add_child(_proxy_root)
	return _proxy_root


func _ensure_peer_proxies(peer_id: int, peer_name: String) -> void:
	var root: Node3D = _ensure_proxy_root()
	if root == null:
		return
	if not _car_proxies.has(peer_id) or not is_instance_valid(_car_proxies[peer_id] as Node):
		var cp: AnimatableBody3D = REMOTE_CAR_SCRIPT.new() as AnimatableBody3D
		cp.name = "RemoteCar_%d" % peer_id
		cp.set("peer_id", peer_id)
		cp.set("display_name", peer_name)
		cp.connect("bump_detected", _on_proxy_bump_detected)
		if cp.has_signal("part_interact_requested"):
			cp.connect("part_interact_requested", _on_remote_car_part_interact)
		root.add_child(cp)
		_car_proxies[peer_id] = cp
	if not _player_proxies.has(peer_id) or not is_instance_valid(_player_proxies[peer_id] as Node):
		var pp: Node3D = REMOTE_PLAYER_SCRIPT.new() as Node3D
		pp.name = "RemotePlayer_%d" % peer_id
		pp.set("peer_id", peer_id)
		pp.set("display_name", peer_name)
		pp.set("driver_style", _sanitize_driver_style(str(_peer_styles.get(peer_id, "leather"))))
		root.add_child(pp)
		_player_proxies[peer_id] = pp


func _remove_peer_proxies(peer_id: int) -> void:
	if _car_proxies.has(peer_id):
		var cp: Node = _car_proxies[peer_id] as Node
		if is_instance_valid(cp):
			cp.queue_free()
		_car_proxies.erase(peer_id)
	if _player_proxies.has(peer_id):
		var pp: Node = _player_proxies[peer_id] as Node
		if is_instance_valid(pp):
			pp.queue_free()
		_player_proxies.erase(peer_id)


func _clear_proxy_nodes_only() -> void:
	_car_proxies.clear()
	_player_proxies.clear()


func _clear_all_proxies() -> void:
	for pid_var: Variant in _car_proxies.keys():
		var cp: Node = _car_proxies[pid_var] as Node
		if is_instance_valid(cp):
			cp.queue_free()
	for pid_var: Variant in _player_proxies.keys():
		var pp: Node = _player_proxies[pid_var] as Node
		if is_instance_valid(pp):
			pp.queue_free()
	_car_proxies.clear()
	_player_proxies.clear()
	if is_instance_valid(_proxy_root):
		_proxy_root.queue_free()
	_proxy_root = null


func _set_world_traffic_suppressed(suppressed: bool) -> void:
	var world: Node = _get_current_world()
	if world != null and world.has_method("set_convoy_traffic_suppressed"):
		world.call("set_convoy_traffic_suppressed", suppressed)


func _get_current_world() -> Node:
	if is_instance_valid(_attached_world):
		return _attached_world
	var tree: SceneTree = get_tree()
	if tree != null and tree.current_scene != null:
		return tree.current_scene
	return null


func _get_local_reference_pos() -> Vector3:
	if GameState.is_driving:
		var car: Node3D = GameState.get_active_vehicle() as Node3D
		if is_instance_valid(car):
			return car.global_position
	var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	if is_instance_valid(player):
		return player.global_position
	var car_fb: Node3D = GameState.get_active_vehicle() as Node3D
	return car_fb.global_position if is_instance_valid(car_fb) else Vector3.ZERO


func _refresh_distance_labels() -> void:
	var local_ref: Vector3 = _get_local_reference_pos()
	for pid_var: Variant in _car_proxies.keys():
		var cp: Node = _car_proxies[pid_var] as Node
		if is_instance_valid(cp):
			cp.call("update_distance_label", local_ref)
	for pid_var: Variant in _player_proxies.keys():
		var pp: Node = _player_proxies[pid_var] as Node
		if is_instance_valid(pp):
			pp.call("update_distance_label", local_ref)


func _build_hud_pill() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "ConvoyHudLayer"
	_hud_layer.layer = 12
	_hud_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_hud_layer)

	_hud_panel = PanelContainer.new()
	_hud_panel.name = "ConvoyHudPill"
	_hud_panel.anchor_left = 1.0
	_hud_panel.anchor_right = 1.0
	_hud_panel.anchor_top = 0.0
	_hud_panel.anchor_bottom = 0.0
	_hud_panel.offset_left = -336.0
	_hud_panel.offset_right = -16.0
	_hud_panel.offset_top = 48.0
	_hud_panel.offset_bottom = 102.0
	_hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_panel.visible = false

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.10, 0.13, 0.80)
	style.border_color = Color(0.95, 0.68, 0.28, 0.72)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	_hud_panel.add_theme_stylebox_override("panel", style)
	_hud_layer.add_child(_hud_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	_hud_panel.add_child(vbox)

	_hud_title_lbl = Label.new()
	_hud_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hud_title_lbl.add_theme_font_size_override("font_size", 13)
	_hud_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.44))
	vbox.add_child(_hud_title_lbl)

	_hud_peers_lbl = Label.new()
	_hud_peers_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hud_peers_lbl.add_theme_font_size_override("font_size", 11)
	_hud_peers_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.92, 0.92))
	vbox.add_child(_hud_peers_lbl)

	# Top-center co-op sleep consensus banner
	_sleep_banner = PanelContainer.new()
	_sleep_banner.name = "SleepConsensusBanner"
	_sleep_banner.anchor_left = 0.5
	_sleep_banner.anchor_right = 0.5
	_sleep_banner.anchor_top = 0.0
	_sleep_banner.anchor_bottom = 0.0
	_sleep_banner.offset_left = -270.0
	_sleep_banner.offset_right = 270.0
	_sleep_banner.offset_top = 56.0
	_sleep_banner.offset_bottom = 98.0
	_sleep_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sleep_banner.visible = false
	var s_style: StyleBoxFlat = StyleBoxFlat.new()
	s_style.bg_color = Color(0.10, 0.12, 0.17, 0.92)
	s_style.border_color = Color(0.98, 0.78, 0.36, 0.92)
	s_style.set_border_width_all(2)
	s_style.set_corner_radius_all(8)
	s_style.content_margin_left = 14.0
	s_style.content_margin_right = 14.0
	s_style.content_margin_top = 8.0
	s_style.content_margin_bottom = 8.0
	_sleep_banner.add_theme_stylebox_override("panel", s_style)
	_hud_layer.add_child(_sleep_banner)

	_sleep_banner_lbl = Label.new()
	_sleep_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sleep_banner_lbl.add_theme_font_size_override("font_size", 13)
	_sleep_banner_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.72))
	_sleep_banner.add_child(_sleep_banner_lbl)


func _refresh_sleep_banner() -> void:
	if _sleep_banner == null or _sleep_banner_lbl == null:
		return
	if not _sleep_vote_active or not is_online():
		_sleep_banner.visible = false
		return
	_sleep_banner.visible = true
	var kind_lbl: String = "Motel Rest" if _sleep_vote_kind == "motel" else "Car Seat Nap"
	var needed: int = 1 + multiplayer.get_peers().size()
	var got: int = _sleep_vote_approvals.size()
	var my_id: int = multiplayer.get_unique_id()
	if _sleep_vote_approvals.has(my_id):
		_sleep_banner_lbl.text = "%s (%d/%d) — Waiting for friend... [Backspace] Cancel" % [kind_lbl, got, needed]
	else:
		_sleep_banner_lbl.text = "%s wants to sleep (%s, %d/%d) — Stop & press [Y] Approve • [Backspace] Decline" % [_sleep_vote_requester_name, kind_lbl, got, needed]


func _refresh_hud_pill() -> void:
	if _hud_panel == null:
		return
	var active: bool = is_online()
	_hud_panel.visible = active
	if not active:
		return
	var s: Dictionary = get_status_summary()
	var total_kbs: float = float(s["tx_kbs"]) + float(s["rx_kbs"])
	var rtt: int = int(s["rtt_ms"])
	var peer_count: int = int(s["peer_count"])
	var max_p: int = int(s["max_players"])
	var is_steam: bool = str(s["transport_mode"]) == "steam"
	var tag: String = "STEAM CONVOY" if is_steam else "CONVOY"
	var ping_str: String = ("SDR" if (is_steam and rtt == 0) else ("%d ms" % rtt))
	_hud_title_lbl.text = "%s (%d/%d) • %s • %.1f KB/s" % [tag, peer_count, max_p, ping_str, total_kbs]

	var peers_arr: Array = s["peers"] as Array
	if peers_arr.is_empty():
		_hud_peers_lbl.text = "Waiting for friends..." if bool(s["is_host"]) else "Connecting..."
	else:
		var parts: PackedStringArray = PackedStringArray()
		for p_var: Variant in peers_arr:
			var p: Dictionary = p_var as Dictionary
			var mode_str: String = " (foot)" if bool(p["on_foot"]) else ""
			parts.append("%s %d m%s" % [str(p["name"]), int(p["distance_m"]), mode_str])
		_hud_peers_lbl.text = " • ".join(parts)


func _sanitize_name(raw_name: String) -> String:
	var clean: String = raw_name.strip_edges()
	if clean.is_empty():
		return "Driver"
	return clean.left(20)


# --- Pass 3: Cross-Player Vehicle Interaction, Seats, Remote Drive & Synced Cargo ---

func _refresh_proxy_seat_occupants() -> void:
	var my_id: int = multiplayer.get_unique_id() if multiplayer != null else 1
	var local_player: Node = get_tree().get_first_node_in_group("player")
	var my_rem_owner: int = 0
	var my_rem_seat: int = 0
	if local_player != null and bool(local_player.get("is_in_remote_vehicle")):
		my_rem_owner = int(local_player.get("remote_vehicle_owner_id"))
		my_rem_seat = int(local_player.get("remote_vehicle_seat_index"))

	for owner_var: Variant in _car_proxies.keys():
		var owner_id: int = int(owner_var)
		var cp: Node3D = _car_proxies[owner_id] as Node3D
		if not is_instance_valid(cp) or not cp.has_method("set_seat_occupants"):
			continue
		var drv_id: int = 0
		var pas_id: int = 0
		if my_rem_owner == owner_id:
			if my_rem_seat == 1:
				drv_id = my_id
			elif my_rem_seat == 2:
				pas_id = my_id
		for pid_var: Variant in _last_peer_states.keys():
			var pid: int = int(pid_var)
			var st: Dictionary = _last_peer_states[pid] as Dictionary
			if bool(st.get("on_foot", false)):
				continue
			var s_owner: int = int(st.get("seated_owner_id", 0))
			var s_idx: int = int(st.get("seat_index", 0))
			if s_owner == 0:
				s_owner = pid
				s_idx = 1
			if s_owner == owner_id:
				if s_idx == 1:
					drv_id = pid
				elif s_idx == 2:
					pas_id = pid
		cp.call("set_seat_occupants", drv_id, pas_id)


func _on_remote_car_part_interact(owner_peer_id: int, action: String) -> void:
	if not is_online() or multiplayer == null:
		return
	if action == "enter_driver_seat":
		_request_remote_seat(owner_peer_id, 1)
		return
	if action == "enter_passenger_seat":
		_request_remote_seat(owner_peer_id, 2)
		return
	if is_host() or owner_peer_id == 1:
		rx_vehicle_part_cmd.rpc_id(owner_peer_id, owner_peer_id, action)
	else:
		rx_vehicle_part_cmd.rpc_id(1, owner_peer_id, action)


@rpc("any_peer", "call_remote", "reliable")
func rx_vehicle_part_cmd(target_owner_id: int, action: String) -> void:
	if not is_online() or multiplayer == null:
		return
	var my_id: int = multiplayer.get_unique_id()
	if target_owner_id != my_id:
		if is_host() and target_owner_id > 0:
			rx_vehicle_part_cmd.rpc_id(target_owner_id, target_owner_id, action)
		return
	var car: Node = GameState.get_active_vehicle() as Node
	if car == null or not car.has_method("apply_remote_part_command"):
		return
	if bool(car.call("apply_remote_part_command", action)):
		_broadcast_local_part_state(car, 0)


func _broadcast_local_part_state(car: Node, target_peer_id: int) -> void:
	if not is_online() or multiplayer == null or car == null:
		return
	var my_id: int = multiplayer.get_unique_id()
	var d_l: bool = bool(car.get("is_door_l_open"))
	var d_r: bool = bool(car.get("is_door_r_open"))
	var hd: bool = bool(car.get("is_hood_open"))
	var tr: bool = bool(car.get("is_trunk_open"))
	var win: float = float(car.get("driver_window_open"))
	if target_peer_id > 0:
		rx_vehicle_part_state.rpc_id(target_peer_id, my_id, d_l, d_r, hd, tr, win)
	elif is_host():
		for pid: int in multiplayer.get_peers():
			rx_vehicle_part_state.rpc_id(pid, my_id, d_l, d_r, hd, tr, win)
	else:
		rx_vehicle_part_state.rpc_id(1, my_id, d_l, d_r, hd, tr, win)


@rpc("any_peer", "call_remote", "reliable")
func rx_vehicle_part_state(owner_id: int, door_l: bool, door_r: bool, hood: bool, trunk: bool, window_open: float) -> void:
	if not is_online():
		return
	var rpc_sender: int = multiplayer.get_remote_sender_id()
	if _car_proxies.has(owner_id):
		var cp: Node3D = _car_proxies[owner_id] as Node3D
		if is_instance_valid(cp) and cp.has_method("apply_immediate_part_state"):
			cp.call("apply_immediate_part_state", door_l, door_r, hood, trunk, window_open)
	if is_host() and rpc_sender == owner_id:
		for other_id: int in multiplayer.get_peers():
			if other_id != owner_id:
				rx_vehicle_part_state.rpc_id(other_id, owner_id, door_l, door_r, hood, trunk, window_open)


func _request_remote_seat(target_owner_id: int, seat_index: int) -> void:
	if not is_online() or multiplayer == null:
		return
	var my_id: int = multiplayer.get_unique_id()
	if target_owner_id == my_id or target_owner_id <= 0:
		return
	if is_host() or target_owner_id == 1:
		rx_seat_request.rpc_id(target_owner_id, target_owner_id, my_id, seat_index)
	else:
		rx_seat_request.rpc_id(1, target_owner_id, my_id, seat_index)


@rpc("any_peer", "call_remote", "reliable")
func rx_seat_request(target_owner_id: int, requester_id: int, seat_index: int) -> void:
	if not is_online() or multiplayer == null:
		return
	var rpc_sender: int = multiplayer.get_remote_sender_id()
	var actual_req: int = requester_id if (is_host() == false and rpc_sender == 1) else rpc_sender
	var my_id: int = multiplayer.get_unique_id()
	if target_owner_id != my_id:
		if is_host() and target_owner_id > 0:
			rx_seat_request.rpc_id(target_owner_id, target_owner_id, actual_req, seat_index)
		return

	var car: Node = GameState.get_active_vehicle() as Node
	if car == null:
		_send_seat_grant(actual_req, my_id, seat_index, false, "Vehicle unavailable.")
		return
	var granted: bool = false
	var reason: String = ""
	if seat_index == 1:
		if bool(car.get("is_occupied")) or int(car.get("remote_driver_peer_id")) != 0:
			reason = "Driver seat is already occupied."
		elif not bool(car.get("is_door_l_open")):
			reason = "Open the driver door first."
		else:
			car.set("remote_driver_peer_id", actual_req)
			granted = true
	elif seat_index == 2:
		if int(car.get("remote_passenger_peer_id")) != 0:
			reason = "Passenger seat is already occupied."
		elif not bool(car.get("is_door_r_open")):
			reason = "Open the passenger door first."
		else:
			car.set("remote_passenger_peer_id", actual_req)
			granted = true
	else:
		reason = "Invalid seat."
	_send_seat_grant(actual_req, my_id, seat_index, granted, reason)


func _send_seat_grant(requester_id: int, owner_id: int, seat_index: int, granted: bool, reason: String) -> void:
	if is_host() or requester_id == 1:
		rx_seat_grant.rpc_id(requester_id, owner_id, requester_id, seat_index, granted, reason)
	else:
		rx_seat_grant.rpc_id(1, owner_id, requester_id, seat_index, granted, reason)


@rpc("any_peer", "call_remote", "reliable")
func rx_seat_grant(owner_id: int, occupant_id: int, seat_index: int, granted: bool, reason: String) -> void:
	if not is_online() or multiplayer == null:
		return
	var my_id: int = multiplayer.get_unique_id()
	if occupant_id != my_id:
		if is_host() and occupant_id > 0:
			rx_seat_grant.rpc_id(occupant_id, owner_id, occupant_id, seat_index, granted, reason)
		return
	if not granted:
		if not reason.is_empty():
			GameState.show_toast(reason)
		return
	if not _car_proxies.has(owner_id):
		return
	var proxy: Node3D = _car_proxies[owner_id] as Node3D
	var player: Node = get_tree().get_first_node_in_group("player")
	if is_instance_valid(proxy) and player != null and player.has_method("enter_remote_vehicle_seat"):
		player.call("enter_remote_vehicle_seat", proxy, owner_id, seat_index)
		_refresh_proxy_seat_occupants()


func notify_local_left_remote_seat(owner_peer_id: int, seat_index: int) -> void:
	if not is_online() or multiplayer == null or owner_peer_id <= 0:
		return
	var my_id: int = multiplayer.get_unique_id()
	if is_host() or owner_peer_id == 1:
		rx_seat_leave.rpc_id(owner_peer_id, owner_peer_id, my_id, seat_index)
	else:
		rx_seat_leave.rpc_id(1, owner_peer_id, my_id, seat_index)
	_refresh_proxy_seat_occupants()


@rpc("any_peer", "call_remote", "reliable")
func rx_seat_leave(target_owner_id: int, occupant_id: int, seat_index: int) -> void:
	if not is_online() or multiplayer == null:
		return
	var rpc_sender: int = multiplayer.get_remote_sender_id()
	var actual_occ: int = occupant_id if (is_host() == false and rpc_sender == 1) else rpc_sender
	var my_id: int = multiplayer.get_unique_id()
	if target_owner_id != my_id:
		if is_host() and target_owner_id > 0:
			rx_seat_leave.rpc_id(target_owner_id, target_owner_id, actual_occ, seat_index)
		return
	var car: Node = GameState.get_active_vehicle() as Node
	if car == null:
		return
	if seat_index == 1 and int(car.get("remote_driver_peer_id")) == actual_occ:
		if car.has_method("clear_remote_driver"):
			car.call("clear_remote_driver")
	elif seat_index == 2 and int(car.get("remote_passenger_peer_id")) == actual_occ:
		car.set("remote_passenger_peer_id", 0)
	_refresh_proxy_seat_occupants()


@rpc("any_peer", "call_remote", "unreliable_ordered")
func rx_remote_drive_input(target_owner_id: int, throttle: float, brake: float, steer: float, handbrake: bool, horn: bool) -> void:
	if not is_online() or multiplayer == null:
		return
	var sender: int = multiplayer.get_remote_sender_id()
	var my_id: int = multiplayer.get_unique_id()
	if target_owner_id != my_id:
		if is_host() and target_owner_id > 0:
			rx_remote_drive_input.rpc_id(target_owner_id, target_owner_id, throttle, brake, steer, handbrake, horn)
		return
	var car: Node = GameState.get_active_vehicle() as Node
	if car != null and car.has_method("set_remote_drive_input"):
		car.call("set_remote_drive_input", sender, {
			"throttle": clampf(throttle, -1.0, 1.0),
			"brake": clampf(brake, 0.0, 1.0),
			"steer": clampf(steer, -1.0, 1.0),
			"handbrake": handbrake,
			"horn": horn
		})


func _eject_local_from_remote_seat_if_needed(owner_peer_id: int) -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	if player == null or not bool(player.get("is_in_remote_vehicle")):
		return
	if owner_peer_id == 0 or int(player.get("remote_vehicle_owner_id")) == owner_peer_id:
		if player.has_method("exit_remote_vehicle_seat"):
			player.call("exit_remote_vehicle_seat", true)


func _clear_remote_occupants_on_local_car(peer_id: int) -> void:
	var car: Node = GameState.get_active_vehicle() as Node
	if car == null:
		return
	if peer_id == 0 or int(car.get("remote_driver_peer_id")) == peer_id:
		if car.has_method("clear_remote_driver"):
			car.call("clear_remote_driver")
	if peer_id == 0 or int(car.get("remote_passenger_peer_id")) == peer_id:
		car.set("remote_passenger_peer_id", 0)


func _ensure_cargo_net_id(item: Node) -> String:
	var cid: String = str(item.get("net_cargo_id"))
	if cid.is_empty():
		_cargo_seq += 1
		var my_id: int = multiplayer.get_unique_id() if multiplayer != null else 1
		cid = "%d_%d_%d" % [my_id, Time.get_ticks_msec(), _cargo_seq]
		item.set("net_cargo_id", cid)
	_net_cargo_registry[cid] = item
	return cid


func on_local_cargo_picked_up(item: Node) -> void:
	if not is_online() or multiplayer == null or item == null:
		return
	var cid: String = _ensure_cargo_net_id(item)
	var prev_owner: int = int(item.get("net_owner_peer_id"))
	item.set("net_owner_peer_id", 0)
	_broadcast_cargo_pickup(cid, prev_owner)


func on_local_cargo_secured_in_car(_car: Node, item: Node) -> void:
	if not is_online() or multiplayer == null or item == null:
		return
	var my_id: int = multiplayer.get_unique_id()
	var cid: String = _ensure_cargo_net_id(item)
	item.set("net_owner_peer_id", my_id)
	var spec: Dictionary = item.call("serialize_cargo_spec") as Dictionary
	var item3d: Node3D = item as Node3D
	_broadcast_cargo_sync(my_id, cid, true, item3d.position, item3d.rotation, spec)


func on_local_cargo_dropped(item: Node, drop_transform: Transform3D, _drop_vel: Vector3) -> void:
	if not is_online() or multiplayer == null or item == null:
		return
	var cid: String = _ensure_cargo_net_id(item)
	var spec: Dictionary = item.call("serialize_cargo_spec") as Dictionary
	for owner_var: Variant in _car_proxies.keys():
		var owner_id: int = int(owner_var)
		var cp: Node3D = _car_proxies[owner_id] as Node3D
		if is_instance_valid(cp) and cp.has_method("is_point_in_cargo_volume") and bool(cp.call("is_point_in_cargo_volume", drop_transform.origin)):
			var anchor: Node3D = cp.call("get_cargo_anchor") as Node3D
			if anchor != null and item.has_method("secure_to_car"):
				item.call("secure_to_car", anchor)
				item.set("net_owner_peer_id", owner_id)
				var item3d: Node3D = item as Node3D
				var local_p: Vector3 = item3d.position
				var local_r: Vector3 = item3d.rotation
				if is_host() or owner_id == 1:
					rx_cargo_transfer.rpc_id(owner_id, cid, owner_id, local_p, local_r, spec)
				else:
					rx_cargo_transfer.rpc_id(1, cid, owner_id, local_p, local_r, spec)
				return
	item.set("net_owner_peer_id", 0)
	_broadcast_cargo_sync(0, cid, false, drop_transform.origin, drop_transform.basis.get_euler(), spec)


func _broadcast_cargo_pickup(cid: String, prev_owner: int) -> void:
	if not is_online() or multiplayer == null:
		return
	if is_host():
		for pid: int in multiplayer.get_peers():
			rx_cargo_pickup.rpc_id(pid, cid, prev_owner)
	else:
		rx_cargo_pickup.rpc_id(1, cid, prev_owner)


func _broadcast_cargo_sync(owner_id: int, cid: String, secured: bool, pos: Vector3, rot: Vector3, spec: Dictionary, target_peer_id: int = 0) -> void:
	if not is_online() or multiplayer == null:
		return
	if target_peer_id > 0:
		rx_cargo_sync.rpc_id(target_peer_id, owner_id, cid, secured, pos, rot, spec)
	elif is_host():
		for pid: int in multiplayer.get_peers():
			rx_cargo_sync.rpc_id(pid, owner_id, cid, secured, pos, rot, spec)
	else:
		rx_cargo_sync.rpc_id(1, owner_id, cid, secured, pos, rot, spec)


@rpc("any_peer", "call_remote", "reliable")
func rx_cargo_transfer(cid: String, target_owner_id: int, local_pos: Vector3, local_rot: Vector3, spec: Dictionary) -> void:
	if not is_online() or multiplayer == null:
		return
	var my_id: int = multiplayer.get_unique_id()
	if target_owner_id != my_id:
		if is_host() and target_owner_id > 0:
			rx_cargo_transfer.rpc_id(target_owner_id, cid, target_owner_id, local_pos, local_rot, spec)
		return
	var car: Node = GameState.get_active_vehicle() as Node
	if car == null or not car.has_method("get_cargo_anchor_node"):
		return
	var anchor: Node3D = car.call("get_cargo_anchor_node") as Node3D
	if anchor == null:
		return
	var item: Node = _get_or_spawn_net_cargo(cid, spec)
	if item != null:
		var i3d: Node3D = item as Node3D
		if bool(item.get("is_secured_in_trunk")) and item.get_parent() != anchor:
			item.call("unsecure_from_car", _get_current_world())
		i3d.position = local_pos
		i3d.rotation = local_rot
		item.call("secure_to_car", anchor)
		item.set("net_owner_peer_id", my_id)
		if car.has_method("notify_cargo_removed"):
			car.call("notify_cargo_removed")
		_broadcast_cargo_sync(my_id, cid, true, local_pos, local_rot, spec)


@rpc("any_peer", "call_remote", "reliable")
func rx_cargo_pickup(cid: String, prev_owner: int) -> void:
	if not is_online() or multiplayer == null:
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if _net_cargo_registry.has(cid):
		var old_item: Node = _net_cargo_registry[cid] as Node
		_net_cargo_registry.erase(cid)
		if is_instance_valid(old_item):
			old_item.queue_free()
	var my_id: int = multiplayer.get_unique_id()
	if prev_owner == my_id:
		var car: Node = GameState.get_active_vehicle() as Node
		if car != null and car.has_method("notify_cargo_removed"):
			car.call("notify_cargo_removed")
	if is_host():
		for pid: int in multiplayer.get_peers():
			if pid != sender:
				rx_cargo_pickup.rpc_id(pid, cid, prev_owner)


@rpc("any_peer", "call_remote", "reliable")
func rx_cargo_sync(owner_id: int, cid: String, secured: bool, pos: Vector3, rot: Vector3, spec: Dictionary) -> void:
	if not is_online() or multiplayer == null:
		return
	var sender: int = multiplayer.get_remote_sender_id()
	var item: Node = _get_or_spawn_net_cargo(cid, spec)
	if item == null:
		return
	item.set("net_owner_peer_id", owner_id)
	var i3d: Node3D = item as Node3D
	if secured and _car_proxies.has(owner_id):
		var cp: Node3D = _car_proxies[owner_id] as Node3D
		if is_instance_valid(cp) and cp.has_method("get_cargo_anchor"):
			var anchor: Node3D = cp.call("get_cargo_anchor") as Node3D
			if anchor != null:
				if item.get_parent() != anchor:
					item.call("unsecure_from_car", _get_current_world())
				i3d.position = pos
				i3d.rotation = rot
				item.call("secure_to_car", anchor)
	elif not secured:
		var world_node: Node3D = _get_current_world() as Node3D
		if world_node != null:
			item.call("drop", world_node, Transform3D(Basis.from_euler(rot), pos), Vector3.ZERO)
	if is_host():
		for pid: int in multiplayer.get_peers():
			if pid != sender:
				rx_cargo_sync.rpc_id(pid, owner_id, cid, secured, pos, rot, spec)


func _get_or_spawn_net_cargo(cid: String, spec: Dictionary) -> Node:
	if _net_cargo_registry.has(cid):
		var existing: Node = _net_cargo_registry[cid] as Node
		if is_instance_valid(existing):
			return existing
	var world_node: Node = _get_current_world()
	if world_node == null:
		return null
	var item: Node = CARGO_SCENE.instantiate() as Node
	item.set("net_cargo_id", cid)
	world_node.add_child(item)
	item.call(
		"configure",
		str(spec.get("name", "Cargo")),
		str(spec.get("type", "standard")),
		float(spec.get("weight", 25.0)),
		int(spec.get("payout", 50)),
		str(spec.get("dest", "pinecrest_motel")),
		spec.get("size", Vector3(0.55, 0.4, 0.45)) as Vector3,
		spec.get("color", Color(0.76, 0.58, 0.36)) as Color
	)
	if spec.has("integrity"):
		item.set("integrity", float(spec["integrity"]))
	if spec.has("freshness_left"):
		item.set("freshness_left", float(spec["freshness_left"]))
	_net_cargo_registry[cid] = item
	return item


func _sync_local_car_and_cargo_to_peer(target_peer_id: int) -> void:
	if not is_online() or multiplayer == null or target_peer_id <= 0:
		return
	var car: Node = GameState.get_active_vehicle() as Node
	if car == null:
		return
	_broadcast_local_part_state(car, target_peer_id)
	if car.has_method("get_cargo_anchor_node"):
		var anchor: Node3D = car.call("get_cargo_anchor_node") as Node3D
		if anchor != null:
			var my_id: int = multiplayer.get_unique_id()
			for child: Node in anchor.get_children():
				if child is CargoItem and not bool(child.get("is_delivered")):
					var cid: String = _ensure_cargo_net_id(child)
					child.set("net_owner_peer_id", my_id)
					var spec: Dictionary = child.call("serialize_cargo_spec") as Dictionary
					var c3d: Node3D = child as Node3D
					_broadcast_cargo_sync(my_id, cid, true, c3d.position, c3d.rotation, spec, target_peer_id)
