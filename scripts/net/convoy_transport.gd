class_name ConvoyTransport
extends RefCounted

## Transport abstraction wrapping Godot's built-in ENetMultiplayerPeer.
## Isolating peer setup and telemetry here allows swapping ENet for GodotSteam later
## without touching packet encoding, proxies, or ConvoyNetManager gameplay logic.

const DEFAULT_PORT: int = 24594
const DEFAULT_MAX_CLIENTS: int = 3 # 1 host + 3 clients = 4 players total
const BANDWIDTH_SMOOTH_RATE: float = 4.0

var _peer: ENetMultiplayerPeer = null
var _is_active: bool = false
var _is_host: bool = false
var _port: int = DEFAULT_PORT
var _address: String = ""

var _tx_accum_bytes: int = 0
var _rx_accum_bytes: int = 0
var _tx_kbps: float = 0.0
var _rx_kbps: float = 0.0


func host(port: int = DEFAULT_PORT, max_clients: int = DEFAULT_MAX_CLIENTS) -> int:
	close()
	var enet: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var clamped_clients: int = clampi(max_clients, 1, 7)
	var err: Error = enet.create_server(port, clamped_clients)
	if err != OK:
		return int(err)
	_peer = enet
	_is_active = true
	_is_host = true
	_port = port
	_address = "0.0.0.0"
	_reset_bandwidth()
	return OK


func join(address: String, port: int = DEFAULT_PORT) -> int:
	close()
	var clean_addr: String = address.strip_edges()
	if clean_addr.is_empty():
		clean_addr = "127.0.0.1"
	var enet: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var err: Error = enet.create_client(clean_addr, port)
	if err != OK:
		return int(err)
	_peer = enet
	_is_active = true
	_is_host = false
	_port = port
	_address = clean_addr
	_reset_bandwidth()
	return OK


func close() -> void:
	if _peer != null:
		_peer.close()
		_peer = null
	_is_active = false
	_is_host = false
	_reset_bandwidth()


func get_peer() -> MultiplayerPeer:
	return _peer


func is_active() -> bool:
	return _is_active and _peer != null


func is_host() -> bool:
	return _is_active and _is_host


func get_port() -> int:
	return _port


func get_address() -> String:
	return _address


func get_peer_rtt_ms(peer_id: int) -> int:
	if _peer == null or not _is_active or peer_id < 1:
		return 0
	var pkt_peer: ENetPacketPeer = _peer.get_peer(peer_id)
	if pkt_peer == null:
		return 0
	if pkt_peer.get_state() != ENetPacketPeer.STATE_CONNECTED:
		return 0
	return maxi(0, int(round(pkt_peer.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))))


func record_tx(bytes: int) -> void:
	if bytes > 0:
		_tx_accum_bytes += bytes


func record_rx(bytes: int) -> void:
	if bytes > 0:
		_rx_accum_bytes += bytes


func sample_bandwidth_kbps(delta: float) -> Vector2:
	if delta > 0.0001:
		var inst_tx: float = (float(_tx_accum_bytes) / 1024.0) / delta
		var inst_rx: float = (float(_rx_accum_bytes) / 1024.0) / delta
		var alpha: float = clampf(delta * BANDWIDTH_SMOOTH_RATE, 0.0, 1.0)
		_tx_kbps = lerpf(_tx_kbps, inst_tx, alpha)
		_rx_kbps = lerpf(_rx_kbps, inst_rx, alpha)
		_tx_accum_bytes = 0
		_rx_accum_bytes = 0
	return Vector2(_tx_kbps, _rx_kbps)


func _reset_bandwidth() -> void:
	_tx_accum_bytes = 0
	_rx_accum_bytes = 0
	_tx_kbps = 0.0
	_rx_kbps = 0.0
