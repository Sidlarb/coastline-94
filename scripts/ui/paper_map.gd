class_name PaperMapOverlay
extends Control

# STRICT ZERO-GPS DESIGN: roads, coastline, islands, and stop labels ONLY.
# Never draw a player marker, car dot, or heading arrow on this paper map!

const MAP_MIN: Vector2 = Vector2(-1150.0, -1720.0)
const MAP_MAX: Vector2 = Vector2(1180.0, 620.0)

var _peninsula: PeninsulaData = null


func _ready() -> void:
	name = "PaperMapOverlay"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 20
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_lookup_peninsula()


func _lookup_peninsula() -> void:
	if _peninsula != null:
		return
	var world: Node = get_tree().get_first_node_in_group("world_peninsula")
	if world != null and "peninsula" in world:
		_peninsula = world.get("peninsula") as PeninsulaData


func toggle_visible() -> bool:
	_lookup_peninsula()
	visible = not visible
	if visible:
		queue_redraw()
	return visible


func has_player_marker() -> bool:
	return false


func _world_to_sheet(wp: Vector2, map_rect: Rect2) -> Vector2:
	var u: float = (wp.x - MAP_MIN.x) / (MAP_MAX.x - MAP_MIN.x)
	var v: float = (wp.y - MAP_MIN.y) / (MAP_MAX.y - MAP_MIN.y)
	return Vector2(map_rect.position.x + u * map_rect.size.x, map_rect.position.y + v * map_rect.size.y)


func _draw() -> void:
	_lookup_peninsula()
	var vp: Vector2 = get_viewport_rect().size
	if vp.x < 100.0 or vp.y < 100.0:
		return

	# Subtle dim backdrop around the folded paper map
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.05, 0.06, 0.07, 0.56), true)

	var sheet_h: float = minf(vp.y - 68.0, 640.0)
	var sheet_w: float = minf(vp.x - 100.0, sheet_h * 1.18)
	var sheet_rect: Rect2 = Rect2((vp.x - sheet_w) * 0.5, (vp.y - sheet_h) * 0.5, sheet_w, sheet_h)

	# Paper drop shadow & warm vintage parchment sheet
	draw_rect(Rect2(sheet_rect.position + Vector2(8.0, 10.0), sheet_rect.size), Color(0.02, 0.02, 0.03, 0.45), true)
	draw_rect(sheet_rect, Color(0.94, 0.89, 0.76), true)

	# Inner dusty-turquoise Aegean sea frame
	var pad: float = 28.0
	var header_h: float = 52.0
	var footer_h: float = 34.0
	var map_rect: Rect2 = Rect2(
		sheet_rect.position.x + pad,
		sheet_rect.position.y + header_h,
		sheet_rect.size.x - pad * 2.0,
		sheet_rect.size.y - header_h - footer_h
	)
	draw_rect(map_rect, Color(0.71, 0.83, 0.83), true)

	# Draw offshore Aegean islands & main peninsula land silhouette
	if _peninsula != null:
		for isl: Dictionary in _peninsula.islands:
			var ipos: Vector3 = isl["pos"] as Vector3
			var rx: float = float(isl["rx"])
			var rz: float = float(isl["rz"])
			var ipoly: PackedVector2Array = PackedVector2Array()
			for i: int in range(12):
				var ang: float = (float(i) / 12.0) * TAU
				var wp: Vector2 = Vector2(ipos.x + cos(ang) * rx, ipos.z + sin(ang) * rz)
				ipoly.append(_world_to_sheet(wp, map_rect))
			draw_colored_polygon(ipoly, Color(0.88, 0.83, 0.69))
			ipoly.append(ipoly[0])
			draw_polyline(ipoly, Color(0.46, 0.52, 0.48), 1.5, true)

		var coast_w: PackedVector2Array = _peninsula.get_coastline_polygon_2d(80)
		var coast_s: PackedVector2Array = PackedVector2Array()
		for p: Vector2 in coast_w:
			coast_s.append(_world_to_sheet(p, map_rect))
		if coast_s.size() >= 3:
			draw_colored_polygon(coast_s, Color(0.93, 0.88, 0.74))
			coast_s.append(coast_s[0])
			draw_polyline(coast_s, Color(0.36, 0.46, 0.46), 2.2, true)

		# Subtle roads-only drawing: terracotta asphalt loop + dashed ochre dirt shortcut + overpass halos
		var polylines: Array[Dictionary] = _peninsula.get_map_road_polylines()
		for pl: Dictionary in polylines:
			var pts_w: PackedVector2Array = pl["points"] as PackedVector2Array
			if pts_w.size() < 2:
				continue
			var pts_s: PackedVector2Array = PackedVector2Array()
			for p: Vector2 in pts_w:
				pts_s.append(_world_to_sheet(p, map_rect))
			var bmask: PackedByteArray = pl.get("bridge_mask", PackedByteArray()) as PackedByteArray
			if bool(pl.get("has_bridge", false)) and bmask.size() == pts_s.size():
				# Classic atlas parchment halo breaks the lower road underneath overpasses
				var bi: int = 0
				while bi < pts_s.size() - 1:
					if bmask[bi] == 1 or bmask[bi + 1] == 1:
						var seg: PackedVector2Array = PackedVector2Array()
						seg.append(pts_s[bi])
						while bi < pts_s.size() - 1 and (bmask[bi] == 1 or bmask[bi + 1] == 1):
							seg.append(pts_s[bi + 1])
							bi += 1
						draw_polyline(seg, Color(0.93, 0.88, 0.74), 8.6, true)
					else:
						bi += 1
			if str(pl["surface"]) == "dirt":
				_draw_dashed_polyline(pts_s, Color(0.55, 0.39, 0.22), 2.4, 8.0, 6.0)
			else:
				draw_polyline(pts_s, Color(0.24, 0.16, 0.12), 5.6, true)
				draw_polyline(pts_s, Color(0.80, 0.36, 0.24), 3.4, true)

		# Static stop markers & vintage ink labels (NO player location!)
		var font: Font = ThemeDB.fallback_font
		for st: Dictionary in _peninsula.stops:
			var sp3: Vector3 = st["pos"] as Vector3
			var sp: Vector2 = _world_to_sheet(Vector2(sp3.x, sp3.z), map_rect)
			var kind: String = str(st["kind"])
			var sname: String = str(st["name"])
			if kind == "overlook":
				draw_circle(sp, 3.8, Color(0.28, 0.24, 0.18))
				draw_circle(sp, 2.2, Color(0.96, 0.88, 0.62))
			else:
				draw_rect(Rect2(sp - Vector2(4.5, 4.5), Vector2(9.0, 9.0)), Color(0.22, 0.15, 0.11), true)
				draw_rect(Rect2(sp - Vector2(2.6, 2.6), Vector2(5.2, 5.2)), Color(0.98, 0.86, 0.44), true)
			if font != null:
				var loff: Vector2 = Vector2(9.0, 4.0)
				if sp.x > map_rect.position.x + map_rect.size.x * 0.62:
					loff = Vector2(-108.0, 4.0)
				if kind == "overlook":
					loff.y += 14.0
				draw_string(font, sp + loff, sname, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.20, 0.14, 0.10))

	# Paper fold crease lines (3 panels)
	for frac: float in [0.333, 0.666]:
		var fx: float = sheet_rect.position.x + sheet_rect.size.x * frac
		draw_line(Vector2(fx, sheet_rect.position.y), Vector2(fx, sheet_rect.end.y), Color(0.62, 0.56, 0.44, 0.34), 2.0)
	var fy: float = sheet_rect.position.y + sheet_rect.size.y * 0.5
	draw_line(Vector2(sheet_rect.position.x, fy), Vector2(sheet_rect.end.x, fy), Color(0.62, 0.56, 0.44, 0.30), 2.0)

	# Double vintage ink border around sheet & map
	draw_rect(sheet_rect, Color(0.28, 0.22, 0.16), false, 3.0)
	draw_rect(map_rect, Color(0.28, 0.22, 0.16), false, 2.0)

	# Title, Compass Rose, Scale Bar & Legend
	var fnt: Font = ThemeDB.fallback_font
	if fnt != null:
		draw_string(
			fnt,
			Vector2(sheet_rect.position.x + pad, sheet_rect.position.y + 34.0),
			"AEGEAN PENINSULA  •  ROAD MAP '94",
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			19,
			Color(0.22, 0.16, 0.11)
		)
		draw_string(
			fnt,
			Vector2(sheet_rect.end.x - 180.0, sheet_rect.position.y + 33.0),
			"NO GPS • PAPER MAP",
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			12,
			Color(0.56, 0.28, 0.20)
		)

		# Footer legend & scale bar
		var foot_y: float = sheet_rect.end.y - 12.0
		draw_line(Vector2(sheet_rect.position.x + pad, foot_y - 4.0), Vector2(sheet_rect.position.x + pad + 26.0, foot_y - 4.0), Color(0.80, 0.36, 0.24), 3.4)
		draw_string(fnt, Vector2(sheet_rect.position.x + pad + 32.0, foot_y), "Asphalt Road", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.24, 0.18, 0.12))
		_draw_dashed_polyline(
			PackedVector2Array([Vector2(sheet_rect.position.x + pad + 115.0, foot_y - 4.0), Vector2(sheet_rect.position.x + pad + 145.0, foot_y - 4.0)]),
			Color(0.55, 0.39, 0.22), 2.6, 7.0, 5.0
		)
		draw_string(fnt, Vector2(sheet_rect.position.x + pad + 151.0, foot_y), "Dirt Shortcut", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.24, 0.18, 0.12))
		draw_string(fnt, Vector2(sheet_rect.end.x - 135.0, foot_y), "[Tab] Close Map", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.28, 0.20, 0.14))

	# Compass Rose (bottom-left of map area)
	var rose_c: Vector2 = Vector2(map_rect.position.x + 56.0, map_rect.end.y - 54.0)
	draw_circle(rose_c, 28.0, Color(0.94, 0.89, 0.76, 0.88))
	draw_arc(rose_c, 28.0, 0.0, TAU, 24, Color(0.24, 0.18, 0.12), 1.6, true)
	draw_line(rose_c + Vector2(0.0, -22.0), rose_c + Vector2(0.0, 22.0), Color(0.24, 0.18, 0.12), 2.0)
	draw_line(rose_c + Vector2(-22.0, 0.0), rose_c + Vector2(22.0, 0.0), Color(0.24, 0.18, 0.12), 2.0)
	var n_tri: PackedVector2Array = PackedVector2Array([rose_c + Vector2(0.0, -24.0), rose_c + Vector2(-5.5, -8.0), rose_c + Vector2(5.5, -8.0)])
	draw_colored_polygon(n_tri, Color(0.76, 0.20, 0.18))
	if fnt != null:
		draw_string(fnt, rose_c + Vector2(-5.0, -29.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.70, 0.16, 0.14))
		draw_string(fnt, rose_c + Vector2(-4.0, 41.0), "S", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.24, 0.18, 0.12))
		draw_string(fnt, rose_c + Vector2(32.0, 4.0), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.24, 0.18, 0.12))
		draw_string(fnt, rose_c + Vector2(-42.0, 4.0), "W", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.24, 0.18, 0.12))

	# Scale bar (500m)
	var px_per_m: float = map_rect.size.x / (MAP_MAX.x - MAP_MIN.x)
	var bar_w: float = 500.0 * px_per_m
	var bar_x: float = map_rect.end.x - bar_w - 22.0
	var bar_y: float = map_rect.end.y - 22.0
	draw_line(Vector2(bar_x, bar_y), Vector2(bar_x + bar_w, bar_y), Color(0.22, 0.16, 0.11), 3.0)
	draw_line(Vector2(bar_x, bar_y - 5.0), Vector2(bar_x, bar_y + 5.0), Color(0.22, 0.16, 0.11), 2.0)
	draw_line(Vector2(bar_x + bar_w, bar_y - 5.0), Vector2(bar_x + bar_w, bar_y + 5.0), Color(0.22, 0.16, 0.11), 2.0)
	if fnt != null:
		draw_string(fnt, Vector2(bar_x, bar_y - 9.0), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.22, 0.16, 0.11))
		draw_string(fnt, Vector2(bar_x + bar_w - 30.0, bar_y - 9.0), "500 m", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.22, 0.16, 0.11))


func _draw_dashed_polyline(pts: PackedVector2Array, col: Color, width: float, dash: float, gap: float) -> void:
	for i: int in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var seg_len: float = a.distance_to(b)
		if seg_len < 0.01:
			continue
		var dir: Vector2 = (b - a) / seg_len
		var pos: float = 0.0
		while pos < seg_len:
			var end_p: float = minf(seg_len, pos + dash)
			draw_line(a + dir * pos, a + dir * end_p, col, width)
			pos += dash + gap
