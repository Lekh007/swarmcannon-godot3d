class_name SwarmRenderer3D
extends Node3D

const SCALE: float = 0.05
const HALF_W: float = SwarmEngine.WORLD_WIDTH * 0.5
const HALF_H: float = SwarmEngine.WORLD_HEIGHT * 0.5

const QUALITY_LOW: int = 0
const QUALITY_MED: int = 1
const QUALITY_HIGH: int = 2
const QUALITY_NAMES: Array[String] = ["Low", "Med", "High"]

const MAX_STRUCT_BOXES: int = 128
const MAX_GATE_PANELS: int = 16
const MAX_PRISMS: int = 16
const MAX_CHAMPIONS: int = 64
const MAX_GATE_LABELS: int = 6

const CAM_BASE_POS: Vector3 = Vector3(0.0, 34.5, 41.0)
const CAM_LOOK_TARGET: Vector3 = Vector3(0.0, 0.0, -2.2)

const BIOMES: Array[Dictionary] = [
	{
		"name": "Cobalt Courtyard",
		"sky": Color(0.043, 0.082, 0.149),
		"deck_a": Color(0.086, 0.141, 0.224),
		"deck_b": Color(0.114, 0.180, 0.282),
		"accent": Color(0.220, 0.741, 0.973),
		"rail": Color(0.200, 0.255, 0.333),
		"sun": Color(0.88, 0.95, 1.0),
	},
	{
		"name": "Clockwork Foundry",
		"sky": Color(0.102, 0.071, 0.043),
		"deck_a": Color(0.149, 0.110, 0.082),
		"deck_b": Color(0.196, 0.145, 0.106),
		"accent": Color(0.961, 0.620, 0.043),
		"rail": Color(0.341, 0.259, 0.180),
		"sun": Color(1.0, 0.93, 0.84),
	},
	{
		"name": "Prism Canyon",
		"sky": Color(0.031, 0.102, 0.133),
		"deck_a": Color(0.063, 0.149, 0.188),
		"deck_b": Color(0.086, 0.200, 0.251),
		"accent": Color(0.133, 0.827, 0.933),
		"rail": Color(0.118, 0.294, 0.361),
		"sun": Color(0.82, 0.98, 1.0),
	},
	{
		"name": "Molten Bastion",
		"sky": Color(0.114, 0.047, 0.039),
		"deck_a": Color(0.157, 0.082, 0.075),
		"deck_b": Color(0.212, 0.106, 0.090),
		"accent": Color(0.976, 0.451, 0.086),
		"rail": Color(0.294, 0.133, 0.110),
		"sun": Color(1.0, 0.86, 0.72),
	},
	{
		"name": "Aether Citadel",
		"sky": Color(0.071, 0.051, 0.149),
		"deck_a": Color(0.106, 0.082, 0.216),
		"deck_b": Color(0.149, 0.114, 0.294),
		"accent": Color(0.655, 0.545, 0.980),
		"rail": Color(0.231, 0.184, 0.431),
		"sun": Color(0.93, 0.91, 1.0),
	},
]

var quality_preset: int = QUALITY_MED
var current_biome: int = -1

var camera: Camera3D
var world_env: WorldEnvironment
var env_res: Environment
var sun_light: DirectionalLight3D
var fill_light: DirectionalLight3D

var deck_mesh_inst: MeshInstance3D
var deck_mat: StandardMaterial3D

var struct_mmi: MultiMeshInstance3D
var struct_mm: MultiMesh
var struct_mat: StandardMaterial3D

var player_mmi: MultiMeshInstance3D
var player_mm: MultiMesh
var player_mat: StandardMaterial3D

var enemy_mmi: MultiMeshInstance3D
var enemy_mm: MultiMesh
var enemy_mat: StandardMaterial3D

var champ_mmi: MultiMeshInstance3D
var champ_mm: MultiMesh
var champ_mat: StandardMaterial3D

var particle_mmi: MultiMeshInstance3D
var particle_mm: MultiMesh
var particle_mat: StandardMaterial3D

var gate_panel_mmi: MultiMeshInstance3D
var gate_panel_mm: MultiMesh
var gate_panel_mat: StandardMaterial3D

var prism_mmi: MultiMeshInstance3D
var prism_mm: MultiMesh
var prism_mat: StandardMaterial3D

var gate_labels: Array[Label3D] = []
var static_struct_count: int = 0
var _struct_cursor: int = 0


func _ready() -> void:
	_setup_camera_and_lights()
	_setup_deck()
	_setup_multimeshes()
	_setup_gate_labels()
	apply_biome(0)
	set_quality_preset(QUALITY_MED)


static func to_3d_x(ex: float) -> float:
	return (ex - HALF_W) * SCALE


static func to_3d_z(ey: float) -> float:
	return (ey - HALF_H) * SCALE


func _setup_camera_and_lights() -> void:
	camera = Camera3D.new()
	camera.name = "ArenaCamera"
	camera.fov = 38.0
	camera.near = 1.0
	camera.far = 140.0
	add_child(camera)
	camera.position = CAM_BASE_POS
	camera.look_at(CAM_LOOK_TARGET, Vector3.UP)

	env_res = Environment.new()
	env_res.background_mode = Environment.BG_COLOR
	env_res.background_color = Color(0.043, 0.082, 0.149)
	env_res.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env_res.ambient_light_color = Color(0.55, 0.68, 0.85)
	env_res.ambient_light_energy = 0.72
	env_res.fog_enabled = true
	env_res.fog_light_color = Color(0.043, 0.082, 0.149)
	env_res.fog_density = 0.008

	world_env = WorldEnvironment.new()
	world_env.name = "ArenaEnvironment"
	world_env.environment = env_res
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.name = "SunLight"
	sun_light.rotation_degrees = Vector3(-54.0, -28.0, 0.0)
	sun_light.light_energy = 1.35
	sun_light.shadow_enabled = true
	sun_light.shadow_bias = 0.06
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun_light.directional_shadow_max_distance = 68.0
	add_child(sun_light)

	fill_light = DirectionalLight3D.new()
	fill_light.name = "FillLight"
	fill_light.rotation_degrees = Vector3(-35.0, 145.0, 0.0)
	fill_light.light_energy = 0.42
	fill_light.light_color = Color(0.65, 0.82, 1.0)
	fill_light.shadow_enabled = false
	add_child(fill_light)


func _setup_deck() -> void:
	deck_mesh_inst = MeshInstance3D.new()
	deck_mesh_inst.name = "ArenaDeck"
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(21.4, 36.8)
	deck_mesh_inst.mesh = plane
	deck_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	deck_mat = StandardMaterial3D.new()
	deck_mat.roughness = 0.86
	deck_mat.metallic = 0.08
	deck_mesh_inst.material_override = deck_mat
	add_child(deck_mesh_inst)


func _build_deck_texture(biome: Dictionary) -> ImageTexture:
	var w: int = 128
	var h: int = 256
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var col_a: Color = biome["deck_a"]
	var col_b: Color = biome["deck_b"]
	var accent: Color = biome["accent"]

	for y in range(h):
		var stripe: bool = ((y / 16) % 2) == 0
		var base_c: Color = col_a if stripe else col_b
		var is_hgrid: bool = (y % 16) == 0
		var is_shield_band: bool = (y >= 228 and y <= 232)
		for x in range(w):
			var c: Color = base_c
			if is_hgrid or (x % 16) == 0:
				c = c.lerp(accent, 0.14)
			# Center lane guide lines
			if x == 42 or x == 85:
				c = c.lerp(accent, 0.28)
			# Subtle forward chevrons down the middle
			var cy: int = y % 32
			var dx: int = absi(x - 64)
			if dx < 22 and absi((22 - dx) - cy) <= 1:
				c = c.lerp(accent, 0.24)
			# Player defense shield strip near cannon
			if is_shield_band:
				c = c.lerp(Color(0.22, 0.85, 1.0), 0.55)
			img.set_pixel(x, y, c)

	return ImageTexture.create_from_image(img)


func _make_multimesh(mesh: Mesh, capacity: int, mat: Material, cast_shadows: bool, node_name: String) -> MultiMeshInstance3D:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = capacity
	mm.visible_instance_count = 0

	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Large fixed AABB avoids frustum culling pop-out when updating instances dynamically
	mmi.custom_aabb = AABB(Vector3(-25.0, -5.0, -30.0), Vector3(50.0, 20.0, 60.0))
	add_child(mmi)
	return mmi


func _build_prism_mesh() -> ArrayMesh:
	# Faceted 8-face crystal octahedron with flat normals
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top: Vector3 = Vector3(0.0, 1.8, 0.0)
	var bot: Vector3 = Vector3(0.0, 0.05, 0.0)
	var mid_y: float = 0.92
	var pts: Array[Vector3] = [
		Vector3(0.0, mid_y, -1.0),
		Vector3(1.0, mid_y, 0.0),
		Vector3(0.0, mid_y, 1.0),
		Vector3(-1.0, mid_y, 0.0),
	]
	for i in range(4):
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % 4]
		# Upper facet
		var n_up: Vector3 = (b - top).cross(a - top).normalized()
		st.set_normal(n_up)
		st.set_color(Color.WHITE)
		st.add_vertex(top)
		st.add_vertex(a)
		st.add_vertex(b)
		# Lower facet
		var n_dn: Vector3 = (a - bot).cross(b - bot).normalized()
		st.set_normal(n_dn)
		st.set_color(Color.WHITE)
		st.add_vertex(bot)
		st.add_vertex(b)
		st.add_vertex(a)
	return st.commit()


func _setup_multimeshes() -> void:
	# 1. Shared opaque box structure material (rails, cannon, gates frames, revolving doors, stronghold/vault)
	struct_mat = StandardMaterial3D.new()
	struct_mat.vertex_color_use_as_albedo = true
	struct_mat.roughness = 0.48
	struct_mat.metallic = 0.25
	var box_mesh: BoxMesh = BoxMesh.new()
	box_mesh.size = Vector3(1.0, 1.0, 1.0)
	struct_mmi = _make_multimesh(box_mesh, MAX_STRUCT_BOXES, struct_mat, true, "StructuresMMI")
	struct_mm = struct_mmi.multimesh

	# 2. Cobalt Player Troopers (up to 1024)
	player_mat = StandardMaterial3D.new()
	player_mat.vertex_color_use_as_albedo = true
	player_mat.roughness = 0.36
	player_mat.metallic = 0.14
	var trooper_cap: CapsuleMesh = CapsuleMesh.new()
	trooper_cap.radius = 0.27
	trooper_cap.height = 0.82
	trooper_cap.radial_segments = 8
	trooper_cap.rings = 3
	player_mmi = _make_multimesh(trooper_cap, SwarmEngine.MAX_UNITS, player_mat, true, "PlayerTroopersMMI")
	player_mm = player_mmi.multimesh

	# 3. Coral Enemy Troopers (up to 1024)
	enemy_mat = StandardMaterial3D.new()
	enemy_mat.vertex_color_use_as_albedo = true
	enemy_mat.roughness = 0.42
	enemy_mat.metallic = 0.12
	var enemy_cap: CapsuleMesh = CapsuleMesh.new()
	enemy_cap.radius = 0.27
	enemy_cap.height = 0.84
	enemy_cap.radial_segments = 8
	enemy_cap.rings = 3
	enemy_mmi = _make_multimesh(enemy_cap, SwarmEngine.MAX_UNITS, enemy_mat, true, "EnemyTroopersMMI")
	enemy_mm = enemy_mmi.multimesh

	# 4. Giant Champions (Colossus)
	champ_mat = StandardMaterial3D.new()
	champ_mat.vertex_color_use_as_albedo = true
	champ_mat.roughness = 0.28
	champ_mat.metallic = 0.45
	var champ_cap: CapsuleMesh = CapsuleMesh.new()
	champ_cap.radius = 0.62
	champ_cap.height = 1.92
	champ_cap.radial_segments = 12
	champ_cap.rings = 4
	champ_mmi = _make_multimesh(champ_cap, MAX_CHAMPIONS, champ_mat, true, "ChampionsMMI")
	champ_mm = champ_mmi.multimesh

	# 5. Hit & Coin Particles (unshaded, no shadow cast for speed)
	particle_mat = StandardMaterial3D.new()
	particle_mat.vertex_color_use_as_albedo = true
	particle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var part_box: BoxMesh = BoxMesh.new()
	part_box.size = Vector3(0.24, 0.24, 0.24)
	particle_mmi = _make_multimesh(part_box, SwarmEngine.MAX_PARTICLES, particle_mat, false, "ParticlesMMI")
	particle_mm = particle_mmi.multimesh

	# 6. Holographic Translucent Multiplier Gate Panels
	gate_panel_mat = StandardMaterial3D.new()
	gate_panel_mat.vertex_color_use_as_albedo = true
	gate_panel_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gate_panel_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gate_panel_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	gate_panel_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var panel_box: BoxMesh = BoxMesh.new()
	panel_box.size = Vector3(1.0, 1.0, 0.14)
	gate_panel_mmi = _make_multimesh(panel_box, MAX_GATE_PANELS, gate_panel_mat, false, "GatePanelsMMI")
	gate_panel_mm = gate_panel_mmi.multimesh

	# 7. Faceted Splitter Prisms
	prism_mat = StandardMaterial3D.new()
	prism_mat.vertex_color_use_as_albedo = true
	prism_mat.roughness = 0.18
	prism_mat.metallic = 0.35
	var prism_mesh: ArrayMesh = _build_prism_mesh()
	prism_mmi = _make_multimesh(prism_mesh, MAX_PRISMS, prism_mat, true, "SplitterPrismsMMI")
	prism_mm = prism_mmi.multimesh


func _setup_gate_labels() -> void:
	for i in range(MAX_GATE_LABELS):
		var lbl: Label3D = Label3D.new()
		lbl.name = "GateLabel%d" % i
		lbl.font_size = 76
		lbl.outline_size = 18
		lbl.pixel_size = 0.024
		lbl.modulate = Color(1.0, 1.0, 1.0, 1.0)
		lbl.outline_modulate = Color(0.03, 0.06, 0.13, 0.96)
		lbl.shaded = false
		lbl.no_depth_test = false
		lbl.rotation_degrees = Vector3(-36.0, 0.0, 0.0)
		lbl.visible = false
		add_child(lbl)
		gate_labels.append(lbl)


func apply_biome(biome_idx: int) -> void:
	var idx: int = clampi(biome_idx, 0, BIOMES.size() - 1)
	if idx == current_biome:
		return
	current_biome = idx
	var b: Dictionary = BIOMES[idx]
	env_res.background_color = b["sky"]
	env_res.fog_light_color = b["sky"]
	sun_light.light_color = b["sun"]
	deck_mat.albedo_texture = _build_deck_texture(b)


func set_quality_preset(preset: int) -> void:
	quality_preset = clampi(preset, QUALITY_LOW, QUALITY_HIGH)
	var is_low: bool = (quality_preset == QUALITY_LOW)
	var is_high: bool = (quality_preset == QUALITY_HIGH)

	sun_light.shadow_enabled = not is_low
	fill_light.visible = not is_low
	env_res.fog_enabled = not is_low
	env_res.glow_enabled = is_high
	if is_high:
		env_res.glow_intensity = 0.45
		env_res.glow_bloom = 0.15

	var shade_mode: int = BaseMaterial3D.SHADING_MODE_UNSHADED if is_low else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	deck_mat.shading_mode = shade_mode
	struct_mat.shading_mode = shade_mode
	player_mat.shading_mode = shade_mode
	enemy_mat.shading_mode = shade_mode
	champ_mat.shading_mode = shade_mode
	prism_mat.shading_mode = shade_mode

	var cast_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if is_low else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	struct_mmi.cast_shadow = cast_mode
	player_mmi.cast_shadow = cast_mode
	enemy_mmi.cast_shadow = cast_mode
	champ_mmi.cast_shadow = cast_mode
	prism_mmi.cast_shadow = cast_mode


func get_quality_name() -> String:
	return QUALITY_NAMES[quality_preset]


func cycle_quality_preset() -> int:
	set_quality_preset((quality_preset + 1) % 3)
	return quality_preset


func _push_struct_box(pos: Vector3, sz: Vector3, color: Color, rot_y: float = 0.0, rot_x: float = 0.0) -> void:
	if _struct_cursor >= MAX_STRUCT_BOXES:
		return
	var basis: Basis = Basis.IDENTITY
	if rot_y != 0.0:
		basis = basis.rotated(Vector3.UP, rot_y)
	if rot_x != 0.0:
		basis = basis.rotated(Vector3.RIGHT, rot_x)
	basis = basis.scaled(sz)
	struct_mm.set_instance_transform(_struct_cursor, Transform3D(basis, pos))
	struct_mm.set_instance_color(_struct_cursor, color)
	_struct_cursor += 1


func sync_from_engine(engine: SwarmEngine) -> void:
	if engine.biome_id != current_biome:
		apply_biome(engine.biome_id)

	# Camera subtle shake
	if engine.screen_shake > 0.01:
		var mag: float = engine.screen_shake * 0.45
		var t: float = engine.elapsed_time * 48.0
		camera.position = CAM_BASE_POS + Vector3(sin(t) * mag, cos(t * 1.3) * mag * 0.6, 0.0)
	else:
		camera.position = CAM_BASE_POS
	camera.look_at(CAM_LOOK_TARGET, Vector3.UP)

	var biome: Dictionary = BIOMES[current_biome]
	var rail_col: Color = biome["rail"]
	var accent_col: Color = biome["accent"]
	var low_boost: float = 1.15 if quality_preset == QUALITY_LOW else 1.0

	_struct_cursor = 0

	# --- 1. Arena side rails, accent glow strips, and bottom cannon rail ---
	var left_x: float = to_3d_x(SwarmEngine.ARENA_LEFT) - 0.55
	var right_x: float = to_3d_x(SwarmEngine.ARENA_RIGHT) + 0.55
	_push_struct_box(Vector3(left_x, 0.45, 0.0), Vector3(0.85, 0.9, 36.8), rail_col * low_boost)
	_push_struct_box(Vector3(right_x, 0.45, 0.0), Vector3(0.85, 0.9, 36.8), rail_col * low_boost)
	_push_struct_box(Vector3(left_x + 0.36, 0.92, 0.0), Vector3(0.18, 0.14, 36.4), accent_col)
	_push_struct_box(Vector3(right_x - 0.36, 0.92, 0.0), Vector3(0.18, 0.14, 36.4), accent_col)

	# Side pillars (3 pairs along lane for depth cue)
	for pz_idx in range(3):
		var pz: float = -12.0 + float(pz_idx) * 12.0
		_push_struct_box(Vector3(left_x - 0.1, 1.25, pz), Vector3(1.15, 2.5, 1.15), rail_col.lightened(0.08))
		_push_struct_box(Vector3(right_x + 0.1, 1.25, pz), Vector3(1.15, 2.5, 1.15), rail_col.lightened(0.08))

	# Bottom cannon slide rail + shield energy bar
	var rail_z: float = to_3d_z(SwarmEngine.CANNON_Y)
	_push_struct_box(Vector3(0.0, 0.18, rail_z + 0.3), Vector3(18.6, 0.32, 0.55), rail_col.lightened(0.15))
	var shield_z: float = to_3d_z(SwarmEngine.SHIELD_LINE_Y)
	var shield_col: Color = Color(1.0, 0.35, 0.42) if engine.shield_flash > 0.1 else Color(0.18, 0.78, 1.0)
	if engine.shield_charges > 0:
		var shield_w: float = 18.4 * (float(engine.shield_charges) / float(SwarmEngine.MAX_SHIELD_CHARGES))
		_push_struct_box(Vector3(0.0, 0.14, shield_z), Vector3(shield_w, 0.14, 0.22), shield_col)

	# --- 2. Articulated 3D Player Cannon ---
	var cx: float = to_3d_x(engine.cannon_x)
	var cz: float = to_3d_z(SwarmEngine.CANNON_Y)
	var recoil_z: float = engine.cannon_recoil * 0.55
	var charge_ratio: float = engine.champion_charge / SwarmEngine.CHAMPION_CHARGE_MAX
	var cannon_trim: Color = Color(1.0, 0.84, 0.2) if charge_ratio >= 1.0 else Color(0.22, 0.76, 1.0)
	# Carriage base & side treads
	_push_struct_box(Vector3(cx, 0.45, cz + 0.15), Vector3(2.35, 0.65, 1.8), Color(0.14, 0.22, 0.34))
	_push_struct_box(Vector3(cx - 1.15, 0.42, cz + 0.15), Vector3(0.45, 0.72, 2.1), Color(0.09, 0.15, 0.24))
	_push_struct_box(Vector3(cx + 1.15, 0.42, cz + 0.15), Vector3(0.45, 0.72, 2.1), Color(0.09, 0.15, 0.24))
	# Turret body & recoiling barrel
	_push_struct_box(Vector3(cx, 1.05, cz + recoil_z * 0.5), Vector3(1.55, 0.88, 1.65), Color(0.16, 0.44, 0.88))
	_push_struct_box(Vector3(cx, 1.15, cz - 1.25 + recoil_z), Vector3(0.86, 0.82, 1.95), Color(0.26, 0.68, 0.98))
	# Glowing muzzle ring & charge core
	_push_struct_box(Vector3(cx, 1.15, cz - 2.25 + recoil_z), Vector3(1.02, 0.96, 0.26), cannon_trim)
	_push_struct_box(Vector3(cx, 1.56, cz + 0.1 + recoil_z * 0.5), Vector3(0.35 + charge_ratio * 0.95, 0.22, 0.95), cannon_trim)

	# --- 3. Enemy Stronghold OR 5-Second Gold Vault ---
	if engine.phase == SwarmEngine.PHASE_PLAYING or engine.phase == SwarmEngine.PHASE_DEFEAT:
		var bx: float = 0.0
		var bz: float = to_3d_z(SwarmEngine.BASE_Y)
		var b_flash: float = engine.base_hit_flash
		var wall_col: Color = Color(0.76, 0.18, 0.26).lerp(Color(1.0, 0.9, 0.85), b_flash * 0.75)
		var dark_col: Color = Color(0.36, 0.11, 0.16).lerp(Color(1.0, 0.7, 0.7), b_flash * 0.5)
		# Main keep + flanking bastion towers + battlement crown
		_push_struct_box(Vector3(bx, 1.8, bz), Vector3(8.2, 3.6, 2.6), wall_col)
		_push_struct_box(Vector3(bx - 4.4, 2.2, bz + 0.2), Vector3(1.8, 4.4, 3.0), dark_col)
		_push_struct_box(Vector3(bx + 4.4, 2.2, bz + 0.2), Vector3(1.8, 4.4, 3.0), dark_col)
		_push_struct_box(Vector3(bx, 3.9, bz), Vector3(4.2, 1.1, 2.1), Color(0.95, 0.26, 0.34))
		# Enemy gate arch
		_push_struct_box(Vector3(bx, 1.0, bz + 1.32), Vector3(2.8, 2.0, 0.28), Color(0.14, 0.04, 0.08))
		# 3D HP bar hovering over Stronghold
		var hp_ratio: float = clampf(engine.base_hp / maxf(1.0, engine.base_max_hp), 0.0, 1.0)
		_push_struct_box(Vector3(bx, 5.1, bz), Vector3(7.6, 0.52, 0.32), Color(0.10, 0.12, 0.18))
		if hp_ratio > 0.005:
			var fill_w: float = 7.3 * hp_ratio
			var fill_x: float = bx - (7.3 - fill_w) * 0.5
			_push_struct_box(Vector3(fill_x, 5.12, bz + 0.06), Vector3(fill_w, 0.38, 0.36), Color(0.98, 0.26, 0.36))
	else:
		# LOOT FRENZY / VICTORY: Golden Treasure Vault!
		var vx: float = 0.0
		var vz: float = to_3d_z(SwarmEngine.VAULT_Y)
		var pulse: float = 1.0 + sin(engine.elapsed_time * 14.0) * 0.07 + engine.vault_flash * 0.14
		var gold_main: Color = Color(1.0, 0.80, 0.14).lerp(Color(1.0, 0.98, 0.72), engine.vault_flash * 0.6)
		var gold_deep: Color = Color(0.76, 0.52, 0.06)
		_push_struct_box(Vector3(vx, 1.45 * pulse, vz), Vector3(7.2 * pulse, 2.9 * pulse, 2.5), gold_deep)
		_push_struct_box(Vector3(vx, 1.6 * pulse, vz + 0.2), Vector3(5.8 * pulse, 2.1 * pulse, 2.4), gold_main)
		# Open vault wings
		_push_struct_box(Vector3(vx - 4.1, 1.5, vz + 0.9), Vector3(0.45, 2.6, 2.1), gold_main, 0.45)
		_push_struct_box(Vector3(vx + 4.1, 1.5, vz + 0.9), Vector3(0.45, 2.6, 2.1), gold_main, -0.45)
		# Shimmering gold ingot core
		_push_struct_box(Vector3(vx, 3.25 * pulse, vz), Vector3(2.8, 0.85, 1.4), Color(1.0, 0.94, 0.42), engine.elapsed_time * 2.2)

	# --- 4. Rotating 3D Revolving Doors ---
	for d_idx in range(engine.revolving_doors.size()):
		var door: Dictionary = engine.revolving_doors[d_idx]
		var dx: float = to_3d_x(door["x"])
		var dz: float = to_3d_z(door["y"])
		var arm_3d: float = float(door["arm_length"]) * SCALE * 2.0
		var thick_3d: float = float(door["thickness"]) * SCALE
		var ang: float = -float(door["angle"]) # Godot Y rotation vs 2D screen Y-down
		var blades: int = door["blades"]
		# Center axle hub
		_push_struct_box(Vector3(dx, 1.05, dz), Vector3(0.95, 2.1, 0.95), Color(0.96, 0.65, 0.12), ang)
		# Spinning blades
		_push_struct_box(Vector3(dx, 0.72, dz), Vector3(arm_3d, 1.35, thick_3d), Color(0.86, 0.34, 0.14), ang)
		if blades >= 4:
			_push_struct_box(Vector3(dx, 0.72, dz), Vector3(arm_3d, 1.35, thick_3d), Color(0.86, 0.34, 0.14), ang + PI * 0.5)

	# --- 5. Multiplier Gates (Posts in struct_mm, Holographic Sheets in gate_panel_mm, Crisp Label3D) ---
	var panel_count: int = 0
	var gate_count: int = engine.gates.size()
	for g_idx in range(gate_count):
		var g: Dictionary = engine.gates[g_idx]
		var gx: float = to_3d_x(g["x"])
		var gz: float = to_3d_z(g["y"])
		var gw: float = float(g["width"]) * SCALE
		var gkind: int = g["kind"]
		var gval: int = g["value"]
		var gflash: float = g["flash"]

		var post_col: Color
		var panel_col: Color
		var txt: String
		if gkind == SwarmEngine.GATE_MUL:
			post_col = Color(0.16, 0.72, 1.0)
			panel_col = Color(0.10, 0.62, 1.0, 0.44 + gflash * 0.32)
			txt = "×%d" % gval
		elif gkind == SwarmEngine.GATE_ADD:
			post_col = Color(0.18, 0.88, 0.56)
			panel_col = Color(0.10, 0.80, 0.48, 0.44 + gflash * 0.32)
			txt = "+%d" % gval
		else:
			post_col = Color(0.98, 0.26, 0.34)
			panel_col = Color(0.95, 0.18, 0.28, 0.46 + gflash * 0.30)
			txt = "÷%d" % gval

		var post_lit: Color = post_col.lerp(Color.WHITE, gflash * 0.55)
		# Left & right pillars + top bar
		_push_struct_box(Vector3(gx - gw * 0.5, 1.15, gz), Vector3(0.32, 2.3, 0.38), post_lit)
		_push_struct_box(Vector3(gx + gw * 0.5, 1.15, gz), Vector3(0.32, 2.3, 0.38), post_lit)
		_push_struct_box(Vector3(gx, 2.32, gz), Vector3(gw + 0.38, 0.24, 0.36), post_lit)

		# Translucent holographic gate sheet
		if panel_count < MAX_GATE_PANELS:
			var pbasis: Basis = Basis.IDENTITY.scaled(Vector3(gw - 0.18, 2.05, 1.0))
			gate_panel_mm.set_instance_transform(panel_count, Transform3D(pbasis, Vector3(gx, 1.12, gz)))
			gate_panel_mm.set_instance_color(panel_count, panel_col)
			panel_count += 1

		# Crisp Label3D
		if g_idx < MAX_GATE_LABELS:
			var lbl: Label3D = gate_labels[g_idx]
			lbl.visible = true
			lbl.text = txt
			lbl.position = Vector3(gx, 1.48, gz + 0.25)
			lbl.modulate = Color(1.0, 1.0, 1.0) if gkind != SwarmEngine.GATE_DIV else Color(1.0, 0.86, 0.86)

	for unused_idx in range(gate_count, MAX_GATE_LABELS):
		gate_labels[unused_idx].visible = false

	struct_mm.visible_instance_count = _struct_cursor
	gate_panel_mm.visible_instance_count = panel_count

	# --- 6. Faceted Splitter Prisms ---
	var prism_count: int = mini(engine.splitter_prisms.size(), MAX_PRISMS)
	for p_idx in range(prism_count):
		var pr: Dictionary = engine.splitter_prisms[p_idx]
		var prx: float = to_3d_x(pr["x"])
		var prz: float = to_3d_z(pr["y"])
		var pr_r: float = float(pr["radius"]) * SCALE
		var pr_flash: float = pr["flash"]
		var spin: float = engine.elapsed_time * 1.9 + float(p_idx) * 1.4
		var pbasis: Basis = Basis.IDENTITY.rotated(Vector3.UP, spin).scaled(Vector3(pr_r, 1.15 + pr_flash * 0.25, pr_r))
		prism_mm.set_instance_transform(p_idx, Transform3D(pbasis, Vector3(prx, 0.08, prz)))
		prism_mm.set_instance_color(p_idx, Color(0.24, 0.94, 0.98).lerp(Color.WHITE, pr_flash * 0.7))
	prism_mm.visible_instance_count = prism_count

	# --- 7. Troopers & Champions (Zero-alloc tight MultiMesh loops!) ---
	_sync_units(engine)

	# --- 8. Pooled Hit & Coin Particles ---
	_sync_particles(engine)


func _sync_units(engine: SwarmEngine) -> void:
	var l_ux: PackedFloat32Array = engine.ux
	var l_uy: PackedFloat32Array = engine.uy
	var l_uflash: PackedFloat32Array = engine.uflash
	var l_uteam: PackedInt32Array = engine.uteam
	var l_ukind: PackedInt32Array = engine.ukind
	var l_active: PackedInt32Array = engine.active_indices

	var p_mm: MultiMesh = player_mm
	var e_mm: MultiMesh = enemy_mm
	var c_mm: MultiMesh = champ_mm

	var p_cnt: int = 0
	var e_cnt: int = 0
	var c_cnt: int = 0
	var t: float = engine.elapsed_time * 12.0

	var col_player: Color = Color(0.18, 0.56, 1.0)
	var col_player_flash: Color = Color(0.85, 0.96, 1.0)
	var col_enemy_cadet: Color = Color(0.96, 0.34, 0.42)
	var col_enemy_sprinter: Color = Color(1.0, 0.52, 0.32)
	var col_enemy_bruiser: Color = Color(0.74, 0.14, 0.26)
	var col_enemy_flash: Color = Color(1.0, 0.92, 0.90)
	var col_colossus: Color = Color(0.24, 0.76, 1.0)
	var col_colossus_gold: Color = Color(1.0, 0.85, 0.28)

	var basis_unit: Basis = Basis.IDENTITY
	var basis_sprinter: Basis = Basis.IDENTITY.scaled(Vector3(0.86, 0.95, 0.86))
	var basis_bruiser: Basis = Basis.IDENTITY.scaled(Vector3(1.38, 1.24, 1.38))

	for idx in range(engine.active_count):
		var slot: int = l_active[idx]
		var wx: float = (l_ux[slot] - HALF_W) * SCALE
		var wz: float = (l_uy[slot] - HALF_H) * SCALE
		var bob: float = absf(sin(t + float(slot) * 0.7)) * 0.12
		var fl: float = l_uflash[slot]
		var team: int = l_uteam[slot]
		var kind: int = l_ukind[slot]

		if team == SwarmEngine.TEAM_PLAYER:
			if kind == SwarmEngine.KIND_COLOSSUS:
				if c_cnt < MAX_CHAMPIONS:
					var sway: float = sin(t * 0.55 + float(slot)) * 0.08
					var cb: Basis = Basis.IDENTITY.rotated(Vector3.FORWARD, sway)
					c_mm.set_instance_transform(c_cnt, Transform3D(cb, Vector3(wx, 0.98 + bob * 0.9, wz)))
					c_mm.set_instance_color(c_cnt, col_colossus.lerp(col_colossus_gold, 0.35 + fl * 0.65))
					c_cnt += 1
			else:
				p_mm.set_instance_transform(p_cnt, Transform3D(basis_unit, Vector3(wx, 0.44 + bob, wz)))
				p_mm.set_instance_color(p_cnt, col_player if fl <= 0.02 else col_player.lerp(col_player_flash, fl))
				p_cnt += 1
		else:
			var eb: Basis = basis_unit
			var ec: Color = col_enemy_cadet
			var ey: float = 0.45 + bob
			if kind == SwarmEngine.KIND_BRUISER:
				eb = basis_bruiser
				ec = col_enemy_bruiser
				ey = 0.56 + bob * 0.7
			elif kind == SwarmEngine.KIND_SPRINTER:
				eb = basis_sprinter
				ec = col_enemy_sprinter
				ey = 0.42 + bob * 1.25
			e_mm.set_instance_transform(e_cnt, Transform3D(eb, Vector3(wx, ey, wz)))
			e_mm.set_instance_color(e_cnt, ec if fl <= 0.02 else ec.lerp(col_enemy_flash, fl))
			e_cnt += 1

	p_mm.visible_instance_count = p_cnt
	e_mm.visible_instance_count = e_cnt
	c_mm.visible_instance_count = c_cnt


func _sync_particles(engine: SwarmEngine) -> void:
	var l_plife: PackedFloat32Array = engine.plife
	var l_pmax: PackedFloat32Array = engine.pmax_life
	var l_px: PackedFloat32Array = engine.px
	var l_py: PackedFloat32Array = engine.py
	var l_pz: PackedFloat32Array = engine.pz
	var l_pscale: PackedFloat32Array = engine.pscale
	var l_pkind: PackedInt32Array = engine.pkind

	var p_mm: MultiMesh = particle_mm
	var vis: int = 0
	var spin_t: float = engine.elapsed_time * 9.0

	for i in range(SwarmEngine.MAX_PARTICLES):
		var life: float = l_plife[i]
		if life <= 0.0:
			continue
		var frac: float = clampf(life / maxf(0.01, l_pmax[i]), 0.0, 1.0)
		var sc: float = l_pscale[i] * (0.35 + frac * 0.75)
		var wx: float = (l_px[i] - HALF_W) * SCALE
		var wz: float = (l_py[i] - HALF_H) * SCALE
		var wy: float = l_pz[i]
		var pk: int = l_pkind[i]
		var col: Color
		var b: Basis
		if pk == SwarmEngine.PARTICLE_GOLD_COIN:
			col = Color(1.0, 0.86, 0.18)
			b = Basis.IDENTITY.rotated(Vector3.UP, spin_t + float(i)).scaled(Vector3(sc * 1.2, sc * 0.45, sc * 1.2))
		elif pk == SwarmEngine.PARTICLE_GATE_CYAN:
			col = Color(0.28, 0.94, 1.0)
			b = Basis.IDENTITY.scaled(Vector3(sc, sc, sc))
		elif pk == SwarmEngine.PARTICLE_COLOSSUS_SLAM:
			col = Color(1.0, 0.88, 0.35)
			b = Basis.IDENTITY.scaled(Vector3(sc * 1.3, sc * 1.3, sc * 1.3))
		elif pk == SwarmEngine.PARTICLE_HIT_RED:
			col = Color(1.0, 0.36, 0.44)
			b = Basis.IDENTITY.scaled(Vector3(sc, sc, sc))
		else:
			col = Color(0.32, 0.72, 1.0)
			b = Basis.IDENTITY.scaled(Vector3(sc, sc, sc))

		p_mm.set_instance_transform(vis, Transform3D(b, Vector3(wx, wy, wz)))
		p_mm.set_instance_color(vis, col)
		vis += 1

	p_mm.visible_instance_count = vis
