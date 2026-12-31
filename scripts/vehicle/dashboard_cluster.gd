class_name DashboardCluster
extends Node3D

const TEX_W: int = 512
const TEX_H: int = 180
const FACE_W: float = 0.352
const FACE_H: float = 0.122

const SPEED_CX: float = 104.0
const SPEED_CY: float = 96.0
const SPEED_R: float = 68.0
const SPEED_MAX: float = 160.0

const RPM_CX: float = 408.0
const RPM_CY: float = 96.0
const RPM_R: float = 68.0
const RPM_MAX: float = 6000.0

const FUEL_CX: float = 224.0
const FUEL_CY: float = 62.0
const MINI_R: float = 28.0

const TEMP_CX: float = 288.0
const TEMP_CY: float = 62.0

const GLYPHS_3X5: Dictionary = {
	"0": ["111", "101", "101", "101", "111"],
	"1": ["010", "110", "010", "010", "111"],
	"2": ["111", "001", "111", "100", "111"],
	"3": ["111", "001", "111", "001", "111"],
	"4": ["101", "101", "111", "001", "001"],
	"5": ["111", "100", "111", "001", "111"],
	"6": ["111", "100", "111", "101", "111"],
	"7": ["111", "001", "010", "010", "010"],
	"8": ["111", "101", "111", "101", "111"],
	"9": ["111", "101", "111", "001", "111"],
	"K": ["101", "101", "110", "101", "101"],
	"M": ["101", "111", "111", "101", "101"],
	"H": ["101", "101", "111", "101", "101"],
	"R": ["110", "101", "110", "101", "101"],
	"P": ["111", "101", "111", "100", "100"],
	"E": ["111", "100", "110", "100", "111"],
	"F": ["111", "100", "110", "100", "100"],
	"C": ["111", "100", "100", "100", "111"],
	"T": ["111", "010", "010", "010", "010"],
	"U": ["101", "101", "101", "101", "111"],
	"L": ["100", "100", "100", "100", "111"],
	"I": ["111", "010", "010", "010", "111"],
	"O": ["111", "101", "101", "101", "111"],
	"D": ["110", "101", "101", "101", "110"],
	"N": ["101", "111", "111", "111", "101"],
	"S": ["111", "100", "111", "001", "111"],
	"A": ["111", "101", "111", "101", "101"],
	"G": ["111", "100", "101", "101", "111"],
	"B": ["110", "101", "110", "101", "110"],
	"/": ["001", "001", "010", "100", "100"],
	" ": ["000", "000", "000", "000", "000"],
}

var _dial_mat: StandardMaterial3D = null
var _needle_mat: StandardMaterial3D = null
var _lcd_label: Label3D = null

var _speed_needle: Node3D = null
var _rpm_needle: Node3D = null
var _fuel_needle: Node3D = null
var _temp_needle: Node3D = null

var _lamp_headlights: StandardMaterial3D = null
var _lamp_hazards: StandardMaterial3D = null
var _lamp_fuel: StandardMaterial3D = null
var _lamp_engine: StandardMaterial3D = null
var _lamp_handbrake: StandardMaterial3D = null

var _speed_deg: float = -130.0
var _rpm_deg: float = -130.0
var _fuel_deg: float = 0.0
var _temp_deg: float = -110.0
var _high_beam_lit: bool = false
var _handbrake_lit: bool = false


func _ready() -> void:
	_build_housing()
	var dial_tex: ImageTexture = _build_dial_texture()
	_build_dial_face(dial_tex)
	_build_needles()
	_build_lcd_readout()
	_build_pilot_lamps()


func get_speed_needle_deg() -> float:
	return _speed_deg


func get_rpm_needle_deg() -> float:
	return _rpm_deg


func get_temp_needle_deg() -> float:
	return _temp_deg


func is_high_beam_lamp_lit() -> bool:
	return _high_beam_lit


func is_handbrake_lamp_lit() -> bool:
	return _handbrake_lit


func update_gauges(
	speed_kmh: float,
	rpm: float,
	fuel_ratio: float,
	heat_c: float,
	engine_cond: float,
	gear_label: String,
	trip_km: float,
	headlights_on: bool,
	hazard_lit: bool,
	occupied: bool,
	delta: float,
	high_beam_on: bool = false,
	handbrake_on: bool = false
) -> void:
	var spd_clamped: float = clampf(speed_kmh, 0.0, SPEED_MAX)
	var rpm_clamped: float = clampf(rpm if occupied else 0.0, 0.0, RPM_MAX)
	var jitter: float = 0.0
	if occupied:
		jitter = sin(float(Time.get_ticks_msec()) * 0.041) * 1.15

	var target_speed_deg: float = lerpf(-130.0, 130.0, spd_clamped / SPEED_MAX)
	var target_rpm_deg: float = lerpf(-130.0, 130.0, rpm_clamped / RPM_MAX) + jitter
	var target_fuel_deg: float = lerpf(-110.0, 110.0, clampf(fuel_ratio, 0.0, 1.0)) if occupied else -110.0
	var target_temp_deg: float = -110.0
	if occupied:
		if heat_c <= 89.0:
			target_temp_deg = lerpf(-110.0, 0.0, clampf((heat_c - 40.0) / 49.0, 0.0, 1.0))
		else:
			target_temp_deg = lerpf(0.0, 110.0, clampf((heat_c - 89.0) / 31.0, 0.0, 1.0))

	var fast_t: float = clampf(delta * 12.0, 0.0, 1.0)
	var slow_t: float = clampf(delta * 5.0, 0.0, 1.0)
	_speed_deg = lerpf(_speed_deg, target_speed_deg, fast_t)
	_rpm_deg = lerpf(_rpm_deg, target_rpm_deg, fast_t)
	_fuel_deg = lerpf(_fuel_deg, target_fuel_deg, slow_t)
	_temp_deg = lerpf(_temp_deg, target_temp_deg, slow_t)

	if _speed_needle != null:
		_speed_needle.rotation.z = -deg_to_rad(_speed_deg)
	if _rpm_needle != null:
		_rpm_needle.rotation.z = -deg_to_rad(_rpm_deg)
	if _fuel_needle != null:
		_fuel_needle.rotation.z = -deg_to_rad(_fuel_deg)
	if _temp_needle != null:
		_temp_needle.rotation.z = -deg_to_rad(_temp_deg)

	var is_dusk_or_night: bool = GameState.time_of_day >= 18.2 or GameState.time_of_day <= 6.2
	var backlit: bool = headlights_on or (occupied and is_dusk_or_night)
	if _dial_mat != null:
		var target_emit: float = 1.65 if backlit else (0.72 if occupied else 0.16)
		_dial_mat.emission_energy_multiplier = lerpf(_dial_mat.emission_energy_multiplier, target_emit, clampf(delta * 8.0, 0.0, 1.0))
	if _needle_mat != null:
		_needle_mat.emission_energy_multiplier = 2.4 if backlit else (1.45 if occupied else 0.40)

	if _lcd_label != null:
		var shown_gear: String = gear_label if occupied else "P"
		_lcd_label.text = "%s  •  %05.1f km" % [shown_gear, clampf(trip_km, 0.0, 999.9)]
		_lcd_label.modulate = Color(1.0, 0.72, 0.24, 1.0 if occupied else 0.35)

	_high_beam_lit = high_beam_on
	if high_beam_on:
		_set_lamp(_lamp_headlights, true, Color(0.18, 0.54, 1.0), 3.4)
	elif headlights_on:
		_set_lamp(_lamp_headlights, true, Color(0.28, 0.88, 0.44), 2.0)
	else:
		_set_lamp(_lamp_headlights, false, Color(0.24, 0.72, 1.0), 0.0)
	_set_lamp(_lamp_hazards, hazard_lit, Color(1.0, 0.62, 0.10), 2.6)
	_set_lamp(_lamp_fuel, occupied and fuel_ratio < 0.20, Color(1.0, 0.36, 0.08), 2.4)
	_set_lamp(_lamp_engine, occupied and (engine_cond < 45.0 or heat_c >= 105.0), Color(1.0, 0.16, 0.12), 2.6)
	_handbrake_lit = handbrake_on
	_set_lamp(_lamp_handbrake, handbrake_on, Color(1.0, 0.18, 0.10), 2.8)


func _set_lamp(mat: StandardMaterial3D, active: bool, on_col: Color, energy: float) -> void:
	if mat == null:
		return
	if active:
		mat.albedo_color = on_col
		mat.emission = on_col
		mat.emission_energy_multiplier = energy
	else:
		mat.albedo_color = on_col * 0.18
		mat.emission = on_col
		mat.emission_energy_multiplier = 0.0


func _px_to_local(px: float, py: float, z: float) -> Vector3:
	var lx: float = ((px / float(TEX_W)) - 0.5) * FACE_W
	var ly: float = (0.5 - (py / float(TEX_H))) * FACE_H
	return Vector3(lx, ly, z)


func _build_housing() -> void:
	var casing_mat: StandardMaterial3D = StandardMaterial3D.new()
	casing_mat.albedo_color = Color(0.08, 0.085, 0.09)
	casing_mat.roughness = 0.78

	var trim_mat: StandardMaterial3D = StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.16, 0.17, 0.18)
	trim_mat.roughness = 0.62

	# Backing body recessed into dash
	var back: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.382, 0.138, 0.062)
	back.mesh = bm
	back.position = Vector3(0.0, 0.0, -0.030)
	back.material_override = casing_mat
	add_child(back)

	# Outer bezel rails (top visor hood + bottom lip + left/right cheeks)
	var specs: Array = [
		[Vector3(0.386, 0.012, 0.042), Vector3(0.0, 0.068, 0.014)],
		[Vector3(0.386, 0.010, 0.022), Vector3(0.0, -0.066, 0.004)],
		[Vector3(0.014, 0.142, 0.028), Vector3(-0.186, 0.0, 0.008)],
		[Vector3(0.014, 0.142, 0.028), Vector3(0.186, 0.0, 0.008)],
	]
	for spec: Array in specs:
		var rail: MeshInstance3D = MeshInstance3D.new()
		var rm: BoxMesh = BoxMesh.new()
		rm.size = spec[0] as Vector3
		rail.mesh = rm
		rail.position = spec[1] as Vector3
		rail.material_override = trim_mat
		add_child(rail)


func _build_dial_face(tex: ImageTexture) -> void:
	_dial_mat = StandardMaterial3D.new()
	_dial_mat.albedo_texture = tex
	_dial_mat.roughness = 0.35
	_dial_mat.emission_enabled = true
	_dial_mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	_dial_mat.emission = Color(1.0, 0.68, 0.30)
	_dial_mat.emission_texture = tex
	_dial_mat.emission_energy_multiplier = 0.62

	var quad: MeshInstance3D = MeshInstance3D.new()
	quad.name = "DialFace"
	var qm: QuadMesh = QuadMesh.new()
	qm.size = Vector2(FACE_W, FACE_H)
	quad.mesh = qm
	quad.position = Vector3(0.0, 0.0, 0.002)
	quad.material_override = _dial_mat
	add_child(quad)


func _build_needles() -> void:
	_needle_mat = StandardMaterial3D.new()
	_needle_mat.albedo_color = Color(1.0, 0.34, 0.10)
	_needle_mat.roughness = 0.32
	_needle_mat.emission_enabled = true
	_needle_mat.emission = Color(1.0, 0.30, 0.08)
	_needle_mat.emission_energy_multiplier = 1.4

	var pin_mat: StandardMaterial3D = StandardMaterial3D.new()
	pin_mat.albedo_color = Color(0.06, 0.06, 0.065)
	pin_mat.roughness = 0.45

	_speed_needle = _create_needle("SpeedNeedle", SPEED_CX, SPEED_CY, 0.039, 0.0032, 0.0056, pin_mat)
	_rpm_needle = _create_needle("RpmNeedle", RPM_CX, RPM_CY, 0.039, 0.0032, 0.0056, pin_mat)
	_fuel_needle = _create_needle("FuelNeedle", FUEL_CX, FUEL_CY, 0.017, 0.0022, 0.0034, pin_mat)
	_temp_needle = _create_needle("TempNeedle", TEMP_CX, TEMP_CY, 0.017, 0.0022, 0.0034, pin_mat)


func _create_needle(n_name: String, cx: float, cy: float, length: float, width: float, pin_r: float, pin_mat: StandardMaterial3D) -> Node3D:
	var pivot: Node3D = Node3D.new()
	pivot.name = n_name
	pivot.position = _px_to_local(cx, cy, 0.007)
	add_child(pivot)

	var blade: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(width, length, 0.0022)
	blade.mesh = bm
	blade.position = Vector3(0.0, length * 0.40, 0.0)
	blade.material_override = _needle_mat
	pivot.add_child(blade)

	var pin: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = pin_r
	cm.bottom_radius = pin_r
	cm.height = 0.005
	cm.radial_segments = 10
	pin.mesh = cm
	pin.rotation.x = PI * 0.5
	pin.position = Vector3(0.0, 0.0, 0.001)
	pin.material_override = pin_mat
	pivot.add_child(pin)

	return pivot


func _build_lcd_readout() -> void:
	var lcd_bg: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.088, 0.022, 0.002)
	lcd_bg.mesh = bm
	lcd_bg.position = Vector3(0.0, -0.022, 0.004)
	var bg_mat: StandardMaterial3D = StandardMaterial3D.new()
	bg_mat.albedo_color = Color(0.04, 0.03, 0.015)
	bg_mat.roughness = 0.4
	lcd_bg.material_override = bg_mat
	add_child(lcd_bg)

	_lcd_label = Label3D.new()
	_lcd_label.name = "LcdReadout"
	_lcd_label.text = "N  •  000.0 km"
	_lcd_label.pixel_size = 0.00050
	_lcd_label.font_size = 22
	_lcd_label.modulate = Color(1.0, 0.72, 0.24, 1.0)
	_lcd_label.outline_size = 0
	_lcd_label.shaded = false
	_lcd_label.position = Vector3(0.0, -0.022, 0.0065)
	add_child(_lcd_label)


func _build_pilot_lamps() -> void:
	var lamp_specs: Array = [
		["LampHeadlights", -0.036, Color(0.24, 0.72, 1.0)],
		["LampHazards", -0.012, Color(1.0, 0.62, 0.10)],
		["LampFuel", 0.012, Color(1.0, 0.36, 0.08)],
		["LampEngine", 0.036, Color(1.0, 0.16, 0.12)],
	]
	var mats: Array[StandardMaterial3D] = []
	for spec: Array in lamp_specs:
		var m: StandardMaterial3D = StandardMaterial3D.new()
		var col: Color = spec[2] as Color
		m.albedo_color = col * 0.18
		m.roughness = 0.28
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 0.0
		mats.append(m)

		var dot: MeshInstance3D = MeshInstance3D.new()
		dot.name = String(spec[0])
		var dm: BoxMesh = BoxMesh.new()
		dm.size = Vector3(0.014, 0.009, 0.003)
		dot.mesh = dm
		dot.position = Vector3(float(spec[1]), -0.048, 0.006)
		dot.material_override = m
		add_child(dot)

	_lamp_headlights = mats[0]
	_lamp_hazards = mats[1]
	_lamp_fuel = mats[2]
	_lamp_engine = mats[3]

	# Small crisp circular handbrake warning lamp (upper-middle between KM/H and FUEL gauges)
	var hb_pos: Vector3 = _px_to_local(182.0, 26.0, 0.006)
	var hb_bezel_mat: StandardMaterial3D = StandardMaterial3D.new()
	hb_bezel_mat.albedo_color = Color(0.05, 0.05, 0.055)
	hb_bezel_mat.roughness = 0.55
	var hb_bezel: MeshInstance3D = MeshInstance3D.new()
	hb_bezel.name = "LampHandbrakeBezel"
	var hbbm: CylinderMesh = CylinderMesh.new()
	hbbm.top_radius = 0.0056
	hbbm.bottom_radius = 0.0056
	hbbm.height = 0.0018
	hbbm.radial_segments = 16
	hb_bezel.mesh = hbbm
	hb_bezel.rotation.x = PI * 0.5
	hb_bezel.position = Vector3(hb_pos.x, hb_pos.y, 0.0052)
	hb_bezel.material_override = hb_bezel_mat
	add_child(hb_bezel)

	_lamp_handbrake = StandardMaterial3D.new()
	var hb_col: Color = Color(1.0, 0.18, 0.10)
	_lamp_handbrake.albedo_color = hb_col * 0.18
	_lamp_handbrake.roughness = 0.24
	_lamp_handbrake.emission_enabled = true
	_lamp_handbrake.emission = hb_col
	_lamp_handbrake.emission_energy_multiplier = 0.0
	var hb_dot: MeshInstance3D = MeshInstance3D.new()
	hb_dot.name = "LampHandbrake"
	var hbdm: CylinderMesh = CylinderMesh.new()
	hbdm.top_radius = 0.0045
	hbdm.bottom_radius = 0.0045
	hbdm.height = 0.0024
	hbdm.radial_segments = 16
	hb_dot.mesh = hbdm
	hb_dot.rotation.x = PI * 0.5
	hb_dot.position = Vector3(hb_pos.x, hb_pos.y, 0.0062)
	hb_dot.material_override = _lamp_handbrake
	add_child(hb_dot)


func _build_dial_texture() -> ImageTexture:
	var img: Image = Image.create(TEX_W, TEX_H, false, Image.FORMAT_RGBA8)
	var bg_col: Color = Color(0.048, 0.056, 0.058, 1.0)
	img.fill(bg_col)

	var dial_face_col: Color = Color(0.068, 0.078, 0.080, 1.0)
	var ring_col: Color = Color(0.32, 0.38, 0.34, 1.0)
	var tick_col: Color = Color(0.86, 0.88, 0.78, 1.0)
	var minor_col: Color = Color(0.56, 0.62, 0.56, 1.0)
	var red_col: Color = Color(0.95, 0.24, 0.14, 1.0)
	var green_tint: Color = Color(0.68, 0.90, 0.70, 1.0)

	# Dial circular faces & outer thin rings
	_draw_filled_circle(img, SPEED_CX, SPEED_CY, SPEED_R + 4.0, dial_face_col)
	_draw_circle_ring(img, SPEED_CX, SPEED_CY, SPEED_R + 4.0, 2.0, ring_col)
	_draw_filled_circle(img, RPM_CX, RPM_CY, RPM_R + 4.0, dial_face_col)
	_draw_circle_ring(img, RPM_CX, RPM_CY, RPM_R + 4.0, 2.0, ring_col)
	_draw_filled_circle(img, FUEL_CX, FUEL_CY, MINI_R + 3.0, dial_face_col)
	_draw_circle_ring(img, FUEL_CX, FUEL_CY, MINI_R + 3.0, 1.6, ring_col)
	_draw_filled_circle(img, TEMP_CX, TEMP_CY, MINI_R + 3.0, dial_face_col)
	_draw_circle_ring(img, TEMP_CX, TEMP_CY, MINI_R + 3.0, 1.6, ring_col)

	# Speedometer ticks (0..160 every 10 km/h, major every 20)
	for v: int in range(0, 161, 10):
		var frac: float = float(v) / SPEED_MAX
		var deg: float = lerpf(-130.0, 130.0, frac)
		var is_major: bool = (v % 20 == 0)
		var r_in: float = SPEED_R - (12.0 if is_major else 7.0)
		_draw_radial_line(img, SPEED_CX, SPEED_CY, deg, r_in, SPEED_R - 1.0, 2.2 if is_major else 1.2, tick_col if is_major else minor_col)
	for label_val: int in [0, 40, 80, 120, 160]:
		var deg_l: float = lerpf(-130.0, 130.0, float(label_val) / SPEED_MAX)
		var rad_l: float = deg_to_rad(deg_l)
		var lx: int = int(SPEED_CX + sin(rad_l) * (SPEED_R - 23.0))
		var ly: int = int(SPEED_CY - cos(rad_l) * (SPEED_R - 23.0))
		_draw_text_centered(img, str(label_val), lx, ly, 2, green_tint)
	_draw_text_centered(img, "KM/H", int(SPEED_CX), int(SPEED_CY + 32.0), 2, tick_col)

	# Tachometer redline arc (5000..6000 RPM)
	_draw_arc(img, RPM_CX, RPM_CY, RPM_R - 4.0, lerpf(-130.0, 130.0, 5.0 / 6.0), 130.0, 5.0, red_col)
	for rv: int in range(0, 61, 5):
		var frac_r: float = float(rv) / 60.0
		var deg_r: float = lerpf(-130.0, 130.0, frac_r)
		var is_maj_r: bool = (rv % 10 == 0)
		var col_r: Color = red_col if rv >= 50 else (tick_col if is_maj_r else minor_col)
		var r_in_r: float = RPM_R - (12.0 if is_maj_r else 7.0)
		_draw_radial_line(img, RPM_CX, RPM_CY, deg_r, r_in_r, RPM_R - 1.0, 2.2 if is_maj_r else 1.2, col_r)
	for n: int in range(0, 7):
		var deg_n: float = lerpf(-130.0, 130.0, float(n) / 6.0)
		var rad_n: float = deg_to_rad(deg_n)
		var nx: int = int(RPM_CX + sin(rad_n) * (RPM_R - 22.0))
		var ny: int = int(RPM_CY - cos(rad_n) * (RPM_R - 22.0))
		_draw_text_centered(img, str(n), nx, ny, 2, red_col if n >= 5 else green_tint)
	_draw_text_centered(img, "RPM", int(RPM_CX), int(RPM_CY + 32.0), 2, tick_col)

	# Mini Fuel gauge (E..F with red reserve arc, FUEL label & pump icon)
	_draw_arc(img, FUEL_CX, FUEL_CY, MINI_R - 3.0, -110.0, -60.0, 3.6, red_col)
	for fi: int in range(0, 5):
		var df: float = lerpf(-110.0, 110.0, float(fi) / 4.0)
		_draw_radial_line(img, FUEL_CX, FUEL_CY, df, MINI_R - 9.0, MINI_R - 1.0, 1.8 if (fi % 2 == 0) else 1.2, red_col if fi == 0 else tick_col)
	_draw_fuel_pump_icon(img, int(FUEL_CX), int(FUEL_CY - 12.0), green_tint)
	_draw_text_centered(img, "E", int(FUEL_CX - 14.0), int(FUEL_CY + 14.0), 1, red_col)
	_draw_text_centered(img, "F", int(FUEL_CX + 14.0), int(FUEL_CY + 14.0), 1, tick_col)
	_draw_text_centered(img, "FUEL", int(FUEL_CX), int(FUEL_CY + 39.0), 1, tick_col)

	# Mini Temp gauge (C..H with dead-center normal tick, red hot arc, TEMP label & thermometer icon)
	_draw_arc(img, TEMP_CX, TEMP_CY, MINI_R - 3.0, 50.0, 110.0, 3.6, red_col)
	for ti: int in range(0, 5):
		var dt: float = lerpf(-110.0, 110.0, float(ti) / 4.0)
		var t_col: Color = red_col if ti >= 3 else (green_tint if ti == 2 else (Color(0.56, 0.82, 1.0) if ti == 0 else tick_col))
		_draw_radial_line(img, TEMP_CX, TEMP_CY, dt, MINI_R - 9.0, MINI_R - 1.0, 2.2 if ti == 2 else 1.6, t_col)
	_draw_thermometer_icon(img, int(TEMP_CX), int(TEMP_CY - 12.0), tick_col, red_col)
	_draw_text_centered(img, "C", int(TEMP_CX - 14.0), int(TEMP_CY + 14.0), 1, Color(0.56, 0.82, 1.0))
	_draw_text_centered(img, "H", int(TEMP_CX + 14.0), int(TEMP_CY + 14.0), 1, red_col)
	_draw_text_centered(img, "TEMP", int(TEMP_CX), int(TEMP_CY + 39.0), 1, tick_col)

	return ImageTexture.create_from_image(img)


func _draw_fuel_pump_icon(img: Image, cx: int, cy: int, col: Color) -> void:
	for y: int in range(cy - 4, cy + 5):
		for x: int in range(cx - 3, cx + 3):
			_set_px(img, x, y, col)
	# Pump window cutout
	for y_w: int in range(cy - 3, cy):
		for x_w: int in range(cx - 2, cx + 2):
			_set_px(img, x_w, y_w, Color(0.068, 0.078, 0.080, 1.0))
	# Hose & nozzle on right
	for y_h: int in range(cy - 2, cy + 4):
		_set_px(img, cx + 4, y_h, col)
	_set_px(img, cx + 3, cy - 2, col)
	_set_px(img, cx + 3, cy + 3, col)


func _draw_thermometer_icon(img: Image, cx: int, cy: int, col: Color, hot_col: Color) -> void:
	for y: int in range(cy - 5, cy + 2):
		_set_px(img, cx, y, col)
		_set_px(img, cx - 1, y, col)
	# Bulb filled red
	for oy: int in range(1, 5):
		for ox: int in range(-2, 2):
			if ox * ox + (oy - 2) * (oy - 2) <= 3:
				_set_px(img, cx + ox, cy + oy, hot_col)
	# Water wave ticks
	for ox_w: int in [-4, -3, 2, 3]:
		_set_px(img, cx + ox_w, cy + 2, Color(0.56, 0.82, 1.0))


func _set_px(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < TEX_W and y < TEX_H:
		img.set_pixel(x, y, col)


func _draw_filled_circle(img: Image, cx: float, cy: float, r: float, col: Color) -> void:
	var r2: float = r * r
	for y: int in range(maxi(0, int(cy - r)), mini(TEX_H, int(cy + r) + 1)):
		for x: int in range(maxi(0, int(cx - r)), mini(TEX_W, int(cx + r) + 1)):
			var dx: float = float(x) - cx
			var dy: float = float(y) - cy
			if dx * dx + dy * dy <= r2:
				img.set_pixel(x, y, col)


func _draw_circle_ring(img: Image, cx: float, cy: float, r: float, thick: float, col: Color) -> void:
	var r_in2: float = (r - thick * 0.5) * (r - thick * 0.5)
	var r_out2: float = (r + thick * 0.5) * (r + thick * 0.5)
	var rad_pad: float = r + thick
	for y: int in range(maxi(0, int(cy - rad_pad)), mini(TEX_H, int(cy + rad_pad) + 1)):
		for x: int in range(maxi(0, int(cx - rad_pad)), mini(TEX_W, int(cx + rad_pad) + 1)):
			var dx: float = float(x) - cx
			var dy: float = float(y) - cy
			var d2: float = dx * dx + dy * dy
			if d2 >= r_in2 and d2 <= r_out2:
				img.set_pixel(x, y, col)


func _draw_arc(img: Image, cx: float, cy: float, r: float, deg_start: float, deg_end: float, thick: float, col: Color) -> void:
	var steps: int = 80
	var half_t: int = int(ceil(thick * 0.5))
	for i: int in range(steps + 1):
		var a: float = deg_to_rad(lerpf(deg_start, deg_end, float(i) / float(steps)))
		var px: int = int(round(cx + sin(a) * r))
		var py: int = int(round(cy - cos(a) * r))
		for oy: int in range(-half_t, half_t + 1):
			for ox: int in range(-half_t, half_t + 1):
				if ox * ox + oy * oy <= half_t * half_t:
					_set_px(img, px + ox, py + oy, col)


func _draw_radial_line(img: Image, cx: float, cy: float, deg: float, r0: float, r1: float, thick: float, col: Color) -> void:
	var a: float = deg_to_rad(deg)
	var sx: float = sin(a)
	var cy_dir: float = -cos(a)
	var steps: int = maxi(8, int(absf(r1 - r0) * 2.0))
	var half_t: int = maxi(0, int(floor(thick * 0.5)))
	for i: int in range(steps + 1):
		var r: float = lerpf(r0, r1, float(i) / float(steps))
		var px: int = int(round(cx + sx * r))
		var py: int = int(round(cy + cy_dir * r))
		for oy: int in range(-half_t, half_t + 1):
			for ox: int in range(-half_t, half_t + 1):
				_set_px(img, px + ox, py + oy, col)


func _draw_text_centered(img: Image, text: String, cx: int, cy: int, scale: int, col: Color) -> void:
	if text.is_empty():
		return
	var char_w: int = 3 * scale
	var gap: int = 1 * scale
	var total_w: int = text.length() * char_w + (text.length() - 1) * gap
	var start_x: int = cx - int(total_w / 2.0)
	var start_y: int = cy - int((5 * scale) / 2.0)
	for ci: int in range(text.length()):
		var ch: String = text[ci]
		var rows: Array = GLYPHS_3X5.get(ch, GLYPHS_3X5[" "]) as Array
		var gx: int = start_x + ci * (char_w + gap)
		for ry: int in range(rows.size()):
			var row_str: String = String(rows[ry])
			for rx: int in range(row_str.length()):
				if row_str[rx] == "1":
					for sy: int in range(scale):
						for sx: int in range(scale):
							_set_px(img, gx + rx * scale + sx, start_y + ry * scale + sy, col)
