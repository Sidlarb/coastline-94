class_name GrandTourLandmarks
extends RefCounted

## Extracted landmark, rock tunnel, alpine gallery, finish cape & start departure tunnel builders for GrandTourWorld.

var _w: GrandTourWorld = null


func _init(world: GrandTourWorld) -> void:
	_w = world


func _build_rock_tunnel(parent: Node3D, curve: Curve3D, c_len: float, half_w: float) -> void:
	var tun_root: Node3D = Node3D.new()
	tun_root.name = "RockTunnel"
	tun_root.add_to_group("gt_rock_tunnels")
	parent.add_child(tun_root)

	var d_start: float = c_len * 0.18
	var d_end: float = c_len * 0.40
	var segs: int = 8
	var clear_hw: float = half_w + 1.4
	var clear_h: float = 5.6
	for i: int in range(segs):
		var d0: float = lerpf(d_start, d_end, float(i) / float(segs))
		var d1: float = lerpf(d_start, d_end, float(i + 1) / float(segs))
		var dm: float = (d0 + d1) * 0.5
		var p0: Vector3 = curve.sample_baked(d0)
		var p1: Vector3 = curve.sample_baked(d1)
		var pm: Vector3 = (p0 + p1) * 0.5
		var seg_vec: Vector3 = p1 - p0
		var seg_len: float = seg_vec.length() + 0.6
		var fwd: Vector3 = Vector3(seg_vec.x, 0.0, seg_vec.z).normalized()
		var right: Vector3 = fwd.cross(Vector3.UP).normalized()
		var yaw: float = atan2(-fwd.x, -fwd.z)

		# Side rock walls with collision
		for side: float in [-1.0, 1.0]:
			var wall: StaticBody3D = StaticBody3D.new()
			wall.collision_layer = 1
			wall.position = pm + right * (side * (clear_hw + 1.6)) + Vector3(0.0, clear_h * 0.5 - 0.3, 0.0)
			wall.rotation.y = yaw
			tun_root.add_child(wall)
			var wmi: MeshInstance3D = MeshInstance3D.new()
			var wbm: BoxMesh = BoxMesh.new()
			wbm.size = Vector3(3.2, clear_h + 1.2, seg_len)
			wmi.mesh = wbm
			wmi.material_override = _w._mat_rock_tunnel
			wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wall.add_child(wmi)
			var wc: CollisionShape3D = CollisionShape3D.new()
			var wbs: BoxShape3D = BoxShape3D.new()
			wbs.size = wbm.size
			wc.shape = wbs
			wall.add_child(wc)

		# Rugged arched rocky roof overhead (generous clearance >= 5.6m)
		var roof: MeshInstance3D = MeshInstance3D.new()
		var rbm: BoxMesh = BoxMesh.new()
		rbm.size = Vector3(clear_hw * 2.0 + 7.2, 4.4, seg_len)
		roof.mesh = rbm
		roof.position = pm + Vector3(0.0, clear_h + 2.2, 0.0)
		roof.rotation.y = yaw
		roof.material_override = _w._mat_rock_tunnel
		roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tun_root.add_child(roof)

		# Warm amber interior tunnel lights every 2 segments
		if i % 2 == 1:
			var lamp: OmniLight3D = OmniLight3D.new()
			lamp.position = curve.sample_baked(dm) + Vector3(0.0, clear_h - 0.65, 0.0)
			lamp.light_color = Color(1.0, 0.64, 0.26)
			lamp.light_energy = 3.2
			lamp.omni_range = 16.0
			lamp.shadow_enabled = false
			tun_root.add_child(lamp)


func _build_alpine_rock_gallery(parent: Node3D, curve: Curve3D, c_len: float, half_w: float, open_side: float = -1.0) -> void:
	var gal_root: Node3D = Node3D.new()
	gal_root.name = "AlpineRockGallery"
	gal_root.add_to_group("gt_rock_tunnels")
	gal_root.add_to_group("gt_hero_vistas")
	parent.add_child(gal_root)

	var d_start: float = c_len * 0.18
	var d_end: float = c_len * 0.42
	var segs: int = 10
	var clear_hw: float = half_w + 1.5
	var clear_h: float = 5.8
	var concrete_mat: Material = _w._mat_bridge
	var rock_side: float = -open_side
	for i: int in range(segs):
		var d0: float = lerpf(d_start, d_end, float(i) / float(segs))
		var d1: float = lerpf(d_start, d_end, float(i + 1) / float(segs))
		var p0: Vector3 = curve.sample_baked(d0)
		var p1: Vector3 = curve.sample_baked(d1)
		var pm: Vector3 = (p0 + p1) * 0.5
		var seg_vec: Vector3 = p1 - p0
		var seg_len: float = seg_vec.length() + 0.5
		var fwd: Vector3 = Vector3(seg_vec.x, 0.0, seg_vec.z).normalized()
		var right: Vector3 = fwd.cross(Vector3.UP).normalized()
		var yaw: float = atan2(-fwd.x, -fwd.z)

		# Solid mountain rock retaining wall on cliff side (-open_side)
		var wall: StaticBody3D = StaticBody3D.new()
		wall.collision_layer = 1
		wall.position = pm + right * (rock_side * (clear_hw + 1.5)) + Vector3(0.0, clear_h * 0.5 - 0.2, 0.0)
		wall.rotation.y = yaw
		gal_root.add_child(wall)
		var wmi: MeshInstance3D = MeshInstance3D.new()
		var wbm: BoxMesh = BoxMesh.new()
		wbm.size = Vector3(3.0, clear_h + 1.4, seg_len)
		wmi.mesh = wbm
		wmi.material_override = _w._mat_rock_tunnel
		wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wall.add_child(wmi)
		var wc: CollisionShape3D = CollisionShape3D.new()
		var wbs: BoxShape3D = BoxShape3D.new()
		wbs.size = wbm.size
		wc.shape = wbs
		wall.add_child(wc)

		# Open-sided colonnade pillar on abyss side (open_side) so light shafts rake across the road!
		var pil: StaticBody3D = StaticBody3D.new()
		pil.collision_layer = 1
		pil.position = p0 + right * (open_side * (clear_hw + 0.45)) + Vector3(0.0, clear_h * 0.5 - 0.2, 0.0)
		pil.rotation.y = yaw
		gal_root.add_child(pil)
		var pmi: MeshInstance3D = MeshInstance3D.new()
		var pbm: BoxMesh = BoxMesh.new()
		pbm.size = Vector3(0.95, clear_h + 0.8, 1.05)
		pmi.mesh = pbm
		pmi.material_override = concrete_mat
		pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pil.add_child(pmi)
		var pc: CollisionShape3D = CollisionShape3D.new()
		var pbs: BoxShape3D = BoxShape3D.new()
		pbs.size = pbm.size
		pc.shape = pbs
		pil.add_child(pc)

		# Heavy overhanging slab roof
		var roof: MeshInstance3D = MeshInstance3D.new()
		var rbm: BoxMesh = BoxMesh.new()
		rbm.size = Vector3(clear_hw * 2.0 + 4.8, 2.2, seg_len)
		roof.mesh = rbm
		roof.position = pm + Vector3(0.0, clear_h + 1.0, 0.0)
		roof.rotation.y = yaw
		roof.material_override = concrete_mat
		roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gal_root.add_child(roof)

		# Subtle warm gallery ceiling lamps so rock gallery stays architectural & legible
		if i % 3 == 1:
			var glamp: OmniLight3D = OmniLight3D.new()
			glamp.position = pm + Vector3(0.0, clear_h - 0.55, 0.0)
			glamp.light_color = Color(1.0, 0.80, 0.52)
			glamp.light_energy = 2.2
			glamp.omni_range = 18.0
			glamp.shadow_enabled = false
			gal_root.add_child(glamp)


func _build_aegean_windmill(parent: Node3D, vf: Dictionary) -> void:
	var pos: Vector3 = vf.get("pos", Vector3.ZERO) as Vector3
	if pos == Vector3.ZERO:
		return
	var root: Node3D = Node3D.new()
	root.name = "AegeanWindmill"
	root.add_to_group("gt_hero_vistas")
	var sy: float = float(_w.peninsula.sample_world_terrain(pos.x, pos.z)["y"])
	root.position = Vector3(pos.x, sy - 0.5, pos.z)
	root.rotation.y = float(vf.get("yaw", 0.0)) + PI * 0.25
	parent.add_child(root)

	var white_mat: ShaderMaterial = ShaderMaterial.new()
	white_mat.shader = _w.ARCH_SHADER
	white_mat.set_shader_parameter("mat_style", 0)
	white_mat.set_shader_parameter("base_color", Color(0.93, 0.91, 0.85))
	white_mat.set_shader_parameter("alt_color", Color(0.76, 0.72, 0.64))
	white_mat.set_shader_parameter("ao_strength", 0.28)
	white_mat.set_shader_parameter("rough_base", 0.90)
	var blue_mat: StandardMaterial3D = StandardMaterial3D.new()
	blue_mat.albedo_color = Color(0.18, 0.42, 0.68)
	blue_mat.roughness = 0.72
	var sail_mat: StandardMaterial3D = StandardMaterial3D.new()
	sail_mat.albedo_color = Color(0.96, 0.93, 0.82)
	sail_mat.roughness = 0.82

	var tower: MeshInstance3D = MeshInstance3D.new()
	var tm: CylinderMesh = CylinderMesh.new()
	tm.bottom_radius = 4.2
	tm.top_radius = 3.0
	tm.height = 12.5
	tm.radial_segments = 10
	tower.mesh = tm
	tower.position = Vector3(0.0, 6.25, 0.0)
	tower.material_override = white_mat
	tower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(tower)

	var cap: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.bottom_radius = 3.4
	cm.top_radius = 0.3
	cm.height = 3.6
	cm.radial_segments = 10
	cap.mesh = cm
	cap.position = Vector3(0.0, 14.3, 0.0)
	cap.material_override = blue_mat
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(cap)

	var hub: Node3D = Node3D.new()
	hub.name = "WindmillBlades"
	hub.add_to_group("rotating_windmills")
	_w._windmill_hubs.append(hub)
	hub.position = Vector3(0.0, 11.8, 3.55)
	root.add_child(hub)
	for bi: int in range(4):
		var blade_wrap: Node3D = Node3D.new()
		blade_wrap.rotation.z = float(bi) * (PI * 0.5)
		hub.add_child(blade_wrap)
		var spar: MeshInstance3D = MeshInstance3D.new()
		var sbm: BoxMesh = BoxMesh.new()
		sbm.size = Vector3(0.28, 7.6, 0.16)
		spar.mesh = sbm
		spar.position = Vector3(0.0, 3.8, 0.0)
		spar.material_override = _w._mat_wood
		spar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		blade_wrap.add_child(spar)
		var cloth: MeshInstance3D = MeshInstance3D.new()
		var cbm: BoxMesh = BoxMesh.new()
		cbm.size = Vector3(1.15, 5.4, 0.06)
		cloth.mesh = cbm
		cloth.position = Vector3(0.55, 4.4, 0.06)
		cloth.material_override = sail_mat
		cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		blade_wrap.add_child(cloth)

	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = Vector3(0.0, 3.0, 4.6)
	lamp.light_color = Color(1.0, 0.72, 0.34)
	lamp.light_energy = 2.4
	lamp.omni_range = 16.0
	lamp.shadow_enabled = false
	lamp.set_meta("base_energy", 2.6)
	lamp.add_to_group("dusk_lights")
	root.add_child(lamp)


func _build_red_rock_arch(parent: Node3D, vf: Dictionary) -> void:
	var pos: Vector3 = vf.get("pos", Vector3.ZERO) as Vector3
	if pos == Vector3.ZERO:
		return
	var root: Node3D = Node3D.new()
	root.name = "RedRockArch"
	root.add_to_group("gt_hero_vistas")
	var sy: float = float(_w.peninsula.sample_world_terrain(pos.x, pos.z)["y"])
	var arch_yaw: float = float(vf.get("yaw", 0.0)) + PI * 0.35
	var ax: Vector3 = Basis(Vector3.UP, arch_yaw) * Vector3(12.2, 0.0, 0.0)
	var sy_l: float = float(_w.peninsula.sample_world_terrain(pos.x - ax.x, pos.z - ax.z)["y"])
	var sy_r: float = float(_w.peninsula.sample_world_terrain(pos.x + ax.x, pos.z + ax.z)["y"])
	var sy_min: float = minf(sy, minf(sy_l, sy_r))
	root.position = Vector3(pos.x, sy_min - 4.0, pos.z)
	root.rotation.y = arch_yaw
	parent.add_child(root)

	var terra_hi: ShaderMaterial = ShaderMaterial.new()
	terra_hi.shader = _w.ARCH_SHADER
	terra_hi.set_shader_parameter("mat_style", 5)
	terra_hi.set_shader_parameter("base_color", Color(0.70, 0.35, 0.20))
	terra_hi.set_shader_parameter("alt_color", Color(0.49, 0.23, 0.14))
	terra_hi.set_shader_parameter("ao_strength", 0.22)
	terra_hi.set_shader_parameter("rough_base", 0.94)
	var terra_lo: ShaderMaterial = ShaderMaterial.new()
	terra_lo.shader = _w.ARCH_SHADER
	terra_lo.set_shader_parameter("mat_style", 5)
	terra_lo.set_shader_parameter("base_color", Color(0.56, 0.27, 0.16))
	terra_lo.set_shader_parameter("alt_color", Color(0.38, 0.18, 0.11))
	terra_lo.set_shader_parameter("ao_strength", 0.28)
	terra_lo.set_shader_parameter("rough_base", 0.96)

	var top_h: float = maxf(24.0, (sy - sy_min) + 22.0)
	# Twin tapered sandstone buttresses anchored below the lowest leg terrain height
	for side: float in [-1.0, 1.0]:
		var leg: MeshInstance3D = MeshInstance3D.new()
		var lcm: CylinderMesh = CylinderMesh.new()
		lcm.top_radius = 4.0
		lcm.bottom_radius = 6.2
		lcm.height = top_h + 12.0
		lcm.radial_segments = 6
		leg.mesh = lcm
		leg.position = Vector3(side * 12.2, (top_h + 12.0) * 0.5 - 10.0, 0.0)
		leg.rotation.z = side * 0.12
		leg.material_override = terra_lo
		leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(leg)

		var shoulder: MeshInstance3D = MeshInstance3D.new()
		var scm: CylinderMesh = CylinderMesh.new()
		scm.top_radius = 3.6
		scm.bottom_radius = 4.6
		scm.height = 10.0
		scm.radial_segments = 6
		shoulder.mesh = scm
		shoulder.position = Vector3(side * 7.8, top_h - 1.5, 0.0)
		shoulder.rotation.z = side * 0.58
		shoulder.material_override = terra_hi
		shoulder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(shoulder)

	var span: MeshInstance3D = MeshInstance3D.new()
	var spcm: CylinderMesh = CylinderMesh.new()
	spcm.top_radius = 3.3
	spcm.bottom_radius = 3.7
	spcm.height = 19.0
	spcm.radial_segments = 6
	span.mesh = spcm
	span.position = Vector3(0.0, top_h + 1.6, 0.0)
	span.rotation.z = PI * 0.5
	span.material_override = terra_hi
	span.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(span)


func _build_firewatch_tower(parent: Node3D, vf: Dictionary) -> void:
	var pos: Vector3 = vf.get("pos", Vector3.ZERO) as Vector3
	if pos == Vector3.ZERO:
		return
	var root: Node3D = Node3D.new()
	root.name = "FirewatchTower"
	root.add_to_group("gt_hero_vistas")
	var sy: float = float(_w.peninsula.sample_world_terrain(pos.x, pos.z)["y"])
	root.position = Vector3(pos.x, sy - 0.8, pos.z)
	root.rotation.y = float(vf.get("yaw", 0.0)) + PI * 0.25
	parent.add_child(root)

	var timber_dark: StandardMaterial3D = StandardMaterial3D.new()
	timber_dark.albedo_color = Color(0.28, 0.19, 0.13)
	timber_dark.roughness = 0.92
	var cabin_mat: StandardMaterial3D = StandardMaterial3D.new()
	cabin_mat.albedo_color = Color(0.58, 0.54, 0.45)
	cabin_mat.roughness = 0.86
	var glass_glow: StandardMaterial3D = StandardMaterial3D.new()
	glass_glow.albedo_color = Color(1.0, 0.78, 0.36)
	glass_glow.emission_enabled = true
	glass_glow.emission = Color(1.0, 0.68, 0.24)
	glass_glow.emission_energy_multiplier = 2.6

	# 4 splayed heavy timber stilts + cross landings
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var stilt: MeshInstance3D = MeshInstance3D.new()
			var sbm: BoxMesh = BoxMesh.new()
			sbm.size = Vector3(0.42, 13.5, 0.42)
			stilt.mesh = sbm
			stilt.position = Vector3(sx * 2.15, 6.6, sz * 2.15)
			stilt.rotation = Vector3(-sz * 0.06, 0.0, sx * 0.06)
			stilt.material_override = timber_dark
			stilt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(stilt)

	var deck: MeshInstance3D = MeshInstance3D.new()
	var dbm: BoxMesh = BoxMesh.new()
	dbm.size = Vector3(5.8, 0.4, 5.8)
	deck.mesh = dbm
	deck.position = Vector3(0.0, 13.1, 0.0)
	deck.material_override = timber_dark
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(deck)

	var cab: MeshInstance3D = MeshInstance3D.new()
	var cbm: BoxMesh = BoxMesh.new()
	cbm.size = Vector3(3.8, 2.8, 3.8)
	cab.mesh = cbm
	cab.position = Vector3(0.0, 14.7, 0.0)
	cab.material_override = cabin_mat
	cab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(cab)

	var win_band: MeshInstance3D = MeshInstance3D.new()
	var wbm: BoxMesh = BoxMesh.new()
	wbm.size = Vector3(3.96, 1.05, 3.96)
	win_band.mesh = wbm
	win_band.position = Vector3(0.0, 15.0, 0.0)
	win_band.material_override = glass_glow
	win_band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(win_band)

	var roof: MeshInstance3D = MeshInstance3D.new()
	var rm: CylinderMesh = CylinderMesh.new()
	rm.bottom_radius = 3.55
	rm.top_radius = 0.25
	rm.height = 1.9
	rm.radial_segments = 4
	roof.mesh = rm
	roof.position = Vector3(0.0, 17.0, 0.0)
	roof.rotation.y = PI * 0.25
	roof.material_override = timber_dark
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(roof)

	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = Vector3(0.0, 15.2, 0.0)
	lamp.light_color = Color(1.0, 0.68, 0.26)
	lamp.light_energy = 3.0
	lamp.omni_range = 24.0
	lamp.shadow_enabled = false
	lamp.set_meta("base_energy", 3.4)
	lamp.add_to_group("dusk_lights")
	root.add_child(lamp)


func _build_lagoon_stilt_pier(parent: Node3D, vf: Dictionary) -> void:
	var pos: Vector3 = vf.get("pos", Vector3.ZERO) as Vector3
	if pos == Vector3.ZERO:
		return
	var root: Node3D = Node3D.new()
	root.name = "LagoonStiltPier"
	root.add_to_group("gt_hero_vistas")
	root.position = Vector3(pos.x, GrandTourRules.OCEAN_Y + 0.55, pos.z)
	root.rotation.y = float(vf.get("yaw", 0.0)) + PI * 0.5
	parent.add_child(root)

	# Weathered timber boardwalk + stilts
	var plank: MeshInstance3D = MeshInstance3D.new()
	var pbm: BoxMesh = BoxMesh.new()
	pbm.size = Vector3(22.0, 0.32, 3.6)
	plank.mesh = pbm
	plank.position = Vector3(0.0, 1.0, 0.0)
	plank.material_override = _w._mat_wood
	plank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(plank)
	for px: float in [-9.0, -3.0, 3.0, 9.0]:
		for pz: float in [-1.5, 1.5]:
			var pile: MeshInstance3D = MeshInstance3D.new()
			var pm: CylinderMesh = CylinderMesh.new()
			pm.top_radius = 0.22
			pm.bottom_radius = 0.26
			pm.height = 4.5
			pm.radial_segments = 6
			pile.mesh = pm
			pile.position = Vector3(px, -0.5, pz)
			pile.material_override = _w._mat_wood
			pile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(pile)

	var shack: Node3D = _w.HARBOR_FISH_SHED_MODEL.instantiate() as Node3D
	shack.position = Vector3(6.5, 1.15, 0.0)
	shack.rotation.y = PI * 0.5
	root.add_child(shack)

	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = Vector3(-9.5, 3.0, 0.0)
	lamp.light_color = Color(1.0, 0.72, 0.34)
	lamp.light_energy = 2.6
	lamp.omni_range = 18.0
	lamp.shadow_enabled = false
	lamp.set_meta("base_energy", 2.8)
	lamp.add_to_group("dusk_lights")
	root.add_child(lamp)

	for bi: int in range(2):
		var bw: Node3D = _w.BOBBING_BOAT_SCRIPT.new() as Node3D
		bw.position = Vector3(-6.0 + float(bi) * 14.0, -0.45, 5.5 + float(bi) * 2.5)
		bw.rotation.y = 0.35 + float(bi) * 0.9
		root.add_child(bw)
		bw.add_child(_w.FISHING_BOAT_MODEL.instantiate() as Node3D)


func _build_finish_cape_plaza(parent: Node3D, chunk: Dictionary) -> void:
	var curve: Curve3D = chunk["curve"] as Curve3D
	var c_len: float = float(chunk["length_m"])
	var dist: float = maxf(24.0, c_len - 18.0)
	var p: Vector3 = curve.sample_baked(dist)
	var p0: Vector3 = curve.sample_baked(maxf(0.0, dist - 4.0))
	var fwd: Vector3 = Vector3(p.x - p0.x, 0.0, p.z - p0.z)
	if fwd.length_squared() < 0.0001:
		fwd = Vector3(0.0, 0.0, -1.0)
	fwd = fwd.normalized()
	var yaw: float = atan2(-fwd.x, -fwd.z)

	_w._finish_pos = p
	_w._has_finish_pos = true

	var f_root: Node3D = Node3D.new()
	f_root.name = "NorthCapeFinishPlaza"
	f_root.add_to_group("gt_finish_landmark")
	f_root.add_to_group("gt_hero_vistas")
	f_root.position = Vector3(p.x, p.y + 0.05, p.z)
	f_root.rotation.y = yaw
	parent.add_child(f_root)

	# 1. Cobble/flagstone cliffside turnaround plaza (26m x 30m) + deep plinth + collision
	var cobble_mat: ShaderMaterial = ShaderMaterial.new()
	cobble_mat.shader = _w.ARCH_SHADER
	cobble_mat.set_shader_parameter("mat_style", 3)
	cobble_mat.set_shader_parameter("base_color", Color(0.74, 0.70, 0.62))
	cobble_mat.set_shader_parameter("alt_color", Color(0.54, 0.50, 0.43))
	cobble_mat.set_shader_parameter("ao_strength", 0.0)
	cobble_mat.set_shader_parameter("rough_base", 0.92)

	var plinth_mat: ShaderMaterial = ShaderMaterial.new()
	plinth_mat.shader = _w.ARCH_SHADER
	plinth_mat.set_shader_parameter("mat_style", 2)
	plinth_mat.set_shader_parameter("base_color", Color(0.56, 0.54, 0.50))
	plinth_mat.set_shader_parameter("alt_color", Color(0.38, 0.36, 0.34))
	plinth_mat.set_shader_parameter("ao_strength", 0.25)
	plinth_mat.set_shader_parameter("rough_base", 0.95)

	var pad_body: StaticBody3D = StaticBody3D.new()
	pad_body.collision_layer = 1
	pad_body.add_to_group("surface_dirt")
	f_root.add_child(pad_body)
	var pad_mi: MeshInstance3D = MeshInstance3D.new()
	var pad_bm: BoxMesh = BoxMesh.new()
	pad_bm.size = Vector3(26.0, 0.34, 30.0)
	pad_mi.mesh = pad_bm
	pad_mi.position = Vector3(0.0, -0.17, 0.0)
	pad_mi.material_override = cobble_mat
	pad_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pad_body.add_child(pad_mi)
	var plinth_mi: MeshInstance3D = MeshInstance3D.new()
	var plinth_bm: BoxMesh = BoxMesh.new()
	plinth_bm.size = Vector3(25.6, 8.0, 29.6)
	plinth_mi.mesh = plinth_bm
	plinth_mi.position = Vector3(0.0, -4.34, 0.0)
	plinth_mi.material_override = plinth_mat
	plinth_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pad_body.add_child(plinth_mi)
	var pad_col: CollisionShape3D = CollisionShape3D.new()
	var pad_bs: BoxShape3D = BoxShape3D.new()
	pad_bs.size = Vector3(26.0, 0.36, 30.0)
	pad_col.shape = pad_bs
	pad_col.position = Vector3(0.0, -0.17, 0.0)
	pad_body.add_child(pad_col)

	# 2. Timber FINISH ARCH spanning the highway entrance (local +Z side)
	var arch_z: float = 12.2
	for px: float in [-5.5, 5.5]:
		var post: MeshInstance3D = MeshInstance3D.new()
		var pbm: BoxMesh = BoxMesh.new()
		pbm.size = Vector3(0.46, 5.6, 0.46)
		post.mesh = pbm
		post.position = Vector3(px, 2.8, arch_z)
		post.material_override = _w._mat_wood
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f_root.add_child(post)
	var beam: MeshInstance3D = MeshInstance3D.new()
	var bbm: BoxMesh = BoxMesh.new()
	bbm.size = Vector3(12.2, 0.72, 0.56)
	beam.mesh = bbm
	beam.position = Vector3(0.0, 5.65, arch_z)
	beam.material_override = _w._mat_wood
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f_root.add_child(beam)

	var banner_mat: StandardMaterial3D = StandardMaterial3D.new()
	banner_mat.albedo_color = Color(0.76, 0.20, 0.14)
	banner_mat.roughness = 0.76
	var banner: MeshInstance3D = MeshInstance3D.new()
	var bn_bm: BoxMesh = BoxMesh.new()
	bn_bm.size = Vector3(10.8, 1.45, 0.22)
	banner.mesh = bn_bm
	banner.position = Vector3(0.0, 5.62, arch_z + 0.30)
	banner.material_override = banner_mat
	banner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f_root.add_child(banner)

	var fin_name_lbl: String = str(_w.peninsula.get_expedition_def().get("finish_name", "North Cape Lighthouse")).to_upper()
	var total_disp_km: float = float(_w.peninsula.get_finish_chunk_index()) * (GrandTourRules.CHUNK_LEN_BASE / 1000.0) * _w.peninsula.get_display_scale()
	var banner_txt: String = "%s\nGRAND TOUR FINISH — %.0f KM" % [fin_name_lbl, total_disp_km]
	for side_z: float in [0.44, -0.44]:
		var lbl: Label3D = Label3D.new()
		lbl.text = banner_txt
		lbl.font_size = 76
		lbl.pixel_size = 0.0074
		lbl.outline_size = 14
		lbl.position = Vector3(0.0, 5.62, arch_z + side_z)
		if side_z < 0.0:
			lbl.rotation.y = PI
		lbl.modulate = Color(1.0, 0.92, 0.58)
		f_root.add_child(lbl)

	# Warm festoon bulbs along finish arch
	var bulb_mat: StandardMaterial3D = StandardMaterial3D.new()
	bulb_mat.albedo_color = Color(1.0, 0.90, 0.52)
	bulb_mat.emission_enabled = true
	bulb_mat.emission = Color(1.0, 0.78, 0.34)
	bulb_mat.emission_energy_multiplier = 3.2
	for bi: int in range(7):
		var bx: float = lerpf(-4.2, 4.2, float(bi) / 6.0)
		var b_mi: MeshInstance3D = MeshInstance3D.new()
		var b_sm: SphereMesh = SphereMesh.new()
		b_sm.radius = 0.14
		b_sm.height = 0.28
		b_sm.radial_segments = 6
		b_sm.rings = 3
		b_mi.mesh = b_sm
		b_mi.position = Vector3(bx, 5.05, arch_z + 0.20)
		b_mi.material_override = bulb_mat
		b_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f_root.add_child(b_mi)
	var arch_light: OmniLight3D = OmniLight3D.new()
	arch_light.position = Vector3(0.0, 4.6, arch_z + 1.2)
	arch_light.light_color = Color(1.0, 0.78, 0.38)
	arch_light.light_energy = 3.4
	arch_light.omni_range = 24.0
	arch_light.shadow_enabled = false
	arch_light.set_meta("base_energy", 3.4)
	arch_light.add_to_group("dusk_lights")
	f_root.add_child(arch_light)

	# 3. Iconic 1.25x North Cape Lighthouse overlooking the northern sea
	var lh_holder: Node3D = Node3D.new()
	lh_holder.position = Vector3(-9.2, 0.0, -9.8)
	lh_holder.scale = Vector3(1.25, 1.25, 1.25)
	f_root.add_child(lh_holder)
	var tower: Node3D = _w.LIGHTHOUSE_TOWER_MODEL.instantiate() as Node3D
	lh_holder.add_child(tower)
	var beacon: Node3D = _w.LIGHTHOUSE_BEACON_SCRIPT.new() as Node3D
	beacon.position = Vector3(0.0, 12.2, 0.0)
	lh_holder.add_child(beacon)
	var lh_bulb: MeshInstance3D = MeshInstance3D.new()
	var lh_sm: SphereMesh = SphereMesh.new()
	lh_sm.radius = 0.70
	lh_sm.height = 1.4
	lh_bulb.mesh = lh_sm
	lh_bulb.material_override = bulb_mat
	lh_bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beacon.add_child(lh_bulb)

	# 4. Timber end-of-road balustrade overlooking the horizon (-Z edge) + 2 scenic benches + campfire
	var rail_top: MeshInstance3D = MeshInstance3D.new()
	var rt_bm: BoxMesh = BoxMesh.new()
	rt_bm.size = Vector3(24.0, 0.22, 0.24)
	rail_top.mesh = rt_bm
	rail_top.position = Vector3(0.0, 1.02, -14.2)
	rail_top.material_override = _w._mat_wood
	rail_top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f_root.add_child(rail_top)
	for rx_i: int in range(7):
		var rx: float = lerpf(-11.5, 11.5, float(rx_i) / 6.0)
		var rp: MeshInstance3D = MeshInstance3D.new()
		var rp_bm: BoxMesh = BoxMesh.new()
		rp_bm.size = Vector3(0.24, 1.05, 0.24)
		rp.mesh = rp_bm
		rp.position = Vector3(rx, 0.52, -14.2)
		rp.material_override = _w._mat_wood
		rp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f_root.add_child(rp)

	for b_off_x: float in [-4.5, 4.5]:
		var bench: StaticBody3D = _w.SCENIC_BENCH_SCRIPT.new() as StaticBody3D
		bench.position = Vector3(b_off_x, 0.0, -11.8)
		bench.rotation.y = 0.0
		f_root.add_child(bench)
		var seat: MeshInstance3D = MeshInstance3D.new()
		var sbm: BoxMesh = BoxMesh.new()
		sbm.size = Vector3(1.8, 0.14, 0.56)
		seat.mesh = sbm
		seat.position = Vector3(0.0, 0.46, 0.0)
		seat.material_override = _w._mat_wood
		seat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bench.add_child(seat)
		var back: MeshInstance3D = MeshInstance3D.new()
		var bk_bm: BoxMesh = BoxMesh.new()
		bk_bm.size = Vector3(1.8, 0.46, 0.10)
		back.mesh = bk_bm
		back.position = Vector3(0.0, 0.78, 0.24)
		back.material_override = _w._mat_wood
		back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bench.add_child(back)
		var bcol: CollisionShape3D = CollisionShape3D.new()
		var bbs: BoxShape3D = BoxShape3D.new()
		bbs.size = Vector3(1.9, 1.0, 0.7)
		bcol.shape = bbs
		bcol.position = Vector3(0.0, 0.5, 0.0)
		bench.add_child(bcol)

	# Warm celebratory stone fire ring + ember logs on the east terrace edge
	var fire_pos: Vector3 = Vector3(8.2, 0.0, -9.2)
	var ring_mi: MeshInstance3D = MeshInstance3D.new()
	var r_cm: CylinderMesh = CylinderMesh.new()
	r_cm.top_radius = 1.05
	r_cm.bottom_radius = 1.18
	r_cm.height = 0.36
	r_cm.radial_segments = 8
	ring_mi.mesh = r_cm
	ring_mi.position = fire_pos + Vector3(0.0, 0.18, 0.0)
	ring_mi.material_override = plinth_mat
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f_root.add_child(ring_mi)
	var ember_mat: StandardMaterial3D = StandardMaterial3D.new()
	ember_mat.albedo_color = Color(0.95, 0.38, 0.08)
	ember_mat.emission_enabled = true
	ember_mat.emission = Color(1.0, 0.42, 0.10)
	ember_mat.emission_energy_multiplier = 3.8
	var ember_mi: MeshInstance3D = MeshInstance3D.new()
	var em_cm: CylinderMesh = CylinderMesh.new()
	em_cm.top_radius = 0.62
	em_cm.bottom_radius = 0.72
	em_cm.height = 0.20
	em_cm.radial_segments = 8
	ember_mi.mesh = em_cm
	ember_mi.position = fire_pos + Vector3(0.0, 0.30, 0.0)
	ember_mi.material_override = ember_mat
	ember_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f_root.add_child(ember_mi)
	for li: int in range(3):
		var log_mi: MeshInstance3D = MeshInstance3D.new()
		var lg_bm: BoxMesh = BoxMesh.new()
		lg_bm.size = Vector3(1.15, 0.18, 0.20)
		log_mi.mesh = lg_bm
		log_mi.position = fire_pos + Vector3(0.0, 0.40, 0.0)
		log_mi.rotation = Vector3(0.0, float(li) * 1.05, 0.22)
		log_mi.material_override = _w._mat_wood
		log_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f_root.add_child(log_mi)
	var fire_light: OmniLight3D = OmniLight3D.new()
	fire_light.position = fire_pos + Vector3(0.0, 1.2, 0.0)
	fire_light.light_color = Color(1.0, 0.56, 0.22)
	fire_light.light_energy = 3.2
	fire_light.omni_range = 16.0
	fire_light.shadow_enabled = false
	fire_light.set_meta("base_energy", 3.2)
	fire_light.add_to_group("dusk_lights")
	f_root.add_child(fire_light)


func _build_headland_lighthouse(parent: Node3D, chunk: Dictionary) -> void:
	var hl_pos: Vector3 = chunk.get("headland_pos", Vector3.ZERO) as Vector3
	if hl_pos == Vector3.ZERO:
		return
	var lh_root: Node3D = Node3D.new()
	lh_root.name = "HeadlandLighthouse"
	lh_root.add_to_group("gt_headland_lighthouses")
	lh_root.add_to_group("gt_hero_vistas")
	var sample_hl: Dictionary = _w.peninsula.sample_world_terrain(hl_pos.x, hl_pos.z)
	lh_root.position = Vector3(hl_pos.x, float(sample_hl["y"]) - 0.4, hl_pos.z)
	parent.add_child(lh_root)

	var tower: Node3D = _w.LIGHTHOUSE_TOWER_MODEL.instantiate() as Node3D
	lh_root.add_child(tower)

	var beacon: Node3D = _w.LIGHTHOUSE_BEACON_SCRIPT.new() as Node3D
	beacon.position = Vector3(0.0, 12.2, 0.0)
	lh_root.add_child(beacon)
	var bulb: MeshInstance3D = MeshInstance3D.new()
	var bsm: SphereMesh = SphereMesh.new()
	bsm.radius = 0.65
	bsm.height = 1.3
	bulb.mesh = bsm
	var bmat: StandardMaterial3D = StandardMaterial3D.new()
	bmat.albedo_color = Color(1.0, 0.90, 0.56)
	bmat.emission_enabled = true
	bmat.emission = Color(1.0, 0.84, 0.42)
	bmat.emission_energy_multiplier = 4.0
	bulb.material_override = bmat
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beacon.add_child(bulb)
	var spot: SpotLight3D = SpotLight3D.new()
	spot.light_color = Color(1.0, 0.82, 0.46)
	spot.light_energy = 8.0
	spot.spot_range = 120.0
	spot.spot_angle = 22.0
	spot.shadow_enabled = false
	beacon.add_child(spot)

	var cottage: Node3D = _w.STONE_COTTAGE_MODEL.instantiate() as Node3D
	cottage.position = Vector3(6.8, -0.2, 3.2)
	cottage.rotation.y = 0.65
	lh_root.add_child(cottage)

	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = Vector3(6.8, 2.8, 0.2)
	lamp.light_color = Color(1.0, 0.66, 0.28)
	lamp.light_energy = 2.6
	lamp.omni_range = 18.0
	lamp.shadow_enabled = false
	lamp.set_meta("base_energy", 2.8)
	lamp.add_to_group("dusk_lights")
	lh_root.add_child(lamp)

	# 2 bobbing fishing boats resting inside the adjacent crescent cove (on water_side!)
	var wside: float = float(chunk.get("water_side", -1.0))
	var cv_pos: Vector3 = chunk.get("cove_pos", hl_pos + Vector3(0.0, 0.0, 42.0)) as Vector3
	for bi: int in range(2):
		var boat_wrap: Node3D = _w.BOBBING_BOAT_SCRIPT.new() as Node3D
		boat_wrap.position = Vector3(cv_pos.x + wside * (14.0 + float(bi) * 18.0), GrandTourRules.OCEAN_Y + 0.05, cv_pos.z + (float(bi) - 0.5) * 22.0)
		boat_wrap.rotation.y = 0.4 + float(bi) * 1.1
		parent.add_child(boat_wrap)
		var bm: Node3D = _w.FISHING_BOAT_MODEL.instantiate() as Node3D
		boat_wrap.add_child(bm)


func _build_start_departure_tunnel(parent: Node3D, chunk: Dictionary) -> void:
	var curve: Curve3D = chunk["curve"] as Curve3D
	if curve == null:
		return
	var c_len: float = curve.get_baked_length()
	var p0: Vector3 = curve.sample_baked(0.0)
	var p1: Vector3 = curve.sample_baked(minf(c_len, 12.0))
	var fwd: Vector3 = Vector3(p1.x - p0.x, 0.0, p1.z - p0.z)
	if fwd.length_squared() < 0.0001:
		fwd = Vector3(0.0, 0.0, -1.0)
	fwd = fwd.normalized()
	var back: Vector3 = -fwd
	var right: Vector3 = fwd.cross(Vector3.UP).normalized()
	var half_w: float = float(chunk.get("half_w", 4.3))
	var biome: String = str(chunk.get("biome", "aegean_coast"))
	var road_style: String = str(chunk.get("road_style", ""))

	var tun_root: Node3D = Node3D.new()
	tun_root.name = "StartDepartureTunnel"
	var tun_xf: Transform3D = Transform3D(Basis(right, Vector3.UP, back), p0)
	tun_root.transform = tun_xf
	parent.add_child(tun_root)

	var clear_hw: float = half_w + 1.35
	var wall_h: float = 3.55
	var arch_h: float = 2.25
	var crown_y: float = wall_h + arch_h
	var portal_z: float = 16.0
	var shaft_end_z: float = 72.0
	var arch_segs: int = 10

	# 1) Seamless Asphalt Road, Stripes, Shoulders & Physics Slab (z = -0.5 .. 72.0)
	var road_st: SurfaceTool = SurfaceTool.new()
	road_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stripe_st: SurfaceTool = SurfaceTool.new()
	stripe_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edge_st: SurfaceTool = SurfaceTool.new()
	edge_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sh_st: SurfaceTool = SurfaceTool.new()
	sh_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var r_segs: int = 8
	for ri: int in range(r_segs):
		var z0: float = lerpf(-0.5, shaft_end_z, float(ri) / float(r_segs))
		var z1: float = lerpf(-0.5, shaft_end_z, float(ri + 1) / float(r_segs))
		var v0: float = float(ri) / float(r_segs)
		var v1: float = float(ri + 1) / float(r_segs)
		# Winding matches CW-from-+Y (normals point UP)
		_w._add_quad_uv(road_st, Vector3(-half_w, 0.0, z1), Vector3(half_w, 0.0, z1), Vector3(half_w, 0.0, z0), Vector3(-half_w, 0.0, z0), Vector2(0.0, v1), Vector2(1.0, v1), Vector2(1.0, v0), Vector2(0.0, v0))
		_w._add_quad_uv(sh_st, Vector3(-half_w - 3.4, -0.02, z1), Vector3(-half_w, 0.0, z1), Vector3(-half_w, 0.0, z0), Vector3(-half_w - 3.4, -0.02, z0), Vector2(1.0, v1), Vector2(0.0, v1), Vector2(0.0, v0), Vector2(1.0, v0))
		_w._add_quad_uv(sh_st, Vector3(half_w, 0.0, z1), Vector3(half_w + 3.4, -0.02, z1), Vector3(half_w + 3.4, -0.02, z0), Vector3(half_w, 0.0, z0), Vector2(0.0, v1), Vector2(1.0, v1), Vector2(1.0, v0), Vector2(0.0, v0))
		if road_style == "forest_wet_highway":
			for off_s: float in [-0.22, 0.22]:
				_w._add_quad(stripe_st, Vector3(off_s - 0.08, 0.03, z1), Vector3(off_s + 0.08, 0.03, z1), Vector3(off_s + 0.08, 0.03, z0), Vector3(off_s - 0.08, 0.03, z0))
		elif road_style != "aegean_sunbleached":
			if ri % 2 == 0:
				_w._add_quad(stripe_st, Vector3(-0.13, 0.03, z1), Vector3(0.13, 0.03, z1), Vector3(0.13, 0.03, z0), Vector3(-0.13, 0.03, z0))
		_w._add_quad(edge_st, Vector3(-half_w + 0.16, 0.03, z1), Vector3(-half_w + 0.34, 0.03, z1), Vector3(-half_w + 0.34, 0.03, z0), Vector3(-half_w + 0.16, 0.03, z0))
		_w._add_quad(edge_st, Vector3(half_w - 0.34, 0.03, z1), Vector3(half_w - 0.16, 0.03, z1), Vector3(half_w - 0.16, 0.03, z0), Vector3(half_w - 0.34, 0.03, z0))

	road_st.generate_normals()
	var road_mat: Material = _w._road_mats.get(road_style, _w._mat_asphalt) as Material
	if road_mat == null:
		road_mat = _w._mat_asphalt
	_w._add_mesh_body(tun_root, "TunnelRoadVisual", road_st.commit(), road_mat, false, "")
	sh_st.generate_normals()
	var sh_mat: Material = _w._shoulder_mats.get(road_style, _w._mat_dirt) as Material
	if sh_mat == null:
		sh_mat = _w._mat_dirt
	_w._add_mesh_body(tun_root, "TunnelShoulderVisual", sh_st.commit(), sh_mat, false, "")
	stripe_st.generate_normals()
	_w._add_mesh_body(tun_root, "TunnelStripeVisual", stripe_st.commit(), _w._mat_stripe, false, "")
	edge_st.generate_normals()
	_w._add_mesh_body(tun_root, "TunnelEdgeVisual", edge_st.commit(), _w._mat_edge_white, false, "")

	var road_sb: StaticBody3D = StaticBody3D.new()
	road_sb.name = "TunnelRoadCollision"
	road_sb.collision_layer = 1
	road_sb.collision_mask = 0
	road_sb.add_to_group("surface_asphalt")
	tun_root.add_child(road_sb)
	var road_cs: CollisionShape3D = CollisionShape3D.new()
	var road_box: BoxShape3D = BoxShape3D.new()
	road_box.size = Vector3(half_w * 2.0 + 4.0, 0.4, 74.0)
	road_cs.shape = road_box
	road_cs.position = Vector3(0.0, -0.20, 35.5)
	road_sb.add_child(road_cs)

	# 2) Shared Materials for Retro 90s Concrete Tunnel Portal
	var mat_conc: StandardMaterial3D = StandardMaterial3D.new()
	mat_conc.albedo_color = Color(0.56, 0.54, 0.50)
	mat_conc.roughness = 0.90
	mat_conc.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mat_conc_trim: StandardMaterial3D = StandardMaterial3D.new()
	mat_conc_trim.albedo_color = Color(0.46, 0.44, 0.40)
	mat_conc_trim.roughness = 0.92
	var mat_dark_tube: StandardMaterial3D = StandardMaterial3D.new()
	mat_dark_tube.albedo_color = Color(0.14, 0.14, 0.15)
	mat_dark_tube.roughness = 0.94
	mat_dark_tube.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mat_curb: StandardMaterial3D = StandardMaterial3D.new()
	mat_curb.albedo_color = Color(0.62, 0.60, 0.56)
	mat_curb.roughness = 0.88
	var mat_black_end: StandardMaterial3D = StandardMaterial3D.new()
	mat_black_end.albedo_color = Color(0.008, 0.008, 0.012)
	mat_black_end.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mat_sign_green: StandardMaterial3D = StandardMaterial3D.new()
	mat_sign_green.albedo_color = Color(0.10, 0.30, 0.20)
	mat_sign_green.roughness = 0.55
	var mat_sign_cream: StandardMaterial3D = StandardMaterial3D.new()
	mat_sign_cream.albedo_color = Color(0.92, 0.89, 0.80)
	mat_sign_cream.roughness = 0.68
	var mat_sign_yellow: StandardMaterial3D = StandardMaterial3D.new()
	mat_sign_yellow.albedo_color = Color(0.92, 0.72, 0.18)
	mat_sign_yellow.roughness = 0.58
	var mat_chev_red: StandardMaterial3D = StandardMaterial3D.new()
	mat_chev_red.albedo_color = Color(0.80, 0.18, 0.14)
	mat_chev_red.roughness = 0.55
	var mat_lamp_glow: StandardMaterial3D = StandardMaterial3D.new()
	mat_lamp_glow.albedo_color = Color(1.0, 0.78, 0.42)
	mat_lamp_glow.emission_enabled = true
	mat_lamp_glow.emission = Color(1.0, 0.68, 0.26)
	mat_lamp_glow.emission_energy_multiplier = 2.4

	# 3) Concrete Headwall Facade (z = 15.2 .. 17.6, top y = 8.4)
	var facade_top: float = 8.4
	var pillar_w: float = 2.6
	var facade_hw: float = clear_hw + pillar_w
	for side_s: float in [-1.0, 1.0]:
		var pil: MeshInstance3D = MeshInstance3D.new()
		var pbm: BoxMesh = BoxMesh.new()
		pbm.size = Vector3(pillar_w, facade_top, 2.4)
		pil.mesh = pbm
		pil.position = Vector3(side_s * (clear_hw + pillar_w * 0.5), facade_top * 0.5, portal_z + 0.4)
		pil.material_override = mat_conc
		pil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tun_root.add_child(pil)

	# Spandrel arch wall following exact elliptical arch curve up to facade_top
	var arch_pts: Array[Vector2] = []
	for ai: int in range(arch_segs + 1):
		var ang: float = PI * float(ai) / float(arch_segs)
		arch_pts.append(Vector2(-cos(ang) * clear_hw, wall_h + sin(ang) * arch_h))

	var spandrel_st: SurfaceTool = SurfaceTool.new()
	spandrel_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z_f: float = portal_z - 0.8
	var z_b: float = portal_z + 1.6
	for ai: int in range(arch_segs):
		var p_a: Vector2 = arch_pts[ai]
		var p_b: Vector2 = arch_pts[ai + 1]
		# Front face (-Z)
		_w._add_quad(spandrel_st, Vector3(p_a.x, p_a.y, z_f), Vector3(p_b.x, p_b.y, z_f), Vector3(p_b.x, facade_top, z_f), Vector3(p_a.x, facade_top, z_f))
		# Top cap (+Y)
		_w._add_quad(spandrel_st, Vector3(p_a.x, facade_top, z_f), Vector3(p_b.x, facade_top, z_f), Vector3(p_b.x, facade_top, z_b), Vector3(p_a.x, facade_top, z_b))
		# Inner arch soffit
		_w._add_quad(spandrel_st, Vector3(p_a.x, p_a.y, z_b), Vector3(p_b.x, p_b.y, z_b), Vector3(p_b.x, p_b.y, z_f), Vector3(p_a.x, p_a.y, z_f))
	spandrel_st.generate_normals()
	_w._add_mesh_body(tun_root, "TunnelHeadwallArch", spandrel_st.commit(), mat_conc, false, "")

	# Bevelled cornice brow beam
	var brow: MeshInstance3D = MeshInstance3D.new()
	var bbm: BoxMesh = BoxMesh.new()
	bbm.size = Vector3(facade_hw * 2.0 + 0.8, 0.55, 2.95)
	brow.mesh = bbm
	brow.position = Vector3(0.0, facade_top + 0.15, portal_z + 0.35)
	brow.material_override = mat_conc_trim
	brow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tun_root.add_child(brow)

	# 4) Compact concrete wing buttresses tucked into flanking mountain shoulders
	for side_s: float in [-1.0, 1.0]:
		var wing_st: SurfaceTool = SurfaceTool.new()
		wing_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var wi0: Vector3 = Vector3(side_s * (clear_hw + 2.2), -1.2, portal_z - 0.1)
		var wi1: Vector3 = Vector3(side_s * (clear_hw + 9.2), -1.2, 10.6)
		var wt0: Vector3 = Vector3(wi0.x, 6.4, wi0.z)
		var wt1: Vector3 = Vector3(wi1.x, 1.4, wi1.z)
		var thick: Vector3 = Vector3(0.0, 0.0, 2.2)
		_w._add_quad(wing_st, wi0, wi1, wt1, wt0)
		_w._add_quad(wing_st, wi1 + thick, wi0 + thick, wt0 + thick, wt1 + thick)
		_w._add_quad(wing_st, wt0, wt1, wt1 + thick, wt0 + thick)
		_w._add_quad(wing_st, wi1, wi1 + thick, wt1 + thick, wt1)
		wing_st.generate_normals()
		var w_mat: StandardMaterial3D = mat_conc.duplicate() as StandardMaterial3D
		w_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_w._add_mesh_body(tun_root, "TunnelWingWall_%s" % ("R" if side_s > 0.0 else "L"), wing_st.commit(), w_mat, false, "")

	# 5) Retro 90s Highway Signage (facing -Z toward Cove Departure Station)
	var sign_border: MeshInstance3D = MeshInstance3D.new()
	var sbb: BoxMesh = BoxMesh.new()
	sbb.size = Vector3(5.82, 1.32, 0.08)
	sign_border.mesh = sbb
	sign_border.position = Vector3(0.0, 7.05, 15.10)
	sign_border.material_override = mat_sign_cream
	sign_border.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tun_root.add_child(sign_border)

	var sign_bg: MeshInstance3D = MeshInstance3D.new()
	var sbg: BoxMesh = BoxMesh.new()
	sbg.size = Vector3(5.6, 1.12, 0.09)
	sign_bg.mesh = sbg
	sign_bg.position = Vector3(0.0, 7.05, 15.07)
	sign_bg.material_override = mat_sign_green
	sign_bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tun_root.add_child(sign_bg)

	var lbl_main: Label3D = Label3D.new()
	lbl_main.text = "COVE PASS TUNNEL"
	lbl_main.font_size = 56
	lbl_main.pixel_size = 0.0068
	lbl_main.position = Vector3(0.0, 7.18, 15.00)
	lbl_main.rotation.y = PI
	lbl_main.modulate = Color(0.96, 0.94, 0.86)
	lbl_main.outline_size = 4
	lbl_main.outline_modulate = Color(0.04, 0.14, 0.08)
	tun_root.add_child(lbl_main)

	var lbl_sub: Label3D = Label3D.new()
	lbl_sub.text = "THROUGH TRAFFIC ONLY"
	lbl_sub.font_size = 36
	lbl_sub.pixel_size = 0.0062
	lbl_sub.position = Vector3(0.0, 6.72, 15.00)
	lbl_sub.rotation.y = PI
	lbl_sub.modulate = Color(0.96, 0.90, 0.74)
	lbl_sub.outline_size = 3
	lbl_sub.outline_modulate = Color(0.04, 0.14, 0.08)
	tun_root.add_child(lbl_sub)

	# Yellow clearance plaque ("4.8 m")
	var clr_plaque: MeshInstance3D = MeshInstance3D.new()
	var cpm: BoxMesh = BoxMesh.new()
	cpm.size = Vector3(1.18, 0.44, 0.08)
	clr_plaque.mesh = cpm
	clr_plaque.position = Vector3(0.0, 6.08, 15.10)
	clr_plaque.material_override = mat_sign_yellow
	clr_plaque.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tun_root.add_child(clr_plaque)

	var lbl_clr: Label3D = Label3D.new()
	lbl_clr.text = "4.8 m"
	lbl_clr.font_size = 44
	lbl_clr.pixel_size = 0.0056
	lbl_clr.position = Vector3(0.0, 6.08, 15.04)
	lbl_clr.rotation.y = PI
	lbl_clr.modulate = Color(0.10, 0.10, 0.10)
	lbl_clr.outline_size = 0
	tun_root.add_child(lbl_clr)

	# Left/right vertical red-and-white chevron marker strips on inner jambs
	for side_s: float in [-1.0, 1.0]:
		for ci: int in range(6):
			var strip: MeshInstance3D = MeshInstance3D.new()
			var sm: BoxMesh = BoxMesh.new()
			sm.size = Vector3(0.42, 0.56, 0.08)
			strip.mesh = sm
			strip.position = Vector3(side_s * (clear_hw + 0.55), 0.55 + float(ci) * 0.56, 15.12)
			strip.material_override = mat_chev_red if (ci % 2 == 0) else mat_sign_cream
			strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tun_root.add_child(strip)

	# Right-side warning sign post
	var post_mi: MeshInstance3D = MeshInstance3D.new()
	var post_cyl: CylinderMesh = CylinderMesh.new()
	post_cyl.top_radius = 0.055
	post_cyl.bottom_radius = 0.06
	post_cyl.height = 2.6
	post_cyl.radial_segments = 6
	post_mi.mesh = post_cyl
	post_mi.position = Vector3(half_w + 1.85, 1.3, 12.2)
	post_mi.material_override = mat_conc_trim
	post_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tun_root.add_child(post_mi)

	var warn_board: MeshInstance3D = MeshInstance3D.new()
	var wbm: BoxMesh = BoxMesh.new()
	wbm.size = Vector3(1.18, 0.72, 0.06)
	warn_board.mesh = wbm
	warn_board.position = Vector3(half_w + 1.85, 2.35, 12.16)
	warn_board.material_override = mat_chev_red
	warn_board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tun_root.add_child(warn_board)

	var warn_lbl: Label3D = Label3D.new()
	warn_lbl.text = "DO NOT ENTER\nTHROUGH TRAFFIC"
	warn_lbl.font_size = 30
	warn_lbl.pixel_size = 0.0046
	warn_lbl.position = Vector3(half_w + 1.85, 2.35, 12.11)
	warn_lbl.rotation.y = PI
	warn_lbl.modulate = Color(0.98, 0.96, 0.92)
	warn_lbl.outline_size = 2
	warn_lbl.outline_modulate = Color(0.28, 0.04, 0.04)
	tun_root.add_child(warn_lbl)

	# 6) Deep Dark Vaulted Interior Shaft (z = 16.0 .. 72.0)
	var tube_st: SurfaceTool = SurfaceTool.new()
	tube_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side_s: float in [-1.0, 1.0]:
		var wx: float = side_s * clear_hw
		_w._add_quad(tube_st, Vector3(wx, 0.0, portal_z), Vector3(wx, wall_h, portal_z), Vector3(wx, wall_h, shaft_end_z), Vector3(wx, 0.0, shaft_end_z))
	for ai: int in range(arch_segs):
		var pa: Vector2 = arch_pts[ai]
		var pb: Vector2 = arch_pts[ai + 1]
		_w._add_quad(tube_st, Vector3(pa.x, pa.y, portal_z), Vector3(pb.x, pb.y, portal_z), Vector3(pb.x, pb.y, shaft_end_z), Vector3(pa.x, pa.y, shaft_end_z))
	tube_st.generate_normals()
	_w._add_mesh_body(tun_root, "TunnelInteriorVault", tube_st.commit(), mat_dark_tube, false, "")

	# Reflective concrete side curbs
	for side_s: float in [-1.0, 1.0]:
		var curb: MeshInstance3D = MeshInstance3D.new()
		var cbm: BoxMesh = BoxMesh.new()
		cbm.size = Vector3(0.50, 0.24, shaft_end_z - portal_z)
		curb.mesh = cbm
		curb.position = Vector3(side_s * (clear_hw - 0.25), 0.12, (portal_z + shaft_end_z) * 0.5)
		curb.material_override = mat_curb
		curb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tun_root.add_child(curb)

	# Pitch-black unshaded far wall + 2 soft darkness fade curtains so the shaft fades smoothly to black
	# (prevents distant sunlight from illuminating the deep tunnel roadbed behind the mountain!)
	var back_wall: MeshInstance3D = MeshInstance3D.new()
	var bwm: BoxMesh = BoxMesh.new()
	bwm.size = Vector3(clear_hw * 2.4, crown_y + 2.6, 0.8)
	back_wall.mesh = bwm
	back_wall.position = Vector3(0.0, (crown_y + 1.0) * 0.5 - 0.8, 56.0)
	back_wall.material_override = mat_black_end
	back_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tun_root.add_child(back_wall)

	var fade_specs: Array[Array] = [
		[34.0, 0.44],
		[45.0, 0.78]
	]
	for fs: Array in fade_specs:
		var curtain: MeshInstance3D = MeshInstance3D.new()
		var cqm: QuadMesh = QuadMesh.new()
		cqm.size = Vector2(clear_hw * 2.2, crown_y + 1.4)
		curtain.mesh = cqm
		curtain.position = Vector3(0.0, crown_y * 0.5 - 0.2, float(fs[0]))
		curtain.rotation.y = PI
		var cmat: StandardMaterial3D = StandardMaterial3D.new()
		cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		cmat.albedo_color = Color(0.015, 0.015, 0.020, float(fs[1]))
		cmat.render_priority = 1
		curtain.material_override = cmat
		curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tun_root.add_child(curtain)

	# 3 warm sodium-amber ceiling light fixtures + 1 soft entrance OmniLight3D
	for lz: float in [21.0, 32.0, 43.0]:
		var fix: MeshInstance3D = MeshInstance3D.new()
		var fbm: BoxMesh = BoxMesh.new()
		fbm.size = Vector3(0.42, 0.12, 2.2)
		fix.mesh = fbm
		fix.position = Vector3(0.0, crown_y - 0.16, lz)
		fix.material_override = mat_lamp_glow
		fix.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tun_root.add_child(fix)

	var tun_omni: OmniLight3D = OmniLight3D.new()
	tun_omni.name = "TunnelEntranceLight"
	tun_omni.position = Vector3(0.0, 4.9, 22.0)
	tun_omni.light_color = Color(1.0, 0.72, 0.34)
	tun_omni.light_energy = 1.6
	tun_omni.omni_range = 16.0
	tun_omni.shadow_enabled = false
	tun_root.add_child(tun_omni)

	# 7) Massive Sculpted Mountain Ridge sealing off the empty horizon (z = 17.4 .. 135.0, x = -125 .. +125)
	var m_nx: int = 20
	var m_nz: int = 14
	var m_verts: Array = []
	var m_cols: Array = []
	var m_uvs: Array = []
	for iz: int in range(m_nz + 1):
		var uz: float = float(iz) / float(m_nz)
		var base_lz: float = lerpf(17.4, 135.0, uz)
		var v_row: Array[Vector3] = []
		var c_row: Array[Color] = []
		var u_row: Array[Vector2] = []
		for ix: int in range(m_nx + 1):
			var ux: float = float(ix) / float(m_nx)
			var lx: float = lerpf(-125.0, 125.0, ux)
			# Pull front mountain flanks slightly forward to hug the tunnel portal shoulders organically
			var wing_pull: float = smoothstep(clear_hw + 2.0, clear_hw + 16.0, absf(lx)) * (1.0 - smoothstep(0.0, 0.35, uz))
			var lz: float = base_lz - wing_pull * 5.2
			var wp: Vector3 = tun_xf * Vector3(lx, 0.0, lz)
			var ts: Dictionary = _w.peninsula.sample_world_terrain(wp.x, wp.z)
			var base_world_y: float = float(ts["y"]) - p0.y - 1.5
			var ridge_env_z: float = smoothstep(0.0, 0.42, uz) * (1.0 - smoothstep(0.86, 1.0, uz) * 0.25)
			var ridge_env_x: float = 1.0 - smoothstep(42.0, 122.0, absf(lx))
			var fbm_h: float = (
				0.52 + 0.28 * sin(lx * 0.048 + lz * 0.021)
				+ 0.22 * cos(lx * 0.095 - lz * 0.052)
				+ 0.14 * sin(lz * 0.072 + 1.1)
			)
			var ridge_h: float = (34.0 + 24.0 * clampf(fbm_h, 0.0, 1.0)) * ridge_env_z * ridge_env_x
			var ly: float = base_world_y + ridge_h
			# Ensure clean seal over the concrete portal brow without ever dipping inside opening
			var brow_blend: float = 1.0 - smoothstep(clear_hw + 2.0, clear_hw + 14.0, absf(lx))
			var front_seal: float = 1.0 - smoothstep(17.4, 34.0, lz)
			if brow_blend > 0.001 and front_seal > 0.001:
				var min_seal_y: float = 7.8 + (lz - 17.4) * 0.48 + 1.6 * sin(lx * 0.18) * 0.5
				ly = lerpf(ly, maxf(ly, min_seal_y), brow_blend * front_seal)
			if absf(lx) <= clear_hw + 3.0 and lz < 24.0:
				ly = maxf(ly, 8.2)
			# Pin very outer left/right edges cleanly to terrain level
			var edge_drop: float = smoothstep(106.0, 125.0, absf(lx))
			ly = lerpf(ly, base_world_y, edge_drop)
			var bcol: Color = _w._biome_ground_color(biome, wp.y + ly, lx, false, wp.x, wp.z)
			var cmask: float = float(ts.get("coastal_mask", 0.0))
			var arid: float = float(ts.get("aridity", 0.45))
			var elev_n: float = clampf(float(ts.get("elevation", 0.25)) + ly / 120.0, 0.0, 1.0)
			v_row.append(Vector3(lx, ly, lz))
			c_row.append(Color(bcol.r, bcol.g, bcol.b, cmask))
			u_row.append(Vector2(arid, elev_n))
		m_verts.append(v_row)
		m_cols.append(c_row)
		m_uvs.append(u_row)

	var m_norms: Array = []
	for iz: int in range(m_nz + 1):
		var n_row: Array[Vector3] = []
		for ix: int in range(m_nx + 1):
			var ix_l: int = maxi(0, ix - 1)
			var ix_r: int = mini(m_nx, ix + 1)
			var iz_u: int = maxi(0, iz - 1)
			var iz_d: int = mini(m_nz, iz + 1)
			var hl: float = ((m_verts[iz] as Array[Vector3])[ix_l]).y
			var hr: float = ((m_verts[iz] as Array[Vector3])[ix_r]).y
			var hu: float = ((m_verts[iz_u] as Array[Vector3])[ix]).y
			var hd: float = ((m_verts[iz_d] as Array[Vector3])[ix]).y
			var dx_m: float = ((m_verts[iz] as Array[Vector3])[ix_r]).x - ((m_verts[iz] as Array[Vector3])[ix_l]).x
			var dz_m: float = ((m_verts[iz_d] as Array[Vector3])[ix]).z - ((m_verts[iz_u] as Array[Vector3])[ix]).z
			n_row.append(Vector3(hl - hr, maxf(dx_m, 1.0), hu - hd).normalized())
		m_norms.append(n_row)

	var m_st: SurfaceTool = SurfaceTool.new()
	m_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz: int in range(m_nz):
		var r0: Array[Vector3] = m_verts[iz] as Array[Vector3]
		var r1: Array[Vector3] = m_verts[iz + 1] as Array[Vector3]
		var c0: Array[Color] = m_cols[iz] as Array[Color]
		var c1: Array[Color] = m_cols[iz + 1] as Array[Color]
		var u0: Array[Vector2] = m_uvs[iz] as Array[Vector2]
		var u1: Array[Vector2] = m_uvs[iz + 1] as Array[Vector2]
		var n0: Array[Vector3] = m_norms[iz] as Array[Vector3]
		var n1: Array[Vector3] = m_norms[iz + 1] as Array[Vector3]
		for ix: int in range(m_nx):
			_w._add_quad_col_uv_nrm(m_st, r1[ix], r1[ix + 1], r0[ix + 1], r0[ix], c1[ix], c1[ix + 1], c0[ix + 1], c0[ix], u1[ix], u1[ix + 1], u0[ix + 1], u0[ix], n1[ix], n1[ix + 1], n0[ix + 1], n0[ix])
	_w._add_mesh_body(tun_root, "StartTunnelMountain", m_st.commit(), _w._mat_terrain_vcol, false, "")

	# Scatter 18 grounded pine / cypress / umbrella_pine trees across brow & mountain crest
	var tree_keys: Array[String] = ["pine", "cypress", "umbrella_pine"]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 199407
	for ti: int in range(18):
		var pick_k: String = tree_keys[ti % tree_keys.size()]
		var t_mesh: Mesh = _w._prop_mesh_cache.get(pick_k, null) as Mesh
		if t_mesh == null:
			continue
		var ix_t: int = rng.randi_range(2, m_nx - 2)
		var iz_t: int = rng.randi_range(0, 7)
		var tv: Vector3 = (m_verts[iz_t] as Array[Vector3])[ix_t]
		if tv.y < 11.0:
			continue
		var t_mi: MeshInstance3D = MeshInstance3D.new()
		t_mi.mesh = t_mesh
		var ts_sc: float = rng.randf_range(0.95, 1.55)
		t_mi.scale = Vector3.ONE * ts_sc
		t_mi.position = tv + Vector3(0.0, -1.65, 0.0)
		t_mi.rotation.y = rng.randf_range(0.0, TAU)
		t_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tun_root.add_child(t_mi)

	# 8) Player & Player-Vehicle-Only Barrier (z = 18.0; NPC traffic ignores this group!)
	var barrier: StaticBody3D = StaticBody3D.new()
	barrier.name = "StartTunnelPlayerBarrier"
	barrier.add_to_group("traffic_passthrough_barriers")
	barrier.collision_layer = 1
	barrier.collision_mask = 0
	tun_root.add_child(barrier)
	var b_cs: CollisionShape3D = CollisionShape3D.new()
	var b_box: BoxShape3D = BoxShape3D.new()
	b_box.size = Vector3(clear_hw * 2.0 + 4.0, 6.2, 1.4)
	b_cs.shape = b_box
	b_cs.position = Vector3(0.0, 3.35, 18.0) # Bottom at y = 0.25m above road
	barrier.add_child(b_cs)

	var toast_area: Area3D = Area3D.new()
	toast_area.name = "StartTunnelWarningArea"
	toast_area.collision_layer = 0
	toast_area.collision_mask = 6 # Player (2) + Vehicle (4)
	var ta_cs: CollisionShape3D = CollisionShape3D.new()
	var ta_box: BoxShape3D = BoxShape3D.new()
	ta_box.size = Vector3(clear_hw * 2.0 + 2.0, 4.4, 3.2)
	ta_cs.shape = ta_box
	ta_cs.position = Vector3(0.0, 2.2, 15.6)
	toast_area.add_child(ta_cs)
	toast_area.body_entered.connect(_w._on_start_tunnel_barrier_entered)
	tun_root.add_child(toast_area)
