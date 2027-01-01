class_name ConvoyPacket
extends RefCounted

## Compact binary StreamPeerBuffer codec for high-frequency convoy state snapshots.
## Layout (little-endian):
##   Driving / Seated (39 bytes):
##     pos             : 3x float32 (12B)
##     vel             : 3x int16   (6B, *100 clamped)
##     rot_euler       : 3x int16   (6B, *10000 wrapped [-PI, PI])
##     steer_i8        : int8       (1B, *100 clamped)
##     flags_u16       : uint16     (2B, bitfield incl. headlight_mode 2b & spec_idx 2b)
##     paint_rgb       : 3x uint8   (3B)
##     seq_u16         : uint16     (2B)
##     window_open_u8  : uint8      (1B, 0..255 -> 0.0..1.0)
##     seated_owner_id : int32      (4B, 0 = not seated / on foot, else vehicle owner peer_id)
##     seat_index_u8   : uint8      (1B, 0 = none, 1 = driver, 2 = passenger)
##     head_yaw_i8     : int8       (1B, -127..127 -> [-PI*0.65, PI*0.65])
##   On-foot extension (+14 bytes = 53 bytes total):
##     player_pos      : 3x float32 (12B)
##     player_yaw_i16  : int16      (2B, *10000 wrapped [-PI, PI])

const LEGACY_BASE_SIZE: int = 32
const BASE_SIZE: int = 39
const ON_FOOT_SIZE: int = 53
const HEAD_YAW_MAX_RAD: float = PI * 0.65

const FLAG_HEADLIGHT_MASK: int = 0x0003
const FLAG_BRAKING: int = 1 << 2
const FLAG_HAZARDS: int = 1 << 3
const FLAG_DOOR_L: int = 1 << 4
const FLAG_DOOR_R: int = 1 << 5
const FLAG_HOOD: int = 1 << 6
const FLAG_TRUNK: int = 1 << 7
const FLAG_ON_FOOT: int = 1 << 8
const FLAG_OVERHEAT_STEAM: int = 1 << 9
const FLAG_HORN: int = 1 << 10
const FLAG_FLASHLIGHT: int = 1 << 11
const FLAG_SPEC_SHIFT: int = 12
const FLAG_SPEC_MASK: int = 0x0003
const FLAG_WINDOW_ARM: int = 1 << 14
const FLAG_HANDBRAKE_ANIM: int = 1 << 15

const SPEC_IDS: Array[String] = ["wagon", "touring_sedan", "compact_4x4"]


static func spec_id_to_idx(spec_id: String) -> int:
	var idx: int = SPEC_IDS.find(spec_id)
	return idx if idx >= 0 else 0


static func idx_to_spec_id(idx: int) -> String:
	if idx >= 0 and idx < SPEC_IDS.size():
		return SPEC_IDS[idx]
	return "wagon"


static func encode_state(d: Dictionary) -> PackedByteArray:
	var buf: StreamPeerBuffer = StreamPeerBuffer.new()
	buf.big_endian = false

	var pos: Vector3 = d.get("pos", Vector3.ZERO) as Vector3
	var vel: Vector3 = d.get("vel", Vector3.ZERO) as Vector3
	var rot: Vector3 = d.get("rot_euler", Vector3.ZERO) as Vector3
	var steer: float = float(d.get("steer", 0.0))
	var paint: Color = d.get("paint_color", Color(0.28, 0.56, 0.55)) as Color
	var seq: int = int(d.get("seq", 0)) & 0xFFFF

	var headlight_mode: int = clampi(int(d.get("headlight_mode", 0)), 0, 2)
	var on_foot: bool = bool(d.get("on_foot", false))
	var spec_idx: int = clampi(spec_id_to_idx(str(d.get("spec_id", "wagon"))), 0, 2)

	var flags: int = headlight_mode & FLAG_HEADLIGHT_MASK
	if bool(d.get("braking", false)):
		flags |= FLAG_BRAKING
	if bool(d.get("hazards", false)):
		flags |= FLAG_HAZARDS
	if bool(d.get("door_l", false)):
		flags |= FLAG_DOOR_L
	if bool(d.get("door_r", false)):
		flags |= FLAG_DOOR_R
	if bool(d.get("hood", false)):
		flags |= FLAG_HOOD
	if bool(d.get("trunk", false)):
		flags |= FLAG_TRUNK
	if on_foot:
		flags |= FLAG_ON_FOOT
	if bool(d.get("overheat_steam", false)):
		flags |= FLAG_OVERHEAT_STEAM
	if bool(d.get("horn", false)):
		flags |= FLAG_HORN
	if bool(d.get("flashlight", false)):
		flags |= FLAG_FLASHLIGHT
	if bool(d.get("window_arm", false)):
		flags |= FLAG_WINDOW_ARM
	if bool(d.get("handbrake_anim", false)):
		flags |= FLAG_HANDBRAKE_ANIM
	flags |= (spec_idx & FLAG_SPEC_MASK) << FLAG_SPEC_SHIFT

	buf.put_float(_safe_float(pos.x))
	buf.put_float(_safe_float(pos.y))
	buf.put_float(_safe_float(pos.z))

	buf.put_16(_pack_i16(vel.x * 100.0))
	buf.put_16(_pack_i16(vel.y * 100.0))
	buf.put_16(_pack_i16(vel.z * 100.0))

	buf.put_16(_pack_angle_i16(rot.x))
	buf.put_16(_pack_angle_i16(rot.y))
	buf.put_16(_pack_angle_i16(rot.z))

	buf.put_8(clampi(int(round(_safe_float(steer) * 100.0)), -127, 127))
	buf.put_u16(flags & 0xFFFF)

	buf.put_u8(clampi(int(round(clampf(paint.r, 0.0, 1.0) * 255.0)), 0, 255))
	buf.put_u8(clampi(int(round(clampf(paint.g, 0.0, 1.0) * 255.0)), 0, 255))
	buf.put_u8(clampi(int(round(clampf(paint.b, 0.0, 1.0) * 255.0)), 0, 255))

	buf.put_u16(seq)

	var win_open: float = clampf(float(d.get("driver_window_open", 0.0)), 0.0, 1.0)
	var pass_win_open: float = clampf(float(d.get("passenger_window_open", 0.0)), 0.0, 1.0)
	var seated_owner_id: int = int(d.get("seated_owner_id", 0))
	var seat_index: int = clampi(int(d.get("seat_index", 0)), 0, 2)
	var head_yaw: float = clampf(_safe_float(float(d.get("head_yaw", 0.0))), -HEAD_YAW_MAX_RAD, HEAD_YAW_MAX_RAD)
	var packed_seat_pass: int = (seat_index & 0x03) | (clampi(int(round(pass_win_open * 15.0)), 0, 15) << 4)

	buf.put_u8(clampi(int(round(win_open * 255.0)), 0, 255))
	buf.put_32(seated_owner_id)
	buf.put_u8(packed_seat_pass)
	buf.put_8(clampi(int(round((head_yaw / HEAD_YAW_MAX_RAD) * 127.0)), -127, 127))

	if on_foot:
		var p_pos: Vector3 = d.get("player_pos", pos) as Vector3
		var p_yaw: float = float(d.get("player_yaw", 0.0))
		buf.put_float(_safe_float(p_pos.x))
		buf.put_float(_safe_float(p_pos.y))
		buf.put_float(_safe_float(p_pos.z))
		buf.put_16(_pack_angle_i16(p_yaw))

	return buf.data_array


static func decode_state(bytes: PackedByteArray) -> Dictionary:
	if bytes.size() < LEGACY_BASE_SIZE:
		return {}

	var buf: StreamPeerBuffer = StreamPeerBuffer.new()
	buf.big_endian = false
	buf.data_array = bytes

	var px: float = buf.get_float()
	var py: float = buf.get_float()
	var pz: float = buf.get_float()
	if not (is_finite(px) and is_finite(py) and is_finite(pz)):
		return {}

	var vx: float = float(buf.get_16()) / 100.0
	var vy: float = float(buf.get_16()) / 100.0
	var vz: float = float(buf.get_16()) / 100.0

	var rx: float = float(buf.get_16()) / 10000.0
	var ry: float = float(buf.get_16()) / 10000.0
	var rz: float = float(buf.get_16()) / 10000.0

	var steer: float = float(buf.get_8()) / 100.0
	var flags: int = buf.get_u16()

	var pr: float = float(buf.get_u8()) / 255.0
	var pg: float = float(buf.get_u8()) / 255.0
	var pb: float = float(buf.get_u8()) / 255.0

	var seq: int = buf.get_u16()

	var win_open: float = 0.0
	var pass_win_open: float = 0.0
	var seated_owner_id: int = 0
	var seat_index: int = 0
	var head_yaw: float = 0.0
	var has_ext: bool = bytes.size() >= BASE_SIZE
	if has_ext:
		win_open = float(buf.get_u8()) / 255.0
		seated_owner_id = buf.get_32()
		var raw_seat_pass: int = buf.get_u8()
		seat_index = clampi(raw_seat_pass & 0x03, 0, 2)
		pass_win_open = float((raw_seat_pass >> 4) & 0x0F) / 15.0
		head_yaw = (float(buf.get_8()) / 127.0) * HEAD_YAW_MAX_RAD

	var on_foot: bool = (flags & FLAG_ON_FOOT) != 0
	var spec_idx: int = (flags >> FLAG_SPEC_SHIFT) & FLAG_SPEC_MASK

	var result: Dictionary = {
		"pos": Vector3(px, py, pz),
		"vel": Vector3(vx, vy, vz),
		"rot_euler": Vector3(rx, ry, rz),
		"steer": steer,
		"headlight_mode": clampi(flags & FLAG_HEADLIGHT_MASK, 0, 2),
		"braking": (flags & FLAG_BRAKING) != 0,
		"hazards": (flags & FLAG_HAZARDS) != 0,
		"door_l": (flags & FLAG_DOOR_L) != 0,
		"door_r": (flags & FLAG_DOOR_R) != 0,
		"hood": (flags & FLAG_HOOD) != 0,
		"trunk": (flags & FLAG_TRUNK) != 0,
		"on_foot": on_foot,
		"overheat_steam": (flags & FLAG_OVERHEAT_STEAM) != 0,
		"horn": (flags & FLAG_HORN) != 0,
		"flashlight": (flags & FLAG_FLASHLIGHT) != 0,
		"window_arm": (flags & FLAG_WINDOW_ARM) != 0,
		"handbrake_anim": (flags & FLAG_HANDBRAKE_ANIM) != 0,
		"spec_idx": spec_idx,
		"spec_id": idx_to_spec_id(spec_idx),
		"paint_color": Color(pr, pg, pb),
		"seq": seq,
		"driver_window_open": win_open,
		"passenger_window_open": pass_win_open,
		"seated_owner_id": seated_owner_id,
		"seat_index": seat_index,
		"head_yaw": head_yaw,
		"player_pos": Vector3(px, py, pz),
		"player_yaw": ry
	}

	if on_foot:
		var min_on_foot_size: int = ON_FOOT_SIZE if has_ext else (LEGACY_BASE_SIZE + 14)
		if bytes.size() < min_on_foot_size:
			return {}
		var fpx: float = buf.get_float()
		var fpy: float = buf.get_float()
		var fpz: float = buf.get_float()
		var fyaw: float = float(buf.get_16()) / 10000.0
		if not (is_finite(fpx) and is_finite(fpy) and is_finite(fpz)):
			return {}
		result["player_pos"] = Vector3(fpx, fpy, fpz)
		result["player_yaw"] = fyaw

	return result


static func _safe_float(v: float) -> float:
	return v if is_finite(v) else 0.0


static func _pack_i16(v: float) -> int:
	return clampi(int(round(_safe_float(v))), -32767, 32767)


static func _pack_angle_i16(rad: float) -> int:
	var wrapped: float = wrapf(_safe_float(rad), -PI, PI)
	return clampi(int(round(wrapped * 10000.0)), -32767, 32767)
