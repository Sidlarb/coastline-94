class_name RoadbookOverlay
extends Control

# STRICT ZERO-GPS DESIGN: schematic 10 km pages, forks, hazards, stops, and elevation profile ONLY.
# NEVER draw a live player marker, car dot, or GPS arrow on this roadbook!

const SPAN_KM: float = 10.0

var _rules: GrandTourRules = null
var _page_idx: int = 0
var _window_data: Dictionary = {}
var _btn_prev: Button = null
var _btn_next: Button = null


func _ready() -> void:
	name = "RoadbookOverlay"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 20
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_nav_buttons()
	_lookup_rules()


func _build_nav_buttons() -> void:
	var bar: HBoxContainer = HBoxContainer.new()
	bar.name = "RoadbookNavBar"
	bar.add_theme_constant_override("separation", 12)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -54.0
	bar.offset_bottom = -14.0
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(bar)

	_btn_prev = Button.new()
	_btn_prev.text = "< Prev 10 km [Q]"
	_btn_prev.custom_minimum_size = Vector2(150.0, 32.0)
	_btn_prev.pressed.connect(func() -> void: set_page(maxi(0, _page_idx - 1)))
	bar.add_child(_btn_prev)

	_btn_next = Button.new()
	_btn_next.text = "Next 10 km [E] >"
	_btn_next.custom_minimum_size = Vector2(150.0, 32.0)
	_btn_next.pressed.connect(func() -> void: set_page(_page_idx + 1))
	bar.add_child(_btn_next)


func _lookup_rules() -> void:
	if _rules != null:
		return
	var world: Node = get_tree().get_first_node_in_group("world_peninsula")
	if world != null and "peninsula" in world:
		var p: Variant = world.get("peninsula")
		if p is GrandTourRules:
			_rules = p as GrandTourRules


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_Q or ke.keycode == KEY_LEFT:
				set_page(maxi(0, _page_idx - 1))
				get_viewport().set_input_as_handled()
			elif ke.keycode == KEY_E or ke.keycode == KEY_RIGHT:
				set_page(_page_idx + 1)
				get_viewport().set_input_as_handled()


func set_page(page_idx: int) -> void:
	_lookup_rules()
	_page_idx = maxi(0, page_idx)
	if _rules != null:
		_window_data = _rules.get_roadbook_window(float(_page_idx) * SPAN_KM, SPAN_KM)
	if _btn_prev != null:
		_btn_prev.disabled = (_page_idx <= 0)
	if _btn_next != null:
		var max_real: float = float(_window_data.get("max_real_km", -1.0))
		var cur_end: float = float(_window_data.get("end_km", 0.0))
		_btn_next.disabled = (max_real > 0.0 and cur_end >= max_real)
	queue_redraw()


func get_current_page() -> int:
	return _page_idx


func toggle_visible() -> bool:
	_lookup_rules()
	visible = not visible
	if visible:
		set_page(_page_idx)
	return visible


func has_player_marker() -> bool:
	return false


func _draw() -> void:
	_lookup_rules()
	if _window_data.is_empty() and _rules != null:
		_window_data = _rules.get_roadbook_window(float(_page_idx) * SPAN_KM, SPAN_KM)

	var vp: Vector2 = get_viewport_rect().size
	if vp.x < 200.0 or vp.y < 200.0:
		return

	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.04, 0.05, 0.06, 0.68), true)

	var book_h: float = minf(vp.y - 110.0, 560.0)
	var book_w: float = minf(vp.x - 100.0, 920.0)
	var book_rect: Rect2 = Rect2((vp.x - book_w) * 0.5, (vp.y - book_h) * 0.5 - 12.0, book_w, book_h)
	var half_w: float = book_w * 0.5

	# Book cover shadow & aged parchment pages
	draw_rect(Rect2(book_rect.position + Vector2(6.0, 8.0), book_rect.size), Color(0.0, 0.0, 0.0, 0.42), true)
	draw_rect(Rect2(book_rect.position - Vector2(6.0, 6.0), book_rect.size + Vector2(12.0, 12.0)), Color(0.24, 0.17, 0.11, 1.0), true)

	var left_page: Rect2 = Rect2(book_rect.position, Vector2(half_w - 4.0, book_h))
	var right_page: Rect2 = Rect2(book_rect.position + Vector2(half_w + 4.0, 0.0), Vector2(half_w - 4.0, book_h))
	var paper_col: Color = Color(0.93, 0.89, 0.78, 1.0)
	var paper_edge: Color = Color(0.68, 0.60, 0.46, 0.9)
	draw_rect(left_page, paper_col, true)
	draw_rect(right_page, paper_col, true)
	draw_rect(left_page, paper_edge, false, 1.5)
	draw_rect(right_page, paper_edge, false, 1.5)

	# Spiral rings down the center spine
	for ri: int in range(14):
		var ry: float = book_rect.position.y + 24.0 + float(ri) * ((book_h - 48.0) / 13.0)
		draw_rect(Rect2(book_rect.position.x + half_w - 10.0, ry - 3.0, 20.0, 6.0), Color(0.22, 0.22, 0.24), true)

	var font: Font = ThemeDB.fallback_font
	var start_km: float = float(_window_data.get("start_km", float(_page_idx) * SPAN_KM))
	var end_km: float = float(_window_data.get("end_km", start_km + SPAN_KM))
	var seed_val: int = int(_window_data.get("seed", GameState.world_seed))
	var is_exp: bool = bool(_window_data.get("is_expedition", false))
	var disp_scale: float = float(_window_data.get("display_scale", 1.0))
	var leg_idx_rb: int = int(_window_data.get("leg_index", 0))
	var leg_cnt_rb: int = int(_window_data.get("leg_count", 0))
	var leg_name_rb: String = str(_window_data.get("leg_name", ""))
	var fin_km_rb: float = float(_window_data.get("finish_km", -1.0))
	var fin_name_rb: String = str(_window_data.get("finish_name", "North Cape Lighthouse"))

	# --- LEFT PAGE: Tulip Route Schematic (Bottom = start_km, Top = end_km) ---
	var header_txt: String = "GRAND TOUR ROADBOOK  •  KM %.0f–%.0f" % [start_km, end_km]
	if is_exp:
		header_txt = "COAST TO CAPE  •  KM %.0f–%.0f" % [start_km * disp_scale, end_km * disp_scale]
	draw_string(font, left_page.position + Vector2(20.0, 28.0), header_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.18, 0.14, 0.10))
	draw_line(left_page.position + Vector2(20.0, 38.0), left_page.position + Vector2(left_page.size.x - 20.0, 38.0), Color(0.55, 0.46, 0.34), 1.5)

	var plot_top: float = left_page.position.y + 56.0
	var plot_bot: float = left_page.end.y - 36.0
	var plot_cx: float = left_page.position.x + 118.0
	var plot_h: float = plot_bot - plot_top

	# Horizontal 1 km (scaled in expedition mode) grid ticks
	for kt: int in range(11):
		var km_tick: float = (start_km + float(kt)) * disp_scale
		var u: float = float(kt) / SPAN_KM
		var ty: float = lerpf(plot_bot, plot_top, u)
		draw_line(Vector2(left_page.position.x + 22.0, ty), Vector2(left_page.end.x - 22.0, ty), Color(0.76, 0.70, 0.56, 0.55), 1.0)
		draw_string(font, Vector2(left_page.position.x + 22.0, ty + 4.0), "%d" % int(round(km_tick)), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.38, 0.32, 0.24))

	# Sampled schematic road strip with dynamic bend scaling
	var pts: Array = _window_data.get("points", []) as Array
	if pts.size() >= 2:
		var min_x: float = INF
		var max_x: float = -INF
		for pd_var: Variant in pts:
			var px: float = float(((pd_var as Dictionary)["pos"] as Vector3).x)
			min_x = minf(min_x, px)
			max_x = maxf(max_x, px)
		var mid_x: float = (min_x + max_x) * 0.5
		var span_x: float = maxf(180.0, (max_x - min_x) * 0.55)
		var prev_pt: Vector2 = Vector2.ZERO
		for i: int in range(pts.size()):
			var pd: Dictionary = pts[i] as Dictionary
			var km_v: float = float(pd["km"])
			var wp: Vector3 = pd["pos"] as Vector3
			var u: float = clampf((km_v - start_km) / SPAN_KM, 0.0, 1.0)
			var sy: float = lerpf(plot_bot, plot_top, u)
			var bend_x: float = clampf(((wp.x - mid_x) / span_x) * 34.0, -34.0, 34.0)
			var sp: Vector2 = Vector2(plot_cx + bend_x, sy)
			if i > 0:
				var col: Color = Color(0.20, 0.21, 0.24)
				var lw: float = 4.5
				if bool(pd["is_bridge"]):
					col = Color(0.20, 0.42, 0.62)
					lw = 5.5
				elif str(pd.get("biome", "")) == "coastal_lagoon":
					col = Color(0.14, 0.54, 0.54)
					lw = 4.6
				elif str(pd.get("biome", "")) == "terracotta_canyon":
					col = Color(0.68, 0.32, 0.18)
					lw = 4.2
				elif str(pd["surface"]) == "dirt":
					col = Color(0.68, 0.42, 0.16)
					lw = 3.6
				draw_line(prev_pt, sp, col, lw)
			prev_pt = sp

	# Dirt shortcut forks
	for fk: Variant in (_window_data.get("forks", []) as Array):
		var fd: Dictionary = fk as Dictionary
		var u0: float = clampf((float(fd["km_start"]) - start_km) / SPAN_KM, 0.0, 1.0)
		var u1: float = clampf((float(fd["km_end"]) - start_km) / SPAN_KM, 0.0, 1.0)
		var y0: float = lerpf(plot_bot, plot_top, u0)
		var y1: float = lerpf(plot_bot, plot_top, u1)
		var ym: float = (y0 + y1) * 0.5
		draw_line(Vector2(plot_cx + 4.0, y0), Vector2(plot_cx + 32.0, ym), Color(0.76, 0.46, 0.16), 2.5)
		draw_line(Vector2(plot_cx + 32.0, ym), Vector2(plot_cx + 4.0, y1), Color(0.76, 0.46, 0.16), 2.5)
		draw_string(font, Vector2(plot_cx + 42.0, ym + 4.0), "DIRT CUT", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.62, 0.34, 0.12))

	# Hazard triangles (color-coded for Mud / Water Ford / Landslide / General)
	for hz: Variant in (_window_data.get("hazards", []) as Array):
		var hd: Dictionary = hz as Dictionary
		var h_kind_rb: String = str(hd.get("kind", ""))
		var uh: float = clampf((float(hd["km"]) - start_km) / SPAN_KM, 0.0, 1.0)
		var hy: float = lerpf(plot_bot, plot_top, uh)
		var h_col: Color = Color(0.84, 0.32, 0.14)
		var h_sym: String = "!"
		if h_kind_rb == "mud_bog":
			h_col = Color(0.42, 0.26, 0.12)
			h_sym = "M"
		elif h_kind_rb == "water_ford":
			h_col = Color(0.14, 0.48, 0.62)
			h_sym = "W"
		elif h_kind_rb == "landslide_pinch":
			h_col = Color(0.82, 0.24, 0.14)
			h_sym = "L"
		elif h_kind_rb == "sand_drift":
			h_col = Color(0.74, 0.46, 0.16)
			h_sym = "S"
		elif h_kind_rb == "washboard_corrugation":
			h_col = Color(0.56, 0.42, 0.18)
			h_sym = "B"
		draw_circle(Vector2(plot_cx - 26.0, hy), 7.0, h_col)
		draw_string(font, Vector2(plot_cx - 30.0, hy + 4.0), h_sym, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.96, 0.88))

	# Named Stops callouts
	for st_var: Variant in (_window_data.get("stops", []) as Array):
		var sd: Dictionary = st_var as Dictionary
		var skm: float = float(sd["km"])
		var us: float = clampf((skm - start_km) / SPAN_KM, 0.0, 1.0)
		var sy: float = lerpf(plot_bot, plot_top, us)
		draw_circle(Vector2(plot_cx, sy), 6.0, Color(0.86, 0.24, 0.18))
		var tag: String = "FUEL"
		if str(sd["kind"]) == "motel_diner":
			tag = "MOTEL/PIE"
		elif str(sd["kind"]) == "start_station":
			tag = "START"
		var sbox: Rect2 = Rect2(left_page.position.x + 190.0, sy - 13.0, 232.0, 24.0)
		draw_rect(sbox, Color(0.98, 0.95, 0.86, 0.95), true)
		draw_rect(sbox, Color(0.68, 0.24, 0.16, 0.85), false, 1.2)
		draw_string(font, sbox.position + Vector2(6.0, 16.0), "KM %.1f  %s [%s]" % [skm * disp_scale, str(sd["name"]), tag], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.16, 0.12, 0.08))

	# Finish Banner Callout (Pack 14A Expedition Mode)
	if fin_km_rb >= 0.0:
		var ufin: float = clampf((fin_km_rb - start_km) / SPAN_KM, 0.0, 1.0)
		var fy: float = lerpf(plot_bot, plot_top, ufin)
		draw_circle(Vector2(plot_cx, fy), 8.0, Color(0.96, 0.74, 0.18))
		draw_circle(Vector2(plot_cx, fy), 4.5, Color(0.78, 0.16, 0.14))
		var fbox: Rect2 = Rect2(left_page.position.x + 172.0, fy - 16.0, 256.0, 30.0)
		draw_rect(fbox, Color(0.72, 0.18, 0.12, 0.96), true)
		draw_rect(fbox, Color(1.0, 0.84, 0.42, 0.96), false, 1.8)
		draw_string(font, fbox.position + Vector2(8.0, 19.0), "FINISH • %s" % fin_name_rb.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.95, 0.80))

	# Pack 14C Set-Piece gold star callouts (strict zero-GPS!)
	for sp_var: Variant in (_window_data.get("set_pieces", []) as Array):
		var spd: Dictionary = sp_var as Dictionary
		var sp_km: float = float(spd.get("km", 0.0))
		var usp: float = clampf((sp_km - start_km) / SPAN_KM, 0.0, 1.0)
		var spy: float = lerpf(plot_bot, plot_top, usp)
		draw_circle(Vector2(plot_cx, spy), 7.5, Color(0.92, 0.72, 0.16))
		draw_circle(Vector2(plot_cx, spy), 4.0, Color(0.32, 0.22, 0.08))
		var spbox: Rect2 = Rect2(left_page.position.x + 178.0, spy - 13.0, 244.0, 24.0)
		draw_rect(spbox, Color(0.98, 0.92, 0.72, 0.96), true)
		draw_rect(spbox, Color(0.76, 0.52, 0.12, 0.96), false, 1.6)
		draw_string(font, spbox.position + Vector2(7.0, 16.0), "* KM %.1f  %s" % [sp_km * disp_scale, str(spd.get("label", ""))], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.24, 0.15, 0.05))

	# Tea Garden & Town Plaza diamond markers
	for tw_var: Variant in (_window_data.get("towns", []) as Array):
		var td: Dictionary = tw_var as Dictionary
		var tkm: float = float(td["km"])
		var ut: float = clampf((tkm - start_km) / SPAN_KM, 0.0, 1.0)
		var ty: float = lerpf(plot_bot, plot_top, ut)
		var t_col: Color = Color(0.14, 0.56, 0.58) if str(td.get("kind", "")) == "aegean_tea_garden" else Color(0.42, 0.36, 0.28)
		var dia: PackedVector2Array = PackedVector2Array([
			Vector2(plot_cx, ty - 6.0),
			Vector2(plot_cx + 6.0, ty),
			Vector2(plot_cx, ty + 6.0),
			Vector2(plot_cx - 6.0, ty)
		])
		draw_colored_polygon(dia, t_col)
		var t_tag: String = "TEA" if str(td.get("kind", "")) == "aegean_tea_garden" else "TOWN"
		draw_string(font, Vector2(plot_cx + 42.0, ty + 4.0), "%s • %s" % [t_tag, str(td.get("name", ""))], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, t_col)

	# --- RIGHT PAGE: Elevation Profile & Legend ---
	var r_hdr: String = "ELEVATION & NOTES  •  SEED #%d" % seed_val
	if is_exp and leg_cnt_rb > 0:
		r_hdr = "LEG %d/%d — %s" % [leg_idx_rb + 1, leg_cnt_rb, leg_name_rb.to_upper()]
	draw_string(font, right_page.position + Vector2(22.0, 28.0), r_hdr, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.18, 0.14, 0.10))
	draw_line(right_page.position + Vector2(22.0, 38.0), right_page.position + Vector2(right_page.size.x - 22.0, 38.0), Color(0.55, 0.46, 0.34), 1.5)

	var gr: Rect2 = Rect2(right_page.position.x + 48.0, right_page.position.y + 66.0, right_page.size.x - 74.0, 220.0)
	draw_rect(gr, Color(0.89, 0.85, 0.72, 0.9), true)
	draw_rect(gr, Color(0.45, 0.38, 0.28, 0.8), false, 1.2)
	for em_i: int in range(5):
		var ey_m: float = float(em_i) * 25.0
		var gy: float = lerpf(gr.end.y, gr.position.y, ey_m / 100.0)
		draw_line(Vector2(gr.position.x, gy), Vector2(gr.end.x, gy), Color(0.68, 0.62, 0.48, 0.55), 1.0)
		draw_string(font, Vector2(right_page.position.x + 14.0, gy + 4.0), "%dm" % int(ey_m), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.38, 0.32, 0.24))

	if pts.size() >= 2:
		var poly: PackedVector2Array = PackedVector2Array()
		var line_pts: PackedVector2Array = PackedVector2Array()
		var last_x: float = -99999.0
		for i: int in range(pts.size()):
			var pd: Dictionary = pts[i] as Dictionary
			var u: float = clampf((float(pd["km"]) - start_km) / SPAN_KM, 0.0, 1.0)
			var elev: float = clampf(((pd["pos"] as Vector3).y) / 100.0, 0.0, 1.0)
			var px2: float = lerpf(gr.position.x, gr.end.x, u)
			var py2: float = lerpf(gr.end.y, gr.position.y, elev)
			if px2 <= last_x + 0.5:
				continue
			last_x = px2
			var pt2: Vector2 = Vector2(px2, py2)
			line_pts.append(pt2)
		if line_pts.size() >= 2:
			poly.append(Vector2(line_pts[0].x, gr.end.y))
			for lp: Vector2 in line_pts:
				poly.append(lp)
			poly.append(Vector2(line_pts[line_pts.size() - 1].x, gr.end.y))
			draw_colored_polygon(poly, Color(0.30, 0.48, 0.42, 0.42))
			for li: int in range(line_pts.size() - 1):
				draw_line(line_pts[li], line_pts[li + 1], Color(0.20, 0.36, 0.28), 2.5)

	# Legend & Biome Notes
	var ly: float = gr.end.y + 34.0
	draw_string(font, Vector2(right_page.position.x + 24.0, ly), "ROUTE LEGEND", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.20, 0.15, 0.10))
	ly += 22.0
	var legend_items: Array = [
		[Color(0.20, 0.21, 0.24), "Paved Highway / Hairpin Switchback"],
		[Color(0.14, 0.54, 0.54), "Salt Lagoon Causeway"],
		[Color(0.68, 0.32, 0.18), "Terracotta Gorge / Dirt Stage"],
		[Color(0.20, 0.42, 0.62), "Viaduct Bridge / Rock Gallery"],
		[Color(0.84, 0.32, 0.14), "Road Hazard (Mud / Ford / Slide)"],
		[Color(0.86, 0.24, 0.18), "Service Stop (Fuel / Motel / Pie)"]
	]
	for item: Array in legend_items:
		draw_rect(Rect2(right_page.position.x + 26.0, ly - 10.0, 18.0, 10.0), item[0] as Color, true)
		draw_string(font, Vector2(right_page.position.x + 54.0, ly), str(item[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.22, 0.18, 0.12))
		ly += 19.0

	draw_line(Vector2(right_page.position.x + 24.0, right_page.end.y - 58.0), Vector2(right_page.end.x - 24.0, right_page.end.y - 58.0), Color(0.60, 0.50, 0.36), 1.0)
	draw_string(font, Vector2(right_page.position.x + 24.0, right_page.end.y - 36.0), "NO GPS — Track your position via Trip KM", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.56, 0.22, 0.14))
	draw_string(font, Vector2(right_page.position.x + 24.0, right_page.end.y - 18.0), "& roadside KM posts. [Tab / Esc] Close", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.32, 0.26, 0.18))
