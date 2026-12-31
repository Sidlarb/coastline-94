class_name GrandTourStations
extends RefCounted

## Extracted service station, starter/guest garage placement, workbench, gear table & flat lot builders for GrandTourWorld.

var _w: GrandTourWorld = null


func _init(world: GrandTourWorld) -> void:
	_w = world


func _build_flat_lot(parent: Node3D, local_pos: Vector3, lot_size: Vector2, mat: Material) -> StaticBody3D:
	if _w._mat_lot_plinth == null:
		_w._mat_lot_plinth = StandardMaterial3D.new()
		_w._mat_lot_plinth.albedo_color = Color(0.24, 0.24, 0.23)
		_w._mat_lot_plinth.roughness = 0.94
	var sb: StaticBody3D = StaticBody3D.new()
	sb.collision_layer = 1
	sb.position = local_pos + Vector3(0.0, -0.14, 0.0)
	parent.add_child(sb)
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(lot_size.x, 0.28, lot_size.y)
	mi.mesh = bm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sb.add_child(mi)
	var col: CollisionShape3D = CollisionShape3D.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = bm.size
	col.shape = bs
	sb.add_child(col)
	# Fix 2: Deep solid retaining foundation plinth so sloped service aprons never visually float
	var plinth_mi: MeshInstance3D = MeshInstance3D.new()
	var pbm: BoxMesh = BoxMesh.new()
	pbm.size = Vector3(maxf(0.5, lot_size.x - 0.25), 11.0, maxf(0.5, lot_size.y - 0.25))
	plinth_mi.mesh = pbm
	plinth_mi.material_override = _w._mat_lot_plinth
	plinth_mi.position = Vector3(0.0, -5.64, 0.0)
	plinth_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sb.add_child(plinth_mi)
	var pcol: CollisionShape3D = CollisionShape3D.new()
	var pbs: BoxShape3D = BoxShape3D.new()
	pbs.size = Vector3(pbm.size.x, 3.5, pbm.size.z)
	pcol.shape = pbs
	pcol.position = Vector3(0.0, -1.89, 0.0)
	sb.add_child(pcol)
	return sb


func _build_fuel_pump(parent: Node3D, local_pos: Vector3, yaw: float) -> void:
	var pump: StaticBody3D = _w.FUEL_PUMP_SCRIPT.new() as StaticBody3D
	pump.name = "FuelPump"
	pump.position = local_pos
	pump.rotation.y = yaw
	parent.add_child(pump)
	var model: Node3D = _w.FUEL_PUMP_MODEL.instantiate() as Node3D
	pump.add_child(model)
	var col: CollisionShape3D = CollisionShape3D.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = Vector3(0.95, 1.9, 0.95)
	col.shape = bs
	col.position = Vector3(0.0, 0.95, 0.0)
	pump.add_child(col)


func _build_job_board(parent: Node3D, local_pos: Vector3, yaw: float, board_id: String, dest_id: String, dest_label: String) -> void:
	var jb: StaticBody3D = _w.JOB_BOARD_SCRIPT.new() as StaticBody3D
	jb.name = "JobBoard_" + board_id
	jb.set("board_id", board_id)
	jb.set("destination_id", dest_id)
	jb.set("destination_label", dest_label)
	jb.position = local_pos
	jb.rotation.y = yaw
	parent.add_child(jb)
	var model: Node3D = _w.JOB_BOARD_MODEL.instantiate() as Node3D
	jb.add_child(model)
	var col: CollisionShape3D = CollisionShape3D.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = Vector3(2.2, 2.1, 0.5)
	col.shape = bs
	col.position = Vector3(0.0, 1.05, 0.0)
	jb.add_child(col)

	var pal: Node3D = _w.PALLET_MODEL.instantiate() as Node3D
	pal.position = Vector3(0.0, 0.0, 1.9)
	jb.add_child(pal)

	var lbl: Label3D = Label3D.new()
	lbl.text = "OPTIONAL CARGO\n→ %s" % dest_label
	lbl.font_size = 24
	lbl.outline_size = 6
	lbl.position = Vector3(0.0, 2.72, 0.24)
	lbl.modulate = Color(1.0, 0.90, 0.62)
	jb.add_child(lbl)


func _build_delivery_zone(parent: Node3D, local_pos: Vector3, zone_id: String, zone_label: String) -> void:
	var dz: Area3D = _w.DELIVERY_ZONE_SCRIPT.new() as Area3D
	dz.name = "DeliveryZone_" + zone_id
	dz.set("zone_id", zone_id)
	dz.set("zone_label", zone_label)
	dz.position = local_pos
	parent.add_child(dz)
	var col: CollisionShape3D = CollisionShape3D.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = Vector3(3.4, 2.0, 3.4)
	col.shape = bs
	col.position = Vector3(0.0, 1.0, 0.0)
	dz.add_child(col)
	var pad: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(3.2, 0.05, 3.2)
	pad.mesh = bm
	pad.position = Vector3(0.0, 0.03, 0.0)
	pad.material_override = _w._mat_zone_glow
	pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dz.add_child(pad)


func _build_parts_workbench(parent: Node3D, local_pos: Vector3, yaw: float) -> void:
	var bench: Node3D = _w.WORKBENCH_MODEL.instantiate() as Node3D
	bench.position = local_pos
	bench.rotation.y = yaw
	parent.add_child(bench)

	var specs: Array = [
		["headlights", "Rally Fog Lights", 65, Color(0.96, 0.78, 0.24), -3.0],
		["tires", "All-Terrain Tires", 85, Color(0.22, 0.24, 0.26), -2.0],
		["suspension", "Heavy Springs", 90, Color(0.22, 0.46, 0.78), -1.0],
		["engine", "Twin-Carb Turbo", 120, Color(0.84, 0.22, 0.18), 0.0],
		["radiator", "Alu Radiator", 75, Color(0.70, 0.78, 0.86), 1.0],
		["gearbox", "5-Speed Gearbox", 110, Color(0.56, 0.62, 0.68), 2.0],
		["exhaust", "Sport Exhaust", 95, Color(0.86, 0.88, 0.90), 3.0]
	]
	for sp: Array in specs:
		var uid: String = str(sp[0])
		var item: StaticBody3D = _w.PARTS_SHOP_ITEM_SCRIPT.new() as StaticBody3D
		item.set("upgrade_id", uid)
		item.set("part_name", str(sp[1]))
		item.set("price", int(sp[2]))
		item.set("part_color", sp[3] as Color)
		item.position = Vector3(float(sp[4]), 0.93, 0.0)
		bench.add_child(item)

		var disp_scene: PackedScene = null
		var disp_scale: float = 1.0
		var disp_y: float = 0.04
		var disp_rot_y: float = 0.0
		match uid:
			"engine":
				disp_scene = _w.PART_TURBO_MODEL
				disp_scale = 0.78
				disp_y = 0.01
				disp_rot_y = 0.35
			"radiator":
				disp_scene = _w.PART_RADIATOR_MODEL
				disp_scale = 0.58
				disp_y = 0.11
				disp_rot_y = 0.0
			"gearbox":
				disp_scene = _w.PART_GEARBOX_MODEL
				disp_scale = 0.86
				disp_y = 0.11
				disp_rot_y = -0.35
			"exhaust":
				disp_scene = _w.PART_EXHAUST_MODEL
				disp_scale = 0.85
				disp_y = 0.09
				disp_rot_y = 0.25

		if disp_scene != null:
			var model: Node3D = disp_scene.instantiate() as Node3D
			model.scale = Vector3.ONE * disp_scale
			model.position = Vector3(0.0, disp_y, 0.0)
			model.rotation.y = disp_rot_y
			item.add_child(model)
		else:
			var mi: MeshInstance3D = MeshInstance3D.new()
			var bm: BoxMesh = BoxMesh.new()
			bm.size = Vector3(0.38, 0.26, 0.34)
			mi.mesh = bm
			mi.position = Vector3(0.0, 0.13, 0.0)
			mi.material_override = StandardMaterial3D.new()
			(mi.material_override as StandardMaterial3D).albedo_color = sp[3] as Color
			item.add_child(mi)

		var col: CollisionShape3D = CollisionShape3D.new()
		var bs: BoxShape3D = BoxShape3D.new()
		bs.size = Vector3(0.54, 0.36, 0.48)
		col.shape = bs
		col.position = Vector3(0.0, 0.16, 0.0)
		item.add_child(col)


func _build_gear_table(parent: Node3D, local_pos: Vector3) -> void:
	var tbl: StaticBody3D = StaticBody3D.new()
	tbl.collision_layer = 1
	tbl.position = local_pos
	parent.add_child(tbl)
	var top: MeshInstance3D = MeshInstance3D.new()
	var tbm: BoxMesh = BoxMesh.new()
	tbm.size = Vector3(3.2, 0.12, 1.0)
	top.mesh = tbm
	top.position = Vector3(0.0, 0.80, 0.0)
	top.material_override = _w._mat_wood
	tbl.add_child(top)
	var col: CollisionShape3D = CollisionShape3D.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = Vector3(3.2, 0.86, 1.0)
	col.shape = bs
	col.position = Vector3(0.0, 0.43, 0.0)
	tbl.add_child(col)

	var kinds: Array[String] = ["jerrycan", "toolbox", "flashlight", "thermos", "cigarettes", "drink"]
	for i: int in range(kinds.size()):
		var g: RigidBody3D = _w.ROAD_GEAR_ITEM_SCRIPT.new() as RigidBody3D
		g.set("gear_kind", kinds[i])
		g.position = Vector3(-1.25 + float(i) * 0.50, 1.02, 0.0)
		tbl.add_child(g)


func _add_ambient_emitter_3d(parent: Node3D, node_name: String, local_pos: Vector3, sfx_key: String, vol_db: float, max_dist: float) -> void:
	var p3d: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	p3d.name = node_name
	p3d.position = local_pos
	p3d.bus = "Ambience"
	p3d.unit_size = 2.6
	p3d.max_distance = max_dist
	p3d.volume_db = vol_db
	var stream: AudioStream = AudioManager.get_sfx_stream(sfx_key)
	if stream != null:
		p3d.stream = stream
		p3d.autoplay = true
	parent.add_child(p3d)


func _build_stop_in_chunk(parent: Node3D, stop_info: Dictionary) -> void:
	var kind: String = str(stop_info["kind"])
	var stop_id: String = str(stop_info["id"])
	var stop_name: String = str(stop_info["name"])
	var next_id: String = str(stop_info.get("next_stop_id", "gt_stop_1"))
	var next_name: String = str(stop_info.get("next_stop_name", "Next Outpost"))
	var pos: Vector3 = stop_info["pos"] as Vector3
	var fwd: Vector3 = stop_info["fwd"] as Vector3
	var yaw: float = atan2(-fwd.x, -fwd.z)

	var st_root: Node3D = Node3D.new()
	st_root.name = "Stop_%s_%s" % [stop_id, kind]
	st_root.position = pos
	st_root.rotation.y = yaw
	parent.add_child(st_root)

	# Apron strictly outside the driving lanes so yellow/white highway stripes stay razor sharp
	_build_flat_lot(st_root, Vector3(17.5, -0.02, 0.0), Vector2(26.0, 34.0), _w._mat_parking_lot)
	_build_flat_lot(st_root, Vector3(-8.5, -0.02, 0.0), Vector2(8.0, 20.0), _w._mat_parking_lot)

	# Gas Canopy + Fuel Pump on every stop
	var canopy: Node3D = _w.GAS_CANOPY_MODEL.instantiate() as Node3D
	canopy.position = Vector3(9.5, 0.0, -3.5)
	st_root.add_child(canopy)
	var sign_lbl: Label3D = Label3D.new()
	sign_lbl.text = stop_name.to_upper()
	sign_lbl.font_size = 54
	sign_lbl.position = Vector3(-3.86, 4.25, 0.0)
	sign_lbl.rotation.y = -PI * 0.5
	sign_lbl.modulate = Color(1.0, 0.88, 0.60)
	canopy.add_child(sign_lbl)
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = Vector3(0.0, 3.7, 0.0)
	lamp.light_color = Color(1.0, 0.66, 0.30)
	lamp.light_energy = 2.6
	lamp.omni_range = 18.0
	lamp.set_meta("base_energy", 2.8)
	lamp.add_to_group("dusk_lights")
	canopy.add_child(lamp)
	_add_ambient_emitter_3d(canopy, "GasCanopyHum", Vector3(0.0, 3.6, 0.0), "hum_fluorescent", -19.0, 16.0)
	_build_fuel_pump(st_root, Vector3(8.5, 0.0, -3.5), -PI * 0.5)

	# Payphone booth
	var phone: StaticBody3D = _w.PAYPHONE_BOOTH_SCRIPT.new() as StaticBody3D
	phone.name = "Payphone_" + stop_id
	phone.set("booth_id", stop_id + "_phone")
	phone.set("contract_dest_id", next_id)
	phone.set("contract_dest_label", next_name)
	phone.position = Vector3(15.2, 0.0, -12.5)
	phone.rotation.y = -PI * 0.5
	st_root.add_child(phone)

	if kind == "start_station":
		var mart: Node3D = _w.COVE_MINI_MART_SCRIPT.new() as Node3D
		mart.name = "CoveMiniMart"
		mart.position = Vector3(19.6, 0.0, 7.6)
		st_root.add_child(mart)
		_add_ambient_emitter_3d(mart, "MiniMartCoolerHum", Vector3(0.0, 1.3, -1.2), "hum_cooler", -15.5, 12.0)

		var wash: CarWashBay = CarWashBay.new()
		wash.name = "WashBay"
		wash.position = Vector3(10.5, 0.0, 12.2)
		wash.rotation.y = -PI * 0.5
		st_root.add_child(wash)

		_build_parts_workbench(st_root, Vector3(15.5, 0.0, -2.0), -PI * 0.5)
		_build_gear_table(st_root, Vector3(12.2, 0.0, 8.2))
		_build_job_board(st_root, Vector3(-7.0, 0.0, -4.0), PI * 0.5, stop_id + "_board", next_id, next_name)

		# Extend flat asphalt lot north and place 3-bay randomized shutter starter garage facing the ongoing highway (-X)
		_build_flat_lot(st_root, Vector3(16.0, -0.02, -23.5), Vector2(23.0, 16.0), _w._mat_parking_lot)
		_w._starter_garage = _w.STARTER_GARAGE_SCRIPT.new() as StarterGarage
		_w._starter_garage.name = "StarterGarage"
		_w._starter_garage.position = Vector3(17.0, 0.0, -23.5)
		_w._starter_garage.rotation.y = PI * 0.5
		st_root.add_child(_w._starter_garage)
		# Mirrored guest starter garage so joining co-op clients never overlap Host's cars
		if not GameState._is_audit_mode():
			if _w.peninsula != null and _w.peninsula.expedition_id == "timber_ridge_highway":
				_build_flat_lot(st_root, Vector3(-16.0, -0.02, -23.5), Vector2(23.0, 16.0), _w._mat_parking_lot)
				_w._guest_starter_garage = _w.STARTER_GARAGE_SCRIPT.new() as StarterGarage
				_w._guest_starter_garage.position = Vector3(-17.0, 0.0, -23.5)
				_w._guest_starter_garage.rotation.y = -PI * 0.5
				st_root.add_child(_w._guest_starter_garage)
				_w._guest_starter_garage.name = "GuestStarterGarage"
			else:
				_build_flat_lot(st_root, Vector3(16.0, -0.02, -39.5), Vector2(23.0, 15.0), _w._mat_parking_lot)
				_w._guest_starter_garage = _w.STARTER_GARAGE_SCRIPT.new() as StarterGarage
				_w._guest_starter_garage.position = Vector3(17.0, 0.0, -39.5)
				_w._guest_starter_garage.rotation.y = PI * 0.5
				st_root.add_child(_w._guest_starter_garage)
				_w._guest_starter_garage.name = "GuestStarterGarage"
	elif kind == "gas_mart":
		var mart2: Node3D = _w.COVE_MINI_MART_SCRIPT.new() as Node3D
		mart2.position = Vector3(19.6, 0.0, 6.5)
		st_root.add_child(mart2)
		_add_ambient_emitter_3d(mart2, "MiniMartCoolerHum", Vector3(0.0, 1.3, -1.2), "hum_cooler", -15.5, 12.0)
		_build_parts_workbench(st_root, Vector3(15.0, 0.0, -4.5), -PI * 0.5)
		_build_delivery_zone(st_root, Vector3(-6.8, 0.0, 5.0), stop_id, stop_name)
		_build_job_board(st_root, Vector3(-6.8, 0.0, -4.0), PI * 0.5, stop_id + "_board", next_id, next_name)
	elif kind == "motel_diner":
		var motel: Node3D = _w.MOTEL_BUILDING_MODEL.instantiate() as Node3D
		motel.position = Vector3(20.5, 0.0, -6.0)
		st_root.add_child(motel)
		var neon: Node3D = _w.MOTEL_NEON_SIGN_MODEL.instantiate() as Node3D
		neon.position = Vector3(11.0, 0.0, -13.0)
		st_root.add_child(neon)
		var room4: Node3D = _w.MOTEL_ROOM4_SCRIPT.new() as Node3D
		room4.position = Vector3(20.5, 0.0, 4.5)
		st_root.add_child(room4)
		var diner: Node3D = _w.PINECREST_DINER_MODEL.instantiate() as Node3D
		diner.position = Vector3(20.5, 0.0, 11.5)
		st_root.add_child(diner)
		_add_ambient_emitter_3d(diner, "DinerAmbience", Vector3(-0.6, 1.6, -0.4), "diner_ambience", -16.5, 16.0)
		var pie: StaticBody3D = _w.DINER_PIE_PLATE_SCRIPT.new() as StaticBody3D
		pie.position = Vector3(18.5, 1.12, 11.5)
		st_root.add_child(pie)
		_build_delivery_zone(st_root, Vector3(-6.8, 0.0, 5.0), stop_id, stop_name)
		_build_job_board(st_root, Vector3(-6.8, 0.0, -4.0), PI * 0.5, stop_id + "_board", next_id, next_name)
	else:
		var tav: Node3D = _w.HARBOR_TAVERN_MODEL.instantiate() as Node3D
		tav.position = Vector3(19.5, 0.0, 5.5)
		st_root.add_child(tav)
		_build_parts_workbench(st_root, Vector3(15.0, 0.0, -4.5), -PI * 0.5)
		_build_delivery_zone(st_root, Vector3(-6.8, 0.0, 5.0), stop_id, stop_name)
		_build_job_board(st_root, Vector3(-6.8, 0.0, -4.0), PI * 0.5, stop_id + "_board", next_id, next_name)
