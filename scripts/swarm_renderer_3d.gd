class_name SwarmRenderer3D
extends Node3D

const SCALE: float = 0.05
const HALF_W: float = SwarmEngine.WORLD_WIDTH * 0.5
const HALF_H: float = SwarmEngine.WORLD_HEIGHT * 0.5

const QUALITY_LOW: int = 0
const QUALITY_MED: int = 1
const QUALITY_HIGH: int = 2
const QUALITY_NAMES: Array[String] = ["Low", "Med", "High"]

const MAX_STRUCT_BOXES: int = 256
const MAX_GATE_PANELS: int = 16
const MAX_PRISMS: int = 16
const MAX_CHAMPIONS: int = 64
const MAX_GATE_LABELS: int = 6
const MAX_RAGDOLLS: int = 96
const MAX_FX_PARTICLES: int = 256
const MAX_TOTAL_PARTICLES: int = SwarmEngine.MAX_PARTICLES + MAX_FX_PARTICLES + 48
const MAX_BLOB_SHADOWS: int = SwarmEngine.MAX_UNITS + MAX_RAGDOLLS + 16
const MAX_PINE_TREES: int = 44

# Portrait-first 480x854 framing: full sunlit stone viaduct + flanking river canyon + distant kingdom
const CAM_BASE_POS: Vector3 = Vector3(0.0, 41.2, 46.8)
const CAM_LOOK_TARGET: Vector3 = Vector3(0.0, 0.0, -3.2)
const CAM_FOV: float = 44.5

const SUN_DIR: Vector3 = Vector3(0.42, 0.80, 0.42)

# 5 vibrant sunlit golden-hour biomes (Stage 1 = Sunlit Azure Viaduct!)
const BIOMES: Array[Dictionary] = [
	{
		"name": "Sunlit Azure Viaduct",
		"zenith": Color(0.10, 0.42, 0.86),
		"mid": Color(0.34, 0.70, 0.98),
		"horizon": Color(1.00, 0.82, 0.56),
		"sun": Color(1.00, 0.96, 0.86),
		"river_deep": Color(0.06, 0.40, 0.74),
		"river_bright": Color(0.18, 0.72, 0.92),
		"stone_a": Color(0.67, 0.63, 0.56),
		"stone_b": Color(0.58, 0.54, 0.47),
		"accent": Color(0.14, 0.80, 1.00),
		"pennant": Color(0.98, 0.76, 0.16),
		"cliff_grass": Color(0.20, 0.64, 0.34),
		"cliff_rock": Color(0.62, 0.54, 0.44),
	},
	{
		"name": "Amber Sunforge Canyon",
		"zenith": Color(0.18, 0.42, 0.78),
		"mid": Color(0.55, 0.74, 0.94),
		"horizon": Color(1.00, 0.76, 0.46),
		"sun": Color(1.00, 0.93, 0.78),
		"river_deep": Color(0.08, 0.46, 0.66),
		"river_bright": Color(0.22, 0.78, 0.86),
		"stone_a": Color(0.70, 0.60, 0.49),
		"stone_b": Color(0.61, 0.51, 0.41),
		"accent": Color(0.98, 0.68, 0.14),
		"pennant": Color(0.98, 0.62, 0.12),
		"cliff_grass": Color(0.34, 0.62, 0.28),
		"cliff_rock": Color(0.72, 0.48, 0.34),
	},
	{
		"name": "Crystal Fjord Bridge",
		"zenith": Color(0.09, 0.40, 0.84),
		"mid": Color(0.32, 0.76, 0.98),
		"horizon": Color(0.84, 0.95, 1.00),
		"sun": Color(0.94, 0.99, 1.00),
		"river_deep": Color(0.05, 0.46, 0.78),
		"river_bright": Color(0.20, 0.84, 0.96),
		"stone_a": Color(0.65, 0.69, 0.74),
		"stone_b": Color(0.56, 0.60, 0.66),
		"accent": Color(0.16, 0.88, 0.96),
		"pennant": Color(0.26, 0.86, 1.00),
		"cliff_grass": Color(0.16, 0.58, 0.44),
		"cliff_rock": Color(0.50, 0.58, 0.66),
	},
	{
		"name": "Sunset Citadel Pass",
		"zenith": Color(0.20, 0.30, 0.72),
		"mid": Color(0.68, 0.56, 0.82),
		"horizon": Color(1.00, 0.64, 0.42),
		"sun": Color(1.00, 0.88, 0.70),
		"river_deep": Color(0.14, 0.36, 0.72),
		"river_bright": Color(0.34, 0.66, 0.90),
		"stone_a": Color(0.68, 0.60, 0.54),
		"stone_b": Color(0.59, 0.51, 0.45),
		"accent": Color(1.00, 0.56, 0.20),
		"pennant": Color(1.00, 0.74, 0.20),
		"cliff_grass": Color(0.24, 0.56, 0.32),
		"cliff_rock": Color(0.66, 0.44, 0.38),
	},
	{
		"name": "Highland Cloudkeep",
		"zenith": Color(0.14, 0.36, 0.84),
		"mid": Color(0.46, 0.68, 0.98),
		"horizon": Color(0.98, 0.84, 0.72),
		"sun": Color(0.98, 0.95, 1.00),
		"river_deep": Color(0.08, 0.44, 0.74),
		"river_bright": Color(0.24, 0.80, 0.92),
		"stone_a": Color(0.70, 0.69, 0.66),
		"stone_b": Color(0.61, 0.59, 0.57),
		"accent": Color(0.56, 0.72, 1.00),
		"pennant": Color(0.98, 0.80, 0.24),
		"cliff_grass": Color(0.18, 0.62, 0.40),
		"cliff_rock": Color(0.58, 0.56, 0.62),
	},
]

var quality_preset: int = QUALITY_MED
var current_biome: int = -1

var camera: Camera3D
var world_env: WorldEnvironment
var env_res: Environment
var sun_light: DirectionalLight3D
var fill_light: DirectionalLight3D

# Environment nodes (<= 5 DC total!)
var sky_dome_inst: MeshInstance3D
var sky_mat: ShaderMaterial
var river_inst: MeshInstance3D
var river_mat: ShaderMaterial
var canyon_inst: MeshInstance3D
var canyon_mat: ShaderMaterial
var pine_mmi: MultiMeshInstance3D
var pine_mm: MultiMesh
var pine_mat: ShaderMaterial

# Viaduct deck + floor aim ribbon (2 DC)
var deck_mesh_inst: MeshInstance3D
var deck_mat: ShaderMaterial
var aim_ribbon_inst: MeshInstance3D
var aim_ribbon_mat: ShaderMaterial

# Dynamic gameplay MultiMeshes (<= 9 DC!)
var struct_mmi: MultiMeshInstance3D
var struct_mm: MultiMesh
var struct_mat: ShaderMaterial

var blob_shadow_mmi: MultiMeshInstance3D
var blob_shadow_mm: MultiMesh
var blob_shadow_mat: ShaderMaterial

var player_mmi: MultiMeshInstance3D
var player_mm: MultiMesh
var player_mat: ShaderMaterial

var enemy_mmi: MultiMeshInstance3D
var enemy_mm: MultiMesh
var enemy_mat: ShaderMaterial

var champ_mmi: MultiMeshInstance3D
var champ_mm: MultiMesh
var champ_mat: ShaderMaterial

var ragdoll_mmi: MultiMeshInstance3D
var ragdoll_mm: MultiMesh
var ragdoll_mat: ShaderMaterial

var particle_mmi: MultiMeshInstance3D
var particle_mm: MultiMesh
var particle_mat: ShaderMaterial

var gate_panel_mmi: MultiMeshInstance3D
var gate_panel_mm: MultiMesh
var gate_panel_mat: ShaderMaterial

var prism_mmi: MultiMeshInstance3D
var prism_mm: MultiMesh
var prism_mat: ShaderMaterial

var gate_labels: Array[Label3D] = []
var _struct_cursor: int = 0
var _shadow_cursor: int = 0
var _fx_write_cursor: int = 0

# Resource tracking for guaranteed 0 ObjectDB leaks in _exit_tree()
var _owned_shaders: Array[Shader] = []
var _owned_materials: Array[Material] = []
var _owned_meshes: Array[Mesh] = []
var _owned_multimeshes: Array[MultiMesh] = []

# Zero-GC pre-allocated ballistic KO ragdoll pool
var _rd_life: PackedFloat32Array = PackedFloat32Array()
var _rd_max_life: PackedFloat32Array = PackedFloat32Array()
var _rd_x: PackedFloat32Array = PackedFloat32Array()
var _rd_y: PackedFloat32Array = PackedFloat32Array()
var _rd_z: PackedFloat32Array = PackedFloat32Array()
var _rd_vx: PackedFloat32Array = PackedFloat32Array()
var _rd_vy: PackedFloat32Array = PackedFloat32Array()
var _rd_vz: PackedFloat32Array = PackedFloat32Array()
var _rd_rx: PackedFloat32Array = PackedFloat32Array()
var _rd_ry: PackedFloat32Array = PackedFloat32Array()
var _rd_rz: PackedFloat32Array = PackedFloat32Array()
var _rd_vrx: PackedFloat32Array = PackedFloat32Array()
var _rd_vry: PackedFloat32Array = PackedFloat32Array()
var _rd_vrz: PackedFloat32Array = PackedFloat32Array()
var _rd_scale: PackedFloat32Array = PackedFloat32Array()
var _rd_team: PackedInt32Array = PackedInt32Array()
var _rd_cursor: int = 0

# Zero-GC renderer-side FX pool (rubble, sparks, gate bursts, footstep shockwaves, vault coins)
var _fx_life: PackedFloat32Array = PackedFloat32Array()
var _fx_max_life: PackedFloat32Array = PackedFloat32Array()
var _fx_x: PackedFloat32Array = PackedFloat32Array()
var _fx_y: PackedFloat32Array = PackedFloat32Array()
var _fx_z: PackedFloat32Array = PackedFloat32Array()
var _fx_vx: PackedFloat32Array = PackedFloat32Array()
var _fx_vy: PackedFloat32Array = PackedFloat32Array()
var _fx_vz: PackedFloat32Array = PackedFloat32Array()
var _fx_scale: PackedFloat32Array = PackedFloat32Array()
var _fx_spin: PackedFloat32Array = PackedFloat32Array()
var _fx_r: PackedFloat32Array = PackedFloat32Array()
var _fx_g: PackedFloat32Array = PackedFloat32Array()
var _fx_b: PackedFloat32Array = PackedFloat32Array()
var _fx_flat: PackedByteArray = PackedByteArray()
var _fx_cursor: int = 0

# Shadow tracking for automatic multi-KO ragdoll capture & phase transition explosions
var _prev_alive: PackedByteArray = PackedByteArray()
var _prev_slot_x: PackedFloat32Array = PackedFloat32Array()
var _prev_slot_y: PackedFloat32Array = PackedFloat32Array()
var _prev_slot_team: PackedInt32Array = PackedInt32Array()
var _prev_slot_kind: PackedInt32Array = PackedInt32Array()
var _last_ko_seq: int = 0
var _last_phase: int = -1
var _last_stage: int = -1
var _last_elapsed: float = -1.0
var _last_gate_flashes: PackedFloat32Array = PackedFloat32Array()
var _colossus_step_timer: float = 0.0
var _rubble_smoke_timer: float = 0.0
var _vault_fountain_timer: float = 0.0
var _vfx_seed: int = 1337


func _ready() -> void:
	# 120Hz unlock!
	Engine.max_fps = 0
	_allocate_vfx_pools()
	_setup_camera_and_lights()
	_setup_environment_world()
	_setup_deck_and_aim_ribbon()
	_setup_multimeshes()
	_setup_gate_labels()
	apply_biome(0)
	set_quality_preset(QUALITY_MED)


func _exit_tree() -> void:
	for lbl in gate_labels:
		if is_instance_valid(lbl):
			lbl.text = ""
	gate_labels.clear()

	if is_instance_valid(world_env):
		world_env.environment = null
	env_res = null

	var mesh_nodes: Array[GeometryInstance3D] = [
		sky_dome_inst, river_inst, canyon_inst, deck_mesh_inst, aim_ribbon_inst,
		pine_mmi, struct_mmi, blob_shadow_mmi, player_mmi, enemy_mmi, champ_mmi,
		ragdoll_mmi, particle_mmi, gate_panel_mmi, prism_mmi,
	]
	for gn in mesh_nodes:
		if is_instance_valid(gn):
			gn.material_override = null
			if gn is MeshInstance3D:
				(gn as MeshInstance3D).mesh = null
			elif gn is MultiMeshInstance3D:
				var mmi_ref: MultiMeshInstance3D = gn as MultiMeshInstance3D
				if mmi_ref.multimesh != null:
					mmi_ref.multimesh.mesh = null
				mmi_ref.multimesh = null

	for mm in _owned_multimeshes:
		if mm != null:
			mm.mesh = null
	_owned_multimeshes.clear()
	_owned_meshes.clear()
	for mat in _owned_materials:
		if mat is ShaderMaterial:
			(mat as ShaderMaterial).shader = null
	_owned_materials.clear()
	_owned_shaders.clear()

	sky_mat = null
	river_mat = null
	canyon_mat = null
	pine_mat = null
	deck_mat = null
	aim_ribbon_mat = null
	struct_mat = null
	blob_shadow_mat = null
	player_mat = null
	enemy_mat = null
	champ_mat = null
	ragdoll_mat = null
	particle_mat = null
	gate_panel_mat = null
	prism_mat = null
	pine_mm = null
	struct_mm = null
	blob_shadow_mm = null
	player_mm = null
	enemy_mm = null
	champ_mm = null
	ragdoll_mm = null
	particle_mm = null
	gate_panel_mm = null
	prism_mm = null


static func to_3d_x(ex: float) -> float:
	return (ex - HALF_W) * SCALE


static func to_3d_z(ey: float) -> float:
	return (ey - HALF_H) * SCALE


func _randf() -> float:
	_vfx_seed = (_vfx_seed * 1103515245 + 12345) & 0x7FFFFFFF
	return float(_vfx_seed & 0xFFFF) / 65535.0


func _randf_range(lo: float, hi: float) -> float:
	return lo + (hi - lo) * _randf()


func _allocate_vfx_pools() -> void:
	_rd_life.resize(MAX_RAGDOLLS)
	_rd_max_life.resize(MAX_RAGDOLLS)
	_rd_x.resize(MAX_RAGDOLLS)
	_rd_y.resize(MAX_RAGDOLLS)
	_rd_z.resize(MAX_RAGDOLLS)
	_rd_vx.resize(MAX_RAGDOLLS)
	_rd_vy.resize(MAX_RAGDOLLS)
	_rd_vz.resize(MAX_RAGDOLLS)
	_rd_rx.resize(MAX_RAGDOLLS)
	_rd_ry.resize(MAX_RAGDOLLS)
	_rd_rz.resize(MAX_RAGDOLLS)
	_rd_vrx.resize(MAX_RAGDOLLS)
	_rd_vry.resize(MAX_RAGDOLLS)
	_rd_vrz.resize(MAX_RAGDOLLS)
	_rd_scale.resize(MAX_RAGDOLLS)
	_rd_team.resize(MAX_RAGDOLLS)
	_rd_life.fill(0.0)

	_fx_life.resize(MAX_FX_PARTICLES)
	_fx_max_life.resize(MAX_FX_PARTICLES)
	_fx_x.resize(MAX_FX_PARTICLES)
	_fx_y.resize(MAX_FX_PARTICLES)
	_fx_z.resize(MAX_FX_PARTICLES)
	_fx_vx.resize(MAX_FX_PARTICLES)
	_fx_vy.resize(MAX_FX_PARTICLES)
	_fx_vz.resize(MAX_FX_PARTICLES)
	_fx_scale.resize(MAX_FX_PARTICLES)
	_fx_spin.resize(MAX_FX_PARTICLES)
	_fx_r.resize(MAX_FX_PARTICLES)
	_fx_g.resize(MAX_FX_PARTICLES)
	_fx_b.resize(MAX_FX_PARTICLES)
	_fx_flat.resize(MAX_FX_PARTICLES)
	_fx_life.fill(0.0)

	_prev_alive.resize(SwarmEngine.MAX_UNITS)
	_prev_slot_x.resize(SwarmEngine.MAX_UNITS)
	_prev_slot_y.resize(SwarmEngine.MAX_UNITS)
	_prev_slot_team.resize(SwarmEngine.MAX_UNITS)
	_prev_slot_kind.resize(SwarmEngine.MAX_UNITS)
	_prev_alive.fill(0)

	_last_gate_flashes.resize(MAX_GATE_LABELS)
	_last_gate_flashes.fill(0.0)


func _clear_vfx_pools() -> void:
	_rd_life.fill(0.0)
	_fx_life.fill(0.0)
	_prev_alive.fill(0)
	_last_gate_flashes.fill(0.0)
	_rd_cursor = 0
	_fx_cursor = 0


func _make_shader_mat(code: String) -> ShaderMaterial:
	var sh: Shader = Shader.new()
	sh.code = code
	_owned_shaders.append(sh)
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	_owned_materials.append(mat)
	return mat


# Outward-guaranteed Godot CW triangle helper (zero inside-out faces!)
static func _add_tri_outward(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, desired_out: Vector3, col: Color) -> void:
	var n_cw: Vector3 = (c - a).cross(b - a)
	var n: Vector3 = n_cw
	var v1: Vector3 = b
	var v2: Vector3 = c
	if n_cw.dot(desired_out) < 0.0:
		v1 = c
		v2 = b
		n = -n_cw
	var nlen: float = n.length()
	var n_unit: Vector3 = (n / nlen) if nlen > 0.00001 else desired_out.normalized()
	st.set_normal(n_unit)
	st.set_color(col)
	st.add_vertex(a)
	st.set_normal(n_unit)
	st.set_color(col)
	st.add_vertex(v1)
	st.set_normal(n_unit)
	st.set_color(col)
	st.add_vertex(v2)


static func _add_quad_outward(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, desired_out: Vector3, col: Color) -> void:
	_add_tri_outward(st, a, b, c, desired_out, col)
	_add_tri_outward(st, a, c, d, desired_out, col)


static func _add_box_part(st: SurfaceTool, center: Vector3, sz: Vector3, col: Color, rot: Basis = Basis.IDENTITY) -> void:
	var hx: float = sz.x * 0.5
	var hy: float = sz.y * 0.5
	var hz: float = sz.z * 0.5
	var p000: Vector3 = center + rot * Vector3(-hx, -hy, -hz)
	var p100: Vector3 = center + rot * Vector3(hx, -hy, -hz)
	var p110: Vector3 = center + rot * Vector3(hx, hy, -hz)
	var p010: Vector3 = center + rot * Vector3(-hx, hy, -hz)
	var p001: Vector3 = center + rot * Vector3(-hx, -hy, hz)
	var p101: Vector3 = center + rot * Vector3(hx, -hy, hz)
	var p111: Vector3 = center + rot * Vector3(hx, hy, hz)
	var p011: Vector3 = center + rot * Vector3(-hx, hy, hz)

	var col_top: Color = col.lightened(0.06)
	var col_bot: Color = col.darkened(0.14)
	_add_quad_outward(st, p010, p110, p111, p011, rot * Vector3.UP, col_top)
	_add_quad_outward(st, p000, p001, p101, p100, rot * Vector3.DOWN, col_bot)
	_add_quad_outward(st, p001, p011, p111, p101, rot * Vector3.BACK, col)
	_add_quad_outward(st, p100, p110, p010, p000, rot * Vector3.FORWARD, col)
	_add_quad_outward(st, p101, p111, p110, p100, rot * Vector3.RIGHT, col.darkened(0.04))
	_add_quad_outward(st, p000, p010, p011, p001, rot * Vector3.LEFT, col.darkened(0.04))


static func _add_tapered_prism(st: SurfaceTool, center: Vector3, bot_r: float, top_r: float, h: float, sides: int, col: Color, cap_top: bool = true, cap_bot: bool = true) -> void:
	var y0: float = center.y
	var y1: float = center.y + h
	var step: float = TAU / float(sides)
	for i in range(sides):
		var a0: float = float(i) * step
		var a1: float = float(i + 1) * step
		var c0: float = cos(a0)
		var s0: float = sin(a0)
		var c1: float = cos(a1)
		var s1: float = sin(a1)
		var b0: Vector3 = Vector3(center.x + c0 * bot_r, y0, center.z + s0 * bot_r)
		var b1: Vector3 = Vector3(center.x + c1 * bot_r, y0, center.z + s1 * bot_r)
		var t0: Vector3 = Vector3(center.x + c0 * top_r, y1, center.z + s0 * top_r)
		var t1: Vector3 = Vector3(center.x + c1 * top_r, y1, center.z + s1 * top_r)
		var mid_a: float = (a0 + a1) * 0.5
		var out_n: Vector3 = Vector3(cos(mid_a), (bot_r - top_r) / maxf(0.05, h), sin(mid_a)).normalized()
		if top_r > 0.004:
			_add_quad_outward(st, b0, t0, t1, b1, out_n, col)
			if cap_top:
				_add_tri_outward(st, Vector3(center.x, y1, center.z), t0, t1, Vector3.UP, col.lightened(0.08))
		else:
			_add_tri_outward(st, b0, Vector3(center.x, y1, center.z), b1, out_n, col)
		if cap_bot and bot_r > 0.004:
			_add_tri_outward(st, Vector3(center.x, y0, center.z), b1, b0, Vector3.DOWN, col.darkened(0.15))


func _setup_camera_and_lights() -> void:
	camera = Camera3D.new()
	camera.name = "ArenaCamera"
	camera.fov = CAM_FOV
	camera.near = 1.0
	camera.far = 260.0
	add_child(camera)
	camera.position = CAM_BASE_POS
	camera.look_at(CAM_LOOK_TARGET, Vector3.UP)

	# Keep BG_COLOR (zero gl_compatibility ProceduralSkyMaterial cubemap leaks!)
	env_res = Environment.new()
	env_res.background_mode = Environment.BG_COLOR
	env_res.background_color = Color(0.36, 0.72, 0.98)
	env_res.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env_res.ambient_light_color = Color(0.84, 0.90, 1.00)
	env_res.ambient_light_energy = 0.24
	env_res.fog_enabled = false

	world_env = WorldEnvironment.new()
	world_env.name = "ArenaEnvironment"
	world_env.environment = env_res
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.name = "SunLight"
	sun_light.rotation_degrees = Vector3(-52.0, 26.0, 0.0)
	sun_light.light_energy = 1.05
	sun_light.light_color = Color(1.0, 0.96, 0.86)
	sun_light.shadow_enabled = true
	sun_light.shadow_bias = 0.05
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun_light.directional_shadow_max_distance = 76.0
	add_child(sun_light)

	fill_light = DirectionalLight3D.new()
	fill_light.name = "FillLight"
	fill_light.rotation_degrees = Vector3(-30.0, -145.0, 0.0)
	fill_light.light_energy = 0.22
	fill_light.light_color = Color(0.72, 0.88, 1.0)
	fill_light.shadow_enabled = false
	add_child(fill_light)


func _setup_environment_world() -> void:
	# 1. Golden-Hour Cartesian Sky Dome (1 DC, zero cubemap leaks)
	var dome_mesh: SphereMesh = SphereMesh.new()
	dome_mesh.radius = 155.0
	dome_mesh.height = 310.0
	dome_mesh.radial_segments = 24
	dome_mesh.rings = 14
	_owned_meshes.append(dome_mesh)

	sky_mat = _make_shader_mat("""
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never;

uniform vec3 u_zenith = vec3(0.11, 0.44, 0.86);
uniform vec3 u_mid = vec3(0.36, 0.72, 0.98);
uniform vec3 u_horizon = vec3(1.00, 0.82, 0.58);
uniform vec3 u_sun_col = vec3(1.00, 0.96, 0.86);
uniform float u_time = 0.0;

varying vec3 v_dir;

void vertex() {
	v_dir = normalize(VERTEX);
}

void fragment() {
	vec3 d = normalize(v_dir);
	float h = clamp(d.y * 1.18 + 0.14, 0.0, 1.0);
	vec3 sky = mix(u_horizon, u_mid, smoothstep(0.0, 0.34, h));
	sky = mix(sky, u_zenith, smoothstep(0.28, 0.88, h));

	// Golden-hour sun disc + atmospheric halo
	vec3 sun_d = normalize(vec3(0.38, 0.28, -0.88));
	float sdot = max(dot(d, sun_d), 0.0);
	float halo = pow(sdot, 6.0) * 0.42 + pow(sdot, 42.0) * 0.55;
	float disc = smoothstep(0.994, 0.9985, sdot) * 0.9;
	sky += u_sun_col * (halo + disc);

	// Soft stylized golden-hour cloud bands
	float az = atan(d.x, -d.z);
	float cband = sin(az * 4.5 + u_time * 0.04) * cos(d.y * 18.0 - 1.2) + sin(az * 9.0 - u_time * 0.03) * 0.45;
	float cmask = smoothstep(0.45, 0.95, cband) * smoothstep(0.04, 0.18, h) * smoothstep(0.56, 0.22, h);
	sky = mix(sky, mix(u_horizon, vec3(1.0, 0.98, 0.94), 0.72), cmask * 0.45);

	ALBEDO = sky;
}
""")
	sky_dome_inst = MeshInstance3D.new()
	sky_dome_inst.name = "GoldenHourSkyDome"
	sky_dome_inst.mesh = dome_mesh
	sky_dome_inst.material_override = sky_mat
	sky_dome_inst.position = Vector3(0.0, -4.0, -12.0)
	sky_dome_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky_dome_inst)

	# 2. Shimmering Azure River Canyon (1 DC)
	var river_mesh: PlaneMesh = PlaneMesh.new()
	river_mesh.size = Vector2(210.0, 240.0)
	_owned_meshes.append(river_mesh)

	river_mat = _make_shader_mat("""
shader_type spatial;
render_mode unshaded, cull_back;

uniform vec3 u_river_deep = vec3(0.07, 0.44, 0.78);
uniform vec3 u_river_bright = vec3(0.24, 0.78, 0.96);
uniform vec3 u_horizon = vec3(1.00, 0.82, 0.58);
uniform float u_time = 0.0;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world_pos.xz;
	// Organic flowing sunlit river currents toward +Z beneath viaduct (zero dot grid!)
	float warp = sin(p.y * 0.13 - u_time * 1.35) * 1.9 + cos(p.y * 0.07 + p.x * 0.09 - u_time * 0.8) * 1.1;
	float flow1 = sin((p.x + warp) * 0.44);
	float flow2 = sin((p.x - warp * 0.65) * 0.78 - p.y * 0.11 + u_time * 1.6);
	float ripple = smoothstep(0.15, 0.92, (flow1 * 0.58 + flow2 * 0.42) * 0.5 + 0.5);

	// Silky sunlit water ribbons curving along the river current
	float streak_a = sin((p.x + warp * 0.95) * 0.92);
	float streak_b = sin((p.x - warp * 0.55) * 1.35 + p.y * 0.08 - u_time * 1.4);
	float foam = (smoothstep(0.84, 0.98, streak_a) * 0.45 + smoothstep(0.88, 0.99, streak_b) * 0.30);

	// Whitewater foam hugging viaduct stone piers & canyon banks
	float pier_dist = min(abs(abs(p.x) - 10.6), 99.0);
	float pier_foam = smoothstep(2.1, 0.15, pier_dist) * smoothstep(25.0, 14.0, abs(p.y)) * (0.42 + 0.30 * sin(p.y * 0.75 - u_time * 3.8));

	// Soft elongated golden sunlight shimmer (not regular dots!)
	float sun_band = sin(p.x * 0.32 + p.y * 0.18 - u_time * 1.7) * sin(p.x * 0.53 - p.y * 0.27 + u_time * 1.2);
	float shimmer = smoothstep(0.68, 0.96, sun_band) * 0.24;

	vec3 col = mix(u_river_deep, u_river_bright, 0.34 + ripple * 0.52);
	col = mix(col, vec3(0.82, 0.96, 1.00), clamp(foam + pier_foam, 0.0, 0.78));
	col += vec3(1.0, 0.93, 0.72) * shimmer;

	// Atmospheric golden-hour horizon mist in far distance
	float dist_mist = smoothstep(-28.0, -96.0, v_world_pos.z);
	col = mix(col, mix(u_horizon, vec3(0.50, 0.80, 0.98), 0.42), dist_mist * 0.78);

	ALBEDO = col;
}
""")
	river_inst = MeshInstance3D.new()
	river_inst.name = "AzureRiverCanyon"
	river_inst.mesh = river_mesh
	river_inst.material_override = river_mat
	river_inst.position = Vector3(0.0, -8.5, -24.0)
	river_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(river_inst)

	# 3. Sculpted Sunlit Canyon Cliffs + Viaduct Stone Arches + Distant Kingdom Backdrop (1 DC merged mesh!)
	canyon_mat = _make_shader_mat("""
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

uniform vec3 u_sun_dir = vec3(0.42, 0.80, 0.42);
uniform vec3 u_horizon = vec3(1.00, 0.82, 0.58);
uniform vec3 u_tint = vec3(1.0, 1.0, 1.0);

varying vec3 v_world_normal;
varying vec3 v_world_pos;

void vertex() {
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(v_world_normal);
	vec3 l = normalize(u_sun_dir);
	float ndl = dot(n, l);
	float band = smoothstep(-0.2, 0.0, ndl) * 0.36 + smoothstep(0.35, 0.52, ndl) * 0.24 + 0.46;
	vec3 hemi = mix(vec3(0.70, 0.78, 0.94), vec3(1.06, 1.01, 0.92), n.y * 0.5 + 0.5);
	vec3 col = COLOR.rgb * u_tint * band * hemi;

	// Soft golden-blue atmospheric perspective for distant canyon mountains & castle
	float mist = smoothstep(-24.0, -76.0, v_world_pos.z);
	col = mix(col, mix(u_horizon, vec3(0.48, 0.74, 0.96), 0.55), mist * 0.52);
	ALBEDO = col;
}
""")
	var canyon_mesh: ArrayMesh = _build_canyon_and_viaduct_mesh()
	_owned_meshes.append(canyon_mesh)
	canyon_inst = MeshInstance3D.new()
	canyon_inst.name = "CanyonViaductWorld"
	canyon_inst.mesh = canyon_mesh
	canyon_inst.material_override = canyon_mat
	canyon_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(canyon_inst)

	# 4. Stylized Sunlit Pine Trees Flanking Both Canyon Cliffs (1 DC MultiMesh!)
	pine_mat = _make_shader_mat("""
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

uniform vec3 u_sun_dir = vec3(0.42, 0.80, 0.42);
uniform vec3 u_horizon = vec3(1.00, 0.82, 0.58);
uniform float u_time = 0.0;

varying vec3 v_world_normal;
varying vec3 v_world_pos;

void vertex() {
	vec3 v = VERTEX;
	// Gentle canyon breeze sway at tree tops
	float sway = sin(u_time * 1.9 + float(INSTANCE_ID) * 1.3) * 0.14 * max(0.0, v.y - 0.6);
	v.x += sway;
	VERTEX = v;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_world_pos = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(v_world_normal);
	vec3 l = normalize(u_sun_dir);
	float ndl = dot(n, l);
	float band = smoothstep(-0.15, 0.05, ndl) * 0.40 + smoothstep(0.35, 0.50, ndl) * 0.22 + 0.44;
	vec3 col = COLOR.rgb * band;
	float mist = smoothstep(-28.0, -76.0, v_world_pos.z);
	col = mix(col, mix(u_horizon, vec3(0.48, 0.74, 0.96), 0.55), mist * 0.48);
	ALBEDO = col;
}
""")
	var pine_mesh: ArrayMesh = _build_pine_tree_mesh()
	_owned_meshes.append(pine_mesh)
	pine_mmi = _make_multimesh(pine_mesh, MAX_PINE_TREES, pine_mat, false, "CanyonPinesMMI")
	pine_mm = pine_mmi.multimesh
	pine_mmi.custom_aabb = AABB(Vector3(-60.0, -12.0, -75.0), Vector3(120.0, 40.0, 115.0))
	_populate_pine_trees()


func _build_canyon_and_viaduct_mesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var stone_warm: Color = Color(0.78, 0.73, 0.64)
	var stone_mid: Color = Color(0.66, 0.61, 0.54)
	var stone_dark: Color = Color(0.50, 0.47, 0.43)
	var stone_cap: Color = Color(0.88, 0.84, 0.75)
	var gold_trim: Color = Color(0.95, 0.76, 0.24)
	var rock_warm: Color = Color(0.64, 0.54, 0.44)
	var rock_deep: Color = Color(0.48, 0.42, 0.36)
	var grass_top: Color = Color(0.22, 0.68, 0.34)
	var grass_bright: Color = Color(0.32, 0.78, 0.38)
	var mountain_col: Color = Color(0.46, 0.62, 0.76)
	var mountain_snow: Color = Color(0.88, 0.93, 0.98)
	var castle_stone: Color = Color(0.56, 0.64, 0.74)
	var castle_roof: Color = Color(0.24, 0.46, 0.76)
	var castle_window: Color = Color(1.0, 0.88, 0.46)

	# --- A. Viaduct Stone Under-Deck Masonry Apron & Plunging River Piers ---
	# Thick stone bridge slab fascia (front & back overhangs)
	_add_box_part(st, Vector3(0.0, -0.78, 19.05), Vector3(22.4, 1.35, 0.9), stone_mid)
	_add_box_part(st, Vector3(0.0, -0.78, -18.75), Vector3(22.4, 1.35, 0.9), stone_mid)
	# Under-bridge dark arch soffit beam
	_add_box_part(st, Vector3(0.0, -1.65, 0.0), Vector3(20.6, 1.1, 37.8), stone_dark)

	# 4 Pairs of sturdy viaduct stone piers plunging into the azure river!
	var pier_zs: Array[float] = [-16.8, -5.6, 5.6, 17.6]
	for pz in pier_zs:
		for side in [-1.0, 1.0]:
			var px: float = side * 9.8
			_add_box_part(st, Vector3(px, -5.2, pz), Vector3(2.8, 7.6, 2.8), stone_mid)
			_add_box_part(st, Vector3(px, -8.3, pz), Vector3(3.4, 1.4, 3.4), stone_dark)
			_add_box_part(st, Vector3(px, -1.5, pz), Vector3(3.1, 0.7, 3.1), stone_warm)
	# Front center viaduct arch pillars visible beneath bottom edge
	_add_box_part(st, Vector3(-5.2, -5.6, 18.6), Vector3(2.4, 7.0, 1.8), stone_mid)
	_add_box_part(st, Vector3(5.2, -5.6, 18.6), Vector3(2.4, 7.0, 1.8), stone_mid)
	_add_box_part(st, Vector3(0.0, -2.2, 18.6), Vector3(8.4, 1.2, 1.5), stone_dark)

	# --- B. Crenellated Sunlit Stone Parapets Along Both Viaduct Edges ---
	var left_px: float = to_3d_x(SwarmEngine.ARENA_LEFT) - 0.72
	var right_px: float = to_3d_x(SwarmEngine.ARENA_RIGHT) + 0.72
	for side in [-1.0, 1.0]:
		var px: float = left_px if side < 0.0 else right_px
		# Continuous bevelled stone parapet wall
		_add_box_part(st, Vector3(px, 0.42, 0.0), Vector3(1.15, 0.96, 37.8), stone_warm)
		_add_box_part(st, Vector3(px, 0.94, 0.0), Vector3(1.30, 0.18, 38.0), stone_cap)
		# Inner royal golden-bronze curb strip
		_add_box_part(st, Vector3(px - side * 0.56, 0.18, 0.0), Vector3(0.14, 0.24, 37.2), gold_trim)
		# Crenellated stone merlons + buttress posts every 4.6 units
		for m_idx in range(8):
			var mz: float = -16.1 + float(m_idx) * 4.6
			_add_box_part(st, Vector3(px + side * 0.08, 1.28, mz), Vector3(1.22, 0.62, 1.55), stone_warm)
			_add_box_part(st, Vector3(px + side * 0.08, 1.64, mz), Vector3(1.36, 0.16, 1.70), stone_cap)
			# Outer parapet stone corbel
			_add_box_part(st, Vector3(px + side * 0.72, -0.35, mz), Vector3(0.65, 1.55, 1.15), stone_mid)

	# --- C. Sculpted Sunlit Emerald Canyon Cliffs Flanking Left & Right (tapered natural rock mesas visible in 480x854!) ---
	var cliff_specs: Array[Array] = [
		# [x, z, bot_r, top_r, height] — natural tapered hexagonal canyon outcrops with emerald grass crowns!
		[-18.2, -19.5, 6.2, 4.6, 11.2],
		[18.2, -18.5, 6.2, 4.6, 11.6],
		[-19.5, -5.5, 5.8, 4.2, 9.6],
		[19.5, -4.5, 5.8, 4.2, 9.8],
		[-18.8, 8.5, 5.4, 3.8, 8.6],
		[18.8, 9.5, 5.4, 3.8, 8.8],
		[-26.5, -31.0, 9.8, 7.2, 16.5],
		[26.5, -30.0, 9.8, 7.2, 17.0],
		[-27.0, -11.5, 8.6, 6.4, 14.2],
		[27.0, -10.5, 8.6, 6.4, 14.5],
	]
	for spec in cliff_specs:
		var cx: float = float(spec[0])
		var cz: float = float(spec[1])
		var br: float = float(spec[2])
		var tr: float = float(spec[3])
		var ch: float = float(spec[4])
		var base_y: float = -9.2
		var top_y: float = base_y + ch
		_add_tapered_prism(st, Vector3(cx, base_y, cz), br * 1.12, br * 0.96, 2.8, 7, rock_deep, false, false)
		_add_tapered_prism(st, Vector3(cx, base_y + 2.6, cz), br * 0.96, tr, ch - 3.2, 7, rock_warm, false, false)
		_add_tapered_prism(st, Vector3(cx, top_y - 0.85, cz), tr * 1.06, tr * 0.94, 1.05, 7, grass_top, true, false)
		_add_tapered_prism(st, Vector3(cx + (1.2 if cx > 0.0 else -1.2), top_y + 0.15, cz - 0.8), tr * 0.72, tr * 0.56, 0.85, 7, grass_bright, true, false)

	# --- D. Distant Sunlit Kingdom Citadel & Alpine Peaks Framing Upper Horizon (leaving vibrant golden sky visible!) ---
	_add_tapered_prism(st, Vector3(-24.0, -9.0, -60.0), 19.0, 1.4, 28.0, 6, mountain_col)
	_add_tapered_prism(st, Vector3(-24.0, 13.5, -60.0), 5.2, 0.3, 6.2, 6, mountain_snow, false, false)
	_add_tapered_prism(st, Vector3(24.0, -9.0, -59.0), 19.5, 1.4, 29.0, 6, mountain_col)
	_add_tapered_prism(st, Vector3(24.0, 14.2, -59.0), 5.4, 0.3, 6.4, 6, mountain_snow, false, false)
	_add_tapered_prism(st, Vector3(0.0, -9.0, -72.0), 25.0, 1.8, 31.0, 6, mountain_col.lightened(0.06))
	_add_tapered_prism(st, Vector3(0.0, 16.0, -72.0), 6.5, 0.4, 6.8, 6, mountain_snow, false, false)

	# Distant sunlit royal citadel across the far river gorge (lowered so golden-hour sky & clouds shine above!)
	var kz: float = -45.5
	var ky: float = -5.8
	_add_box_part(st, Vector3(0.0, ky + 3.4, kz), Vector3(15.0, 8.6, 4.6), castle_stone)
	_add_box_part(st, Vector3(-15.5, ky + 1.8, kz + 2.8), Vector3(13.5, 5.6, 3.6), castle_stone.darkened(0.06))
	_add_box_part(st, Vector3(15.5, ky + 1.8, kz + 2.8), Vector3(13.5, 5.6, 3.6), castle_stone.darkened(0.06))
	var tower_specs: Array[Array] = [
		[-7.6, ky + 0.6, kz + 0.8, 2.1, 10.6, 4.4],
		[7.6, ky + 0.6, kz + 0.8, 2.1, 10.6, 4.4],
		[0.0, ky + 2.2, kz - 1.4, 2.5, 12.0, 5.0],
		[-21.0, ky - 0.4, kz + 3.8, 2.4, 8.8, 4.0],
		[21.0, ky - 0.4, kz + 3.8, 2.4, 8.8, 4.0],
	]
	for ts in tower_specs:
		var tx: float = float(ts[0])
		var ty: float = float(ts[1])
		var tz: float = float(ts[2])
		var tr: float = float(ts[3])
		var th: float = float(ts[4])
		var rh: float = float(ts[5])
		_add_tapered_prism(st, Vector3(tx, ty - 2.0, tz), tr, tr * 0.94, th, 8, castle_stone.lightened(0.04))
		_add_tapered_prism(st, Vector3(tx, ty - 2.0 + th, tz), tr * 1.18, 0.0, rh, 8, castle_roof, false, true)
		# Warm sunlit lantern window slit
		_add_box_part(st, Vector3(tx, ty + th * 0.42, tz + tr * 0.92), Vector3(0.65, 1.35, 0.35), castle_window)

	return st.commit()


func _build_pine_tree_mesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trunk: Color = Color(0.44, 0.28, 0.16)
	var leaf_dark: Color = Color(0.11, 0.48, 0.24)
	var leaf_mid: Color = Color(0.16, 0.60, 0.28)
	var leaf_top: Color = Color(0.26, 0.72, 0.32)
	_add_tapered_prism(st, Vector3(0.0, 0.0, 0.0), 0.32, 0.22, 1.15, 6, trunk)
	_add_tapered_prism(st, Vector3(0.0, 0.95, 0.0), 1.45, 0.0, 1.85, 7, leaf_dark, false, true)
	_add_tapered_prism(st, Vector3(0.0, 1.95, 0.0), 1.18, 0.0, 1.65, 7, leaf_mid, false, true)
	_add_tapered_prism(st, Vector3(0.0, 2.85, 0.0), 0.85, 0.0, 1.45, 7, leaf_top, false, true)
	return st.commit()


func _populate_pine_trees() -> void:
	# Carefully placed sunlit pine clusters ON the visible emerald canyon mesas flanking the viaduct!
	var placements: Array[Array] = [
		# Left cliff visible portrait edge (x = -15.4..-26.0)
		[-16.0, 2.1, -17.5, 1.32], [-18.6, 2.9, -20.5, 1.52], [-15.8, 2.1, -22.2, 1.18],
		[-16.8, 0.5, -4.2, 1.24], [-19.4, 1.3, -6.5, 1.42], [-17.4, 0.5, -8.5, 1.12],
		[-16.4, -0.5, 7.2, 1.16], [-18.8, 0.3, 9.2, 1.32], [-16.6, -0.5, 11.4, 1.04],
		[-22.2, 7.4, -27.5, 1.55], [-25.8, 8.2, -31.2, 1.72], [-21.5, 7.4, -33.6, 1.45],
		[-23.0, 5.1, -10.0, 1.44], [-26.2, 5.9, -12.8, 1.58], [-22.6, 5.1, -14.8, 1.30],
		[-19.6, 2.1, -16.2, 1.26], [-21.8, 0.5, -3.0, 1.34], [-20.5, -0.5, 6.2, 1.18],
		[-28.5, 7.4, -28.0, 1.62], [-29.0, 5.1, -8.5, 1.48], [-24.0, 7.4, -36.5, 1.50],
		[-20.8, 2.9, -23.5, 1.38],
		# Right cliff visible portrait edge (x = +15.4..+26.0)
		[16.0, 2.5, -16.5, 1.34], [18.6, 3.3, -19.5, 1.54], [15.8, 2.5, -21.2, 1.20],
		[16.8, 0.7, -3.2, 1.26], [19.4, 1.5, -5.5, 1.44], [17.4, 0.7, -7.5, 1.14],
		[16.4, -0.3, 8.2, 1.18], [18.8, 0.5, 10.2, 1.34], [16.6, -0.3, 12.2, 1.06],
		[22.2, 7.9, -26.5, 1.58], [25.8, 8.7, -30.2, 1.75], [21.5, 7.9, -32.6, 1.48],
		[23.0, 5.4, -9.0, 1.46], [26.2, 6.2, -11.8, 1.60], [22.6, 5.4, -13.8, 1.32],
		[19.6, 2.5, -15.2, 1.28], [21.8, 0.7, -2.0, 1.36], [20.5, -0.3, 7.2, 1.20],
		[28.5, 7.9, -27.0, 1.64], [29.0, 5.4, -7.5, 1.50], [24.0, 7.9, -35.5, 1.52],
		[20.8, 3.3, -22.5, 1.40],
	]
	var cnt: int = mini(placements.size(), MAX_PINE_TREES)
	for i in range(cnt):
		var p: Array = placements[i]
		var sc: float = float(p[3])
		var rot_y: float = float(i) * 1.17
		var b: Basis = Basis.IDENTITY.rotated(Vector3.UP, rot_y).scaled(Vector3(sc, sc * (0.94 + float(i % 3) * 0.08), sc))
		pine_mm.set_instance_transform(i, Transform3D(b, Vector3(float(p[0]), float(p[1]), float(p[2]))))
		var tint: float = 0.90 + float(i % 4) * 0.06
		pine_mm.set_instance_color(i, Color(tint, tint * 1.03, tint * 0.96))
	pine_mm.visible_instance_count = cnt


func _setup_deck_and_aim_ribbon() -> void:
	# 1. Warm Sunlit Bevelled Stone Flagstone Viaduct Bridge Deck (1 DC, receives directional shadow!)
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(21.4, 37.2)
	_owned_meshes.append(plane)

	deck_mat = _make_shader_mat("""
shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform vec3 u_stone_a = vec3(0.84, 0.81, 0.73);
uniform vec3 u_stone_b = vec3(0.77, 0.73, 0.65);
uniform vec3 u_accent = vec3(0.18, 0.78, 1.00);
uniform float u_shield_flash = 0.0;
uniform float u_time = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	// Staggered running-bond stone flagstones across the viaduct bridge
	float cols = 8.0;
	float rows = 26.0;
	float row_id = floor(UV.y * rows);
	float offset = mod(row_id, 2.0) * 0.5;
	vec2 tile_uv = vec2(UV.x * cols + offset, UV.y * rows);
	vec2 cell = floor(tile_uv);
	vec2 f = fract(tile_uv);

	// Crisp bevelled stone mortar grooves
	float gx = smoothstep(0.0, 0.045, f.x) * smoothstep(0.0, 0.045, 1.0 - f.x);
	float gy = smoothstep(0.0, 0.075, f.y) * smoothstep(0.0, 0.075, 1.0 - f.y);
	float tile_mask = gx * gy;

	// Subtle warm per-flagstone variation
	float rnd = hash21(cell);
	vec3 stone = mix(u_stone_a, u_stone_b, rnd);
	// Subtle sunlit top-left bevel highlight on each stone slab
	float bevel_hi = smoothstep(0.75, 0.94, 1.0 - f.y) * 0.04 + smoothstep(0.80, 0.95, 1.0 - f.x) * 0.02;
	stone += vec3(bevel_hi);
	// Crisp warm slate mortar groove color so flagstones read richly!
	vec3 mortar = u_stone_b * 0.62;
	vec3 col = mix(mortar, stone, tile_mask);

	// Subtle golden royal lane guides down left/right thirds
	float lane_l = smoothstep(0.013, 0.002, abs(UV.x - 0.34));
	float lane_r = smoothstep(0.013, 0.002, abs(UV.x - 0.66));
	float lane_fade = smoothstep(0.06, 0.14, UV.y) * smoothstep(0.92, 0.84, UV.y);
	col = mix(col, vec3(0.86, 0.72, 0.34), (lane_l + lane_r) * lane_fade * 0.45);

	// Subtle parapet edge AO darkening so foreground troops pop cleanly
	float edge_ao = smoothstep(0.0, 0.08, UV.x) * smoothstep(0.0, 0.08, 1.0 - UV.x);
	col *= mix(0.74, 1.0, edge_ao);

	// Glowing defense shield strip near cannon (UV.y ~ 0.91)
	float shield_band = smoothstep(0.012, 0.002, abs(UV.y - 0.905));
	vec3 shield_c = mix(vec3(0.14, 0.82, 1.0), vec3(1.0, 0.28, 0.36), u_shield_flash);
	float pulse = 0.78 + 0.22 * sin(u_time * 6.0);
	col = mix(col, shield_c, shield_band * 0.68 * pulse);

	ALBEDO = col;
	ROUGHNESS = 0.90;
	METALLIC = 0.02;
}

void light() {
	float ndl = max(dot(NORMAL, LIGHT), 0.0);
	float shadow = mix(0.62, 1.0, ATTENUATION);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * (0.34 + ndl * 0.34) * shadow;
}
""")
	deck_mesh_inst = MeshInstance3D.new()
	deck_mesh_inst.name = "ViaductStoneDeck"
	deck_mesh_inst.mesh = plane
	deck_mesh_inst.material_override = deck_mat
	deck_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(deck_mesh_inst)

	# 2. Glowing Translucent Floor Aim Ribbon Projecting Forward From Cannon (1 DC)
	var ribbon_mesh: PlaneMesh = PlaneMesh.new()
	ribbon_mesh.size = Vector2(2.35, 25.0)
	_owned_meshes.append(ribbon_mesh)

	aim_ribbon_mat = _make_shader_mat("""
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform vec3 u_color = vec3(0.22, 0.92, 1.00);
uniform float u_time = 0.0;
uniform float u_intensity = 0.82;

void fragment() {
	// UV.y = 1.0 near cannon (+Z), UV.y = 0.0 far down bridge (-Z)
	float dist_from_cannon = 1.0 - UV.y;
	float fade = smoothstep(0.0, 0.05, dist_from_cannon) * smoothstep(1.0, 0.14, dist_from_cannon);

	// Crisp forward-marching glowing chevron arrows (>>>)
	float x_abs = abs(UV.x - 0.5) * 2.0;
	float chev_phase = fract(dist_from_cannon * 10.5 - u_time * 3.8 + x_abs * 0.42);
	float chev = smoothstep(0.0, 0.14, chev_phase) * smoothstep(0.42, 0.20, chev_phase);
	float inside_chev = smoothstep(0.92, 0.72, x_abs);

	// Clean thin side rails along the aim lane
	float side_rail = smoothstep(0.10, 0.02, abs(x_abs - 0.82)) * 0.65;

	// Soft glowing center wash
	float wash = (1.0 - x_abs * x_abs) * 0.16;

	float alpha = clamp((chev * inside_chev * 0.80 + side_rail + wash) * fade * u_intensity, 0.0, 0.92);
	vec3 col = mix(u_color, vec3(1.0, 0.99, 0.95), chev * inside_chev * 0.45);
	ALBEDO = col * 1.18;
	ALPHA = alpha;
}
""")
	aim_ribbon_inst = MeshInstance3D.new()
	aim_ribbon_inst.name = "CannonAimRibbon"
	aim_ribbon_inst.mesh = ribbon_mesh
	aim_ribbon_inst.material_override = aim_ribbon_mat
	aim_ribbon_inst.position = Vector3(0.0, 0.065, 2.0)
	aim_ribbon_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(aim_ribbon_inst)


func _make_multimesh(mesh: Mesh, capacity: int, mat: Material, cast_shadows: bool, node_name: String) -> MultiMeshInstance3D:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = capacity
	mm.visible_instance_count = 0
	_owned_multimeshes.append(mm)

	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-28.0, -6.0, -32.0), Vector3(56.0, 22.0, 64.0))
	add_child(mmi)
	return mmi


# Stylized Heroic Blue Royal Knight Warrior Mesh (faces -Z toward enemy fortress!)
func _build_royal_knight_mesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var armor: Color = Color(1.0, 1.0, 1.0)
	var armor_hi: Color = Color(1.16, 1.22, 1.32)
	var boot_col: Color = Color(0.32, 0.36, 0.46)
	var crest_white: Color = Color(1.55, 1.60, 1.72)
	var shield_trim: Color = Color(1.38, 1.46, 1.62)
	var sword_steel: Color = Color(1.48, 1.54, 1.65)
	var visor_dark: Color = Color(0.18, 0.24, 0.38)

	# Chunky boots / marching legs (y < 0.36 so vertex shader swings them!)
	_add_box_part(st, Vector3(-0.16, 0.16, 0.0), Vector3(0.20, 0.32, 0.24), boot_col)
	_add_box_part(st, Vector3(0.16, 0.16, 0.0), Vector3(0.20, 0.32, 0.24), boot_col)

	# Broad heroic armored torso & waist
	_add_box_part(st, Vector3(0.0, 0.56, 0.0), Vector3(0.56, 0.50, 0.38), armor)
	# Shoulder pauldrons (chunky heroic V-silhouette!)
	_add_box_part(st, Vector3(-0.34, 0.72, 0.0), Vector3(0.22, 0.24, 0.34), armor_hi)
	_add_box_part(st, Vector3(0.34, 0.72, 0.0), Vector3(0.22, 0.24, 0.34), armor_hi)

	# Royal Knight Helmet (octagonal crown + visor + bold white crest plume!)
	_add_tapered_prism(st, Vector3(0.0, 0.80, 0.0), 0.26, 0.22, 0.36, 8, armor_hi)
	_add_box_part(st, Vector3(0.0, 0.96, -0.22), Vector3(0.26, 0.10, 0.08), visor_dark)
	# Iconic white bouncing crest plume ridge running front-to-back on helmet
	_add_box_part(st, Vector3(0.0, 1.24, 0.02), Vector3(0.13, 0.26, 0.48), crest_white)
	_add_box_part(st, Vector3(0.0, 1.15, 0.24), Vector3(0.12, 0.22, 0.16), crest_white)

	# Left-hand bevelled royal kite shield
	_add_box_part(st, Vector3(-0.42, 0.56, -0.18), Vector3(0.12, 0.52, 0.42), shield_trim)
	_add_box_part(st, Vector3(-0.46, 0.56, -0.18), Vector3(0.06, 0.34, 0.24), armor)

	# Right-hand raised gleaming broadsword
	var sw_rot: Basis = Basis.IDENTITY.rotated(Vector3.RIGHT, -0.45)
	_add_box_part(st, Vector3(0.42, 0.78, -0.22), Vector3(0.10, 0.58, 0.10), sword_steel, sw_rot)
	_add_box_part(st, Vector3(0.42, 0.56, -0.12), Vector3(0.24, 0.08, 0.10), shield_trim, sw_rot)

	return st.commit()


# Stylized Crimson Marauder Raider Mesh (faces +Z toward player cannon, horned helmet + war-axe!)
func _build_crimson_raider_mesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var armor: Color = Color(1.0, 1.0, 1.0)
	var armor_dark: Color = Color(0.56, 0.34, 0.36)
	var boot_iron: Color = Color(0.26, 0.20, 0.24)
	var horn_ivory: Color = Color(1.48, 1.38, 1.08)
	var axe_iron: Color = Color(1.18, 1.12, 1.18)

	# Aggressive wide-stance dark iron boots
	_add_box_part(st, Vector3(-0.18, 0.16, 0.0), Vector3(0.22, 0.32, 0.26), boot_iron)
	_add_box_part(st, Vector3(0.18, 0.16, 0.0), Vector3(0.22, 0.32, 0.26), boot_iron)

	# Heavy hunched raider torso & spiked pauldrons
	_add_box_part(st, Vector3(0.0, 0.56, 0.02), Vector3(0.60, 0.50, 0.42), armor)
	_add_box_part(st, Vector3(-0.36, 0.74, 0.0), Vector3(0.24, 0.26, 0.36), armor_dark)
	_add_box_part(st, Vector3(0.36, 0.74, 0.0), Vector3(0.24, 0.26, 0.36), armor_dark)

	# Horned Marauder Helmet (distinct silhouette from royal knights!)
	_add_tapered_prism(st, Vector3(0.0, 0.80, 0.02), 0.27, 0.21, 0.36, 8, armor)
	# Twin outward-curving bright ivory Viking horns
	var horn_l: Basis = Basis.IDENTITY.rotated(Vector3.FORWARD, 0.65)
	var horn_r: Basis = Basis.IDENTITY.rotated(Vector3.FORWARD, -0.65)
	_add_box_part(st, Vector3(-0.30, 1.14, 0.04), Vector3(0.12, 0.34, 0.12), horn_ivory, horn_l)
	_add_box_part(st, Vector3(0.30, 1.14, 0.04), Vector3(0.12, 0.34, 0.12), horn_ivory, horn_r)

	# Heavy raised war-axe in right hand
	var axe_rot: Basis = Basis.IDENTITY.rotated(Vector3.RIGHT, 0.42)
	_add_box_part(st, Vector3(-0.44, 0.74, 0.18), Vector3(0.09, 0.60, 0.09), boot_iron, axe_rot)
	_add_box_part(st, Vector3(-0.44, 0.96, 0.28), Vector3(0.12, 0.26, 0.34), axe_iron, axe_rot)

	return st.commit()


# Massive 2.2x Golden Colossus Champion Mesh (radiant winged crown-helm + giant greatsword!)
func _build_colossus_mesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var gold: Color = Color(1.0, 1.0, 1.0)
	var gold_bright: Color = Color(1.32, 1.24, 0.92)
	var royal_blue: Color = Color(0.24, 0.62, 1.25)
	var crown_glow: Color = Color(1.65, 1.52, 1.05)
	var blade_glow: Color = Color(1.55, 1.62, 1.75)

	# Titan armored greaves
	_add_box_part(st, Vector3(-0.36, 0.34, 0.0), Vector3(0.46, 0.68, 0.54), royal_blue)
	_add_box_part(st, Vector3(0.36, 0.34, 0.0), Vector3(0.46, 0.68, 0.54), royal_blue)

	# Massive armored torso & radiant chestplate emblem
	_add_box_part(st, Vector3(0.0, 1.22, 0.0), Vector3(1.28, 1.12, 0.88), gold)
	_add_box_part(st, Vector3(0.0, 1.28, -0.44), Vector3(0.68, 0.64, 0.16), royal_blue)

	# Giant ornate golden shoulder pauldrons with winged fins
	_add_box_part(st, Vector3(-0.84, 1.56, 0.0), Vector3(0.56, 0.58, 0.78), gold_bright)
	_add_box_part(st, Vector3(0.84, 1.56, 0.0), Vector3(0.56, 0.58, 0.78), gold_bright)
	_add_box_part(st, Vector3(-1.02, 1.92, 0.05), Vector3(0.20, 0.42, 0.52), crown_glow, Basis.IDENTITY.rotated(Vector3.FORWARD, 0.35))
	_add_box_part(st, Vector3(1.02, 1.92, 0.05), Vector3(0.20, 0.42, 0.52), crown_glow, Basis.IDENTITY.rotated(Vector3.FORWARD, -0.35))

	# Crested Golden Crown-Helm
	_add_tapered_prism(st, Vector3(0.0, 1.78, 0.0), 0.52, 0.44, 0.72, 8, gold_bright)
	_add_box_part(st, Vector3(0.0, 2.66, 0.06), Vector3(0.24, 0.52, 0.96), crown_glow)

	# Giant royal tower shield (left) & colossal radiant greatsword (right)
	_add_box_part(st, Vector3(-0.96, 1.18, -0.38), Vector3(0.24, 1.24, 0.96), royal_blue)
	_add_box_part(st, Vector3(-1.02, 1.18, -0.38), Vector3(0.16, 0.84, 0.58), crown_glow)
	var sw_rot: Basis = Basis.IDENTITY.rotated(Vector3.RIGHT, -0.40)
	_add_box_part(st, Vector3(0.96, 1.72, -0.48), Vector3(0.22, 1.55, 0.24), blade_glow, sw_rot)
	_add_box_part(st, Vector3(0.96, 1.12, -0.24), Vector3(0.62, 0.18, 0.24), crown_glow, sw_rot)

	return st.commit()


func _build_prism_mesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top: Vector3 = Vector3(0.0, 2.15, 0.0)
	var bot: Vector3 = Vector3(0.0, 0.12, 0.0)
	var mid_y: float = 1.12
	var pts: Array[Vector3] = [
		Vector3(0.0, mid_y, -1.0),
		Vector3(1.0, mid_y, 0.0),
		Vector3(0.0, mid_y, 1.0),
		Vector3(-1.0, mid_y, 0.0),
	]
	for i in range(4):
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % 4]
		var out_up: Vector3 = (a + b) * 0.5 + Vector3(0.0, 0.4, 0.0)
		var out_dn: Vector3 = (a + b) * 0.5 + Vector3(0.0, -0.4, 0.0)
		_add_tri_outward(st, top, a, b, out_up, Color(1.15, 1.22, 1.28))
		_add_tri_outward(st, bot, b, a, out_dn, Color(0.82, 0.94, 1.05))
	return st.commit()


func _create_toon_unit_material(rim_color: Color, rim_strength: float, spec_strength: float, stride_amp: float, stride_speed: float) -> ShaderMaterial:
	var mat: ShaderMaterial = _make_shader_mat("""
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

uniform vec3 u_sun_dir = vec3(0.42, 0.80, 0.42);
uniform vec3 u_rim_color = vec3(0.32, 0.90, 1.00);
uniform float u_rim_strength = 0.85;
uniform float u_spec_strength = 0.36;
uniform float u_stride_amp = 1.0;
uniform float u_stride_speed = 13.5;
uniform float u_time = 0.0;

varying vec3 v_world_normal;
varying vec3 v_world_pos;

void vertex() {
	vec3 v = VERTEX;
	if (u_stride_amp > 0.001) {
		float phase = u_time * u_stride_speed + float(INSTANCE_ID) * 1.618;
		float stride = sin(phase);
		float bounce = abs(stride);
		if (v.y < 0.36) {
			float leg_sign = v.x >= 0.0 ? 1.0 : -1.0;
			v.z += stride * 0.16 * leg_sign * u_stride_amp;
			v.y += max(0.0, stride * leg_sign) * 0.08 * u_stride_amp;
		} else {
			v.y += bounce * 0.12 * u_stride_amp;
			v.x += cos(phase) * 0.045 * clamp(v.y, 0.0, 1.2) * u_stride_amp;
		}
	}
	VERTEX = v;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_world_pos = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(v_world_normal);
	vec3 v = normalize(CAMERA_POSITION_WORLD - v_world_pos);
	vec3 l = normalize(u_sun_dir);

	float ndl = dot(n, l);
	// Crisp 3-band stylized Toon shading
	float band = smoothstep(-0.20, -0.04, ndl) * 0.38 + smoothstep(0.28, 0.44, ndl) * 0.28 + 0.42;
	vec3 hemi = mix(vec3(0.74, 0.80, 0.94), vec3(1.06, 1.03, 0.96), n.y * 0.5 + 0.5);

	// Crisp Fresnel rim light so every unit pops off the stone viaduct!
	float fresnel = pow(clamp(1.0 - max(dot(n, v), 0.0), 0.0, 1.0), 2.25);

	// Hard stylized specular highlight glint
	vec3 h = normalize(l + v);
	float spec = smoothstep(0.84, 0.92, max(dot(n, h), 0.0)) * u_spec_strength;

	vec3 lit = COLOR.rgb * band * hemi + u_rim_color * (fresnel * u_rim_strength) + vec3(1.0, 0.98, 0.92) * spec;
	ALBEDO = lit;
}
""")
	mat.set_shader_parameter("u_sun_dir", SUN_DIR.normalized())
	mat.set_shader_parameter("u_rim_color", Vector3(rim_color.r, rim_color.g, rim_color.b))
	mat.set_shader_parameter("u_rim_strength", rim_strength)
	mat.set_shader_parameter("u_spec_strength", spec_strength)
	mat.set_shader_parameter("u_stride_amp", stride_amp)
	mat.set_shader_parameter("u_stride_speed", stride_speed)
	return mat


func _setup_multimeshes() -> void:
	# 1. Structures MultiMesh (1 DC + 1 shadow pass DC on Med/High: Cannon, Fortress/Vault, Gate Pillars, Doors, Pennants, Torches)
	struct_mat = _create_toon_unit_material(Color(0.95, 0.92, 0.80), 0.28, 0.28, 0.0, 0.0)
	var box_mesh: BoxMesh = BoxMesh.new()
	box_mesh.size = Vector3(1.0, 1.0, 1.0)
	_owned_meshes.append(box_mesh)
	struct_mmi = _make_multimesh(box_mesh, MAX_STRUCT_BOXES, struct_mat, true, "StructuresMMI")
	struct_mm = struct_mmi.multimesh

	# 2. Soft Dark Radial Blob Contact Shadows MultiMesh (1 DC grounding EVERY unit, Colossus, cannon & ragdoll!)
	blob_shadow_mat = _make_shader_mat("""
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float alpha = smoothstep(1.0, 0.16, r) * 0.44 * COLOR.a;
	ALBEDO = vec3(0.07, 0.10, 0.18);
	ALPHA = alpha;
}
""")
	var shadow_plane: PlaneMesh = PlaneMesh.new()
	shadow_plane.size = Vector2(1.0, 1.0)
	_owned_meshes.append(shadow_plane)
	blob_shadow_mmi = _make_multimesh(shadow_plane, MAX_BLOB_SHADOWS, blob_shadow_mat, false, "BlobShadowsMMI")
	blob_shadow_mm = blob_shadow_mmi.multimesh

	# 3. Blue Royal Mob Soldiers (1 DC — custom crested knight warrior + sky-cyan Fresnel rim + vertex stride!)
	player_mat = _create_toon_unit_material(Color(0.32, 0.92, 1.00), 0.92, 0.36, 1.0, 14.0)
	var knight_mesh: ArrayMesh = _build_royal_knight_mesh()
	_owned_meshes.append(knight_mesh)
	player_mmi = _make_multimesh(knight_mesh, SwarmEngine.MAX_UNITS, player_mat, false, "PlayerKnightsMMI")
	player_mm = player_mmi.multimesh

	# 4. Crimson Marauder Raiders (1 DC — custom horned raider + warm orange-gold Fresnel rim + vertex stride!)
	enemy_mat = _create_toon_unit_material(Color(1.00, 0.64, 0.22), 0.88, 0.34, 1.0, 13.0)
	var raider_mesh: ArrayMesh = _build_crimson_raider_mesh()
	_owned_meshes.append(raider_mesh)
	enemy_mmi = _make_multimesh(raider_mesh, SwarmEngine.MAX_UNITS, enemy_mat, false, "EnemyRaidersMMI")
	enemy_mm = enemy_mmi.multimesh

	# 5. Massive Golden Colossus Champion (1 DC — gleaming gold + blazing white-gold Fresnel rim!)
	champ_mat = _create_toon_unit_material(Color(1.00, 0.95, 0.56), 1.12, 0.65, 0.55, 7.8)
	var colossus_mesh: ArrayMesh = _build_colossus_mesh()
	_owned_meshes.append(colossus_mesh)
	champ_mmi = _make_multimesh(colossus_mesh, MAX_CHAMPIONS, champ_mat, false, "GoldenColossusMMI")
	champ_mm = champ_mmi.multimesh

	# 6. Ballistic Spinning KO Ragdoll Tumbles (1 DC — pre-allocated zero-GC warrior tumbles!)
	ragdoll_mat = _create_toon_unit_material(Color(1.00, 0.88, 0.60), 0.72, 0.32, 0.0, 0.0)
	ragdoll_mmi = _make_multimesh(knight_mesh, MAX_RAGDOLLS, ragdoll_mat, false, "BallisticRagdollsMMI")
	ragdoll_mm = ragdoll_mmi.multimesh

	# 7. Unshaded Vibrant Spark / Shatter / Muzzle-Starburst / Rubble / Gold-Coin FX MultiMesh (1 DC)
	particle_mat = _make_shader_mat("""
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

void fragment() {
	ALBEDO = COLOR.rgb;
}
""")
	var part_box: BoxMesh = BoxMesh.new()
	part_box.size = Vector3(0.28, 0.28, 0.28)
	_owned_meshes.append(part_box)
	particle_mmi = _make_multimesh(part_box, MAX_TOTAL_PARTICLES, particle_mat, false, "ParticlesFXMMI")
	particle_mm = particle_mmi.multimesh

	# 8. Glowing Translucent Forcefield Energy Curtain Multiplier Gates (1 DC)
	gate_panel_mat = _make_shader_mat("""
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform float u_time = 0.0;

void fragment() {
	// Glowing electric energy curtain with rising scanlines + crisp border frame + golden flash!
	float scan = sin(UV.y * 28.0 - u_time * 8.5) * 0.5 + 0.5;
	float diag = sin((UV.x * 10.0 + UV.y * 8.0) - u_time * 5.0) * 0.5 + 0.5;
	float edge_x = smoothstep(0.10, 0.0, UV.x) + smoothstep(0.90, 1.0, UV.x);
	float edge_y = smoothstep(0.14, 0.0, UV.y) + smoothstep(0.86, 1.0, UV.y);
	float border = clamp(edge_x + edge_y, 0.0, 1.0);

	// Flash intensity encoded in COLOR.a (> 0.55 means active trigger pulse!)
	float base_a = clamp(COLOR.a, 0.35, 0.95);
	float flash_boost = smoothstep(0.54, 0.88, base_a);

	// Subtle dark royal-glass backing in center so crisp white x2 / x3 / +10 text pops effortlessly!
	float center_badge = smoothstep(0.46, 0.26, abs(UV.x - 0.5)) * smoothstep(0.42, 0.22, abs(UV.y - 0.5));
	vec3 base_c = mix(COLOR.rgb, vec3(1.0, 0.84, 0.22), flash_boost * 0.65);
	vec3 col = mix(base_c * (0.86 + scan * 0.22 + diag * 0.12), base_c * 0.42, center_badge * (0.58 - flash_boost * 0.22));
	col += vec3(0.92, 0.98, 1.0) * (border * 0.80 + flash_boost * 0.30);
	float alpha = clamp(0.54 + border * 0.34 + scan * 0.08 + center_badge * 0.14 + flash_boost * 0.16, 0.0, 0.82);
	ALBEDO = col;
	ALPHA = alpha;
}
""")
	gate_panel_mat.render_priority = 1
	var panel_quad: QuadMesh = QuadMesh.new()
	panel_quad.size = Vector2(1.0, 1.0)
	_owned_meshes.append(panel_quad)
	gate_panel_mmi = _make_multimesh(panel_quad, MAX_GATE_PANELS, gate_panel_mat, false, "GateForcefieldMMI")
	gate_panel_mm = gate_panel_mmi.multimesh

	# 9. Faceted Iridescent Splitter Prisms (0 DC when none on stage, 1 DC when present)
	prism_mat = _create_toon_unit_material(Color(0.50, 1.00, 1.00), 1.15, 0.85, 0.0, 0.0)
	var prism_mesh: ArrayMesh = _build_prism_mesh()
	_owned_meshes.append(prism_mesh)
	prism_mmi = _make_multimesh(prism_mesh, MAX_PRISMS, prism_mat, false, "SplitterPrismsMMI")
	prism_mm = prism_mmi.multimesh


func _setup_gate_labels() -> void:
	for i in range(MAX_GATE_LABELS):
		var lbl: Label3D = Label3D.new()
		lbl.name = "GateLabel%d" % i
		lbl.font_size = 104
		lbl.outline_size = 28
		lbl.pixel_size = 0.021
		lbl.modulate = Color(1.0, 1.0, 1.0, 1.0)
		lbl.outline_modulate = Color(0.03, 0.06, 0.14, 0.98)
		lbl.shaded = false
		lbl.no_depth_test = false
		lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lbl.render_priority = 4
		lbl.outline_render_priority = 3
		lbl.rotation_degrees = Vector3(-40.0, 0.0, 0.0)
		lbl.visible = false
		add_child(lbl)
		gate_labels.append(lbl)


func apply_biome(biome_idx: int) -> void:
	var idx: int = clampi(biome_idx, 0, BIOMES.size() - 1)
	if idx == current_biome:
		return
	current_biome = idx
	var b: Dictionary = BIOMES[idx]

	var zen: Color = b["zenith"]
	var mid: Color = b["mid"]
	var hor: Color = b["horizon"]
	var sun_c: Color = b["sun"]
	var r_deep: Color = b["river_deep"]
	var r_hi: Color = b["river_bright"]
	var st_a: Color = b["stone_a"]
	var st_b: Color = b["stone_b"]
	var acc: Color = b["accent"]

	env_res.background_color = mid
	sun_light.light_color = sun_c

	if sky_mat != null:
		sky_mat.set_shader_parameter("u_zenith", Vector3(zen.r, zen.g, zen.b))
		sky_mat.set_shader_parameter("u_mid", Vector3(mid.r, mid.g, mid.b))
		sky_mat.set_shader_parameter("u_horizon", Vector3(hor.r, hor.g, hor.b))
		sky_mat.set_shader_parameter("u_sun_col", Vector3(sun_c.r, sun_c.g, sun_c.b))
	if river_mat != null:
		river_mat.set_shader_parameter("u_river_deep", Vector3(r_deep.r, r_deep.g, r_deep.b))
		river_mat.set_shader_parameter("u_river_bright", Vector3(r_hi.r, r_hi.g, r_hi.b))
		river_mat.set_shader_parameter("u_horizon", Vector3(hor.r, hor.g, hor.b))
	if canyon_mat != null:
		canyon_mat.set_shader_parameter("u_horizon", Vector3(hor.r, hor.g, hor.b))
		var tint_v: Vector3 = Vector3(1.0, 1.0, 1.0)
		if idx == 1:
			tint_v = Vector3(1.06, 0.96, 0.86)
		elif idx == 2:
			tint_v = Vector3(0.92, 1.02, 1.08)
		elif idx == 3:
			tint_v = Vector3(1.06, 0.92, 0.88)
		canyon_mat.set_shader_parameter("u_tint", tint_v)
	if pine_mat != null:
		pine_mat.set_shader_parameter("u_horizon", Vector3(hor.r, hor.g, hor.b))
	if deck_mat != null:
		deck_mat.set_shader_parameter("u_stone_a", Vector3(st_a.r, st_a.g, st_a.b))
		deck_mat.set_shader_parameter("u_stone_b", Vector3(st_b.r, st_b.g, st_b.b))
		deck_mat.set_shader_parameter("u_accent", Vector3(acc.r, acc.g, acc.b))


func set_quality_preset(preset: int) -> void:
	quality_preset = clampi(preset, QUALITY_LOW, QUALITY_HIGH)
	var is_low: bool = (quality_preset == QUALITY_LOW)
	var is_high: bool = (quality_preset == QUALITY_HIGH)

	sun_light.shadow_enabled = not is_low
	fill_light.visible = not is_low
	env_res.glow_enabled = is_high
	if is_high:
		env_res.glow_intensity = 0.38
		env_res.glow_bloom = 0.12

	# Only StructuresMMI casts directional shadow onto stone deck (saves 4+ draw calls; units use 1-DC BlobShadowsMMI!)
	var struct_cast: int = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if is_low else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	struct_mmi.cast_shadow = struct_cast

	var rim_mult: float = 0.55 if is_low else 1.0
	if player_mat != null:
		player_mat.set_shader_parameter("u_rim_strength", 0.92 * rim_mult)
	if enemy_mat != null:
		enemy_mat.set_shader_parameter("u_rim_strength", 0.88 * rim_mult)
	if champ_mat != null:
		champ_mat.set_shader_parameter("u_rim_strength", 1.12 * rim_mult)


func get_quality_name() -> String:
	return QUALITY_NAMES[quality_preset]


func cycle_quality_preset() -> int:
	set_quality_preset((quality_preset + 1) % 3)
	return quality_preset


func get_draw_call_estimate(active_gate_count: int = 3, has_prisms: bool = false) -> int:
	var dc: int = 12 # sky + river + canyon + pines + deck + aim + struct + shadows + player + enemy + ragdoll + particles
	if champ_mm != null and champ_mm.visible_instance_count > 0:
		dc += 1
	if gate_panel_mm != null and gate_panel_mm.visible_instance_count > 0:
		dc += 1
	if has_prisms:
		dc += 1
	if quality_preset != QUALITY_LOW:
		dc += 1 # struct shadow pass
	dc += mini(active_gate_count, MAX_GATE_LABELS)
	return dc


func _push_struct_box(pos: Vector3, sz: Vector3, color: Color, rot_y: float = 0.0, rot_x: float = 0.0, rot_z: float = 0.0) -> void:
	if _struct_cursor >= MAX_STRUCT_BOXES:
		return
	var b: Basis = Basis.IDENTITY
	if rot_y != 0.0:
		b = b.rotated(Vector3.UP, rot_y)
	if rot_x != 0.0:
		b = b.rotated(Vector3.RIGHT, rot_x)
	if rot_z != 0.0:
		b = b.rotated(Vector3.FORWARD, rot_z)
	b = b.scaled(sz)
	struct_mm.set_instance_transform(_struct_cursor, Transform3D(b, pos))
	struct_mm.set_instance_color(_struct_cursor, color)
	_struct_cursor += 1


func _push_blob_shadow(wx: float, wz: float, radius: float, alpha: float = 1.0) -> void:
	if _shadow_cursor >= MAX_BLOB_SHADOWS:
		return
	var d: float = radius * 2.0
	var b: Basis = Basis.IDENTITY.scaled(Vector3(d, 1.0, d))
	blob_shadow_mm.set_instance_transform(_shadow_cursor, Transform3D(b, Vector3(wx, 0.038, wz)))
	blob_shadow_mm.set_instance_color(_shadow_cursor, Color(1.0, 1.0, 1.0, clampf(alpha, 0.0, 1.0)))
	_shadow_cursor += 1


func _spawn_ragdoll(wx: float, wz: float, team: int, kind: int, vx_hint: float = 0.0, vz_hint: float = 0.0) -> void:
	var idx: int = _rd_cursor
	_rd_cursor = (_rd_cursor + 1) % MAX_RAGDOLLS
	var life: float = _randf_range(0.62, 0.92)
	_rd_life[idx] = life
	_rd_max_life[idx] = life
	_rd_x[idx] = wx
	_rd_y[idx] = 0.55
	_rd_z[idx] = wz
	var kick_dir_z: float = -1.0 if team == SwarmEngine.TEAM_ENEMY else 1.0
	_rd_vx[idx] = vx_hint * SCALE * 0.45 + _randf_range(-4.8, 4.8)
	_rd_vy[idx] = _randf_range(6.8, 11.4)
	_rd_vz[idx] = vz_hint * SCALE * 0.45 + kick_dir_z * _randf_range(3.2, 6.8)
	_rd_rx[idx] = _randf_range(0.0, TAU)
	_rd_ry[idx] = _randf_range(0.0, TAU)
	_rd_rz[idx] = _randf_range(0.0, TAU)
	_rd_vrx[idx] = _randf_range(-14.0, 14.0)
	_rd_vry[idx] = _randf_range(-11.0, 11.0)
	_rd_vrz[idx] = _randf_range(-14.0, 14.0)
	var sc: float = 1.0
	if kind == SwarmEngine.KIND_COLOSSUS:
		sc = 1.85
	elif kind == SwarmEngine.KIND_BRUISER:
		sc = 1.32
	elif kind == SwarmEngine.KIND_SPRINTER:
		sc = 0.88
	_rd_scale[idx] = sc
	_rd_team[idx] = team

	# Vibrant clash impact spark burst at KO point
	for _s in range(2):
		var col: Color = Color(1.0, 0.86, 0.34) if _s == 0 else (Color(1.0, 0.32, 0.40) if team == SwarmEngine.TEAM_ENEMY else Color(0.30, 0.86, 1.0))
		_spawn_fx(wx, 0.65, wz, _randf_range(-5.5, 5.5), _randf_range(3.5, 8.0), _randf_range(-5.5, 5.5), _randf_range(0.22, 0.38), _randf_range(0.65, 1.15), col, false)


func _spawn_fx(wx: float, wy: float, wz: float, vx: float, vy: float, vz: float, life: float, sc: float, col: Color, is_flat: bool = false) -> void:
	var idx: int = _fx_cursor
	_fx_cursor = (_fx_cursor + 1) % MAX_FX_PARTICLES
	_fx_life[idx] = life
	_fx_max_life[idx] = maxf(0.05, life)
	_fx_x[idx] = wx
	_fx_y[idx] = wy
	_fx_z[idx] = wz
	_fx_vx[idx] = vx
	_fx_vy[idx] = vy
	_fx_vz[idx] = vz
	_fx_scale[idx] = sc
	_fx_spin[idx] = _randf_range(-10.0, 10.0)
	_fx_r[idx] = col.r
	_fx_g[idx] = col.g
	_fx_b[idx] = col.b
	_fx_flat[idx] = 1 if is_flat else 0


func _spawn_fortress_explosion() -> void:
	var bz: float = to_3d_z(SwarmEngine.BASE_Y)
	# Explosive flying stone masonry rubble + crimson chunks + golden vault burst!
	for i in range(44):
		var rx: float = _randf_range(-4.8, 4.8)
		var rz: float = bz + _randf_range(-1.2, 1.8)
		var col: Color
		if i % 3 == 0:
			col = Color(0.66, 0.60, 0.54)
		elif i % 3 == 1:
			col = Color(0.86, 0.24, 0.32)
		else:
			col = Color(1.00, 0.86, 0.22)
		_spawn_fx(
			rx,
			_randf_range(0.8, 3.6),
			rz,
			rx * _randf_range(1.4, 3.0) + _randf_range(-3.0, 3.0),
			_randf_range(6.5, 14.5),
			_randf_range(2.0, 11.5),
			_randf_range(0.65, 1.25),
			_randf_range(1.15, 2.35),
			col,
			(i % 3 == 2)
		)


func _step_local_vfx(dt: float) -> void:
	if dt <= 0.0:
		return
	var cdt: float = minf(dt, 0.06)

	# Step ballistic spinning KO ragdolls (gravity + viaduct stone bounce!)
	for i in range(MAX_RAGDOLLS):
		var life: float = _rd_life[i]
		if life <= 0.0:
			continue
		life -= cdt
		_rd_life[i] = life
		if life <= 0.0:
			continue
		_rd_x[i] += _rd_vx[i] * cdt
		_rd_y[i] += _rd_vy[i] * cdt
		_rd_z[i] += _rd_vz[i] * cdt
		_rd_vy[i] -= 26.0 * cdt
		if _rd_y[i] < 0.24:
			_rd_y[i] = 0.24
			_rd_vy[i] = absf(_rd_vy[i]) * 0.44
			_rd_vx[i] *= 0.72
			_rd_vz[i] *= 0.72
			_rd_vrx[i] *= 0.65
			_rd_vrz[i] *= 0.65
		_rd_rx[i] += _rd_vrx[i] * cdt
		_rd_ry[i] += _rd_vry[i] * cdt
		_rd_rz[i] += _rd_vrz[i] * cdt

	# Step renderer FX particles (rubble, coins, sparks, shockwave gems)
	for i in range(MAX_FX_PARTICLES):
		var life: float = _fx_life[i]
		if life <= 0.0:
			continue
		life -= cdt
		_fx_life[i] = life
		if life <= 0.0:
			continue
		_fx_x[i] += _fx_vx[i] * cdt
		_fx_y[i] += _fx_vy[i] * cdt
		_fx_z[i] += _fx_vz[i] * cdt
		_fx_vy[i] -= 19.5 * cdt
		if _fx_y[i] < 0.14:
			_fx_y[i] = 0.14
			_fx_vy[i] = absf(_fx_vy[i]) * 0.42
			_fx_vx[i] *= 0.75
			_fx_vz[i] *= 0.75


func sync_from_engine(engine: SwarmEngine) -> void:
	if engine.biome_id != current_biome:
		apply_biome(engine.biome_id)

	var t_now: float = engine.elapsed_time
	var vfx_dt: float = 0.0
	if _last_stage != engine.stage_number or (_last_elapsed >= 0.0 and t_now + 0.05 < _last_elapsed):
		_clear_vfx_pools()
		_last_stage = engine.stage_number
		_last_phase = engine.phase
		var ko_v_init: Variant = engine.get("ko_event_seq")
		_last_ko_seq = int(ko_v_init) if ko_v_init != null else 0
	elif _last_elapsed >= 0.0:
		vfx_dt = clampf(t_now - _last_elapsed, 0.0, 0.06)
		if vfx_dt <= 0.0001:
			vfx_dt = 0.016667
	_last_elapsed = t_now

	# Detect fortress destruction -> trigger explosive flying rubble & golden vault shower!
	if _last_phase == SwarmEngine.PHASE_PLAYING and (engine.phase == SwarmEngine.PHASE_LOOT_FRENZY or engine.phase == SwarmEngine.PHASE_VICTORY):
		_spawn_fortress_explosion()
	_last_phase = engine.phase

	# Drain sg-engine's ko_event_seq + 16-slot ring buffer if present
	var ko_seq_v: Variant = engine.get("ko_event_seq")
	var drained_engine_ko: bool = false
	if ko_seq_v != null:
		var ko_seq: int = int(ko_seq_v)
		if ko_seq > _last_ko_seq:
			var ring_x_v: Variant = engine.get("ko_ring_x")
			var ring_z_v: Variant = engine.get("ko_ring_z")
			var ring_vx_v: Variant = engine.get("ko_ring_vx")
			var ring_vz_v: Variant = engine.get("ko_ring_vz")
			var ring_t_v: Variant = engine.get("ko_ring_team")
			if ring_x_v is PackedFloat32Array and ring_z_v is PackedFloat32Array:
				var rx_arr: PackedFloat32Array = ring_x_v
				var rz_arr: PackedFloat32Array = ring_z_v
				var rvx_arr: PackedFloat32Array = ring_vx_v if ring_vx_v is PackedFloat32Array else PackedFloat32Array()
				var rvz_arr: PackedFloat32Array = ring_vz_v if ring_vz_v is PackedFloat32Array else PackedFloat32Array()
				var rt_arr: PackedInt32Array = ring_t_v if ring_t_v is PackedInt32Array else PackedInt32Array()
				var ring_n: int = rx_arr.size()
				if ring_n > 0:
					var count: int = mini(ko_seq - _last_ko_seq, mini(ring_n, 12))
					var start_seq: int = ko_seq - count + 1
					for sq in range(start_seq, ko_seq + 1):
						var ridx: int = (sq - 1) % ring_n
						var vx_h: float = rvx_arr[ridx] if ridx < rvx_arr.size() else 0.0
						var vz_h: float = rvz_arr[ridx] if ridx < rvz_arr.size() else 0.0
						var tm_h: int = rt_arr[ridx] if ridx < rt_arr.size() else SwarmEngine.TEAM_ENEMY
						_spawn_ragdoll(to_3d_x(rx_arr[ridx]), to_3d_z(rz_arr[ridx]), tm_h, SwarmEngine.KIND_CADET, vx_h, vz_h)
					drained_engine_ko = true
			if not drained_engine_ko:
				var kox: float = float(engine.get("last_ko_x"))
				var koz_v: Variant = engine.get("last_ko_z")
				var koy: float = float(koz_v) if koz_v != null else float(engine.get("last_ko_y"))
				var koteam: int = int(engine.get("last_ko_team"))
				var kovx: float = float(engine.get("last_ko_vx"))
				var kovz_v: Variant = engine.get("last_ko_vz")
				var kovy: float = float(kovz_v) if kovz_v != null else 0.0
				_spawn_ragdoll(to_3d_x(kox), to_3d_z(koy), koteam, SwarmEngine.KIND_CADET, kovx, kovy)
				drained_engine_ko = true
			_last_ko_seq = ko_seq
		elif ko_seq < _last_ko_seq:
			_last_ko_seq = ko_seq

	_step_local_vfx(vfx_dt)

	# Drive shader animation uniforms
	if sky_mat != null:
		sky_mat.set_shader_parameter("u_time", t_now)
	if river_mat != null:
		river_mat.set_shader_parameter("u_time", t_now)
	if pine_mat != null:
		pine_mat.set_shader_parameter("u_time", t_now)
	if deck_mat != null:
		deck_mat.set_shader_parameter("u_time", t_now)
		deck_mat.set_shader_parameter("u_shield_flash", engine.shield_flash)
	if aim_ribbon_mat != null:
		aim_ribbon_mat.set_shader_parameter("u_time", t_now)
	if player_mat != null:
		player_mat.set_shader_parameter("u_time", t_now)
	if enemy_mat != null:
		enemy_mat.set_shader_parameter("u_time", t_now)
	if champ_mat != null:
		champ_mat.set_shader_parameter("u_time", t_now)
	if gate_panel_mat != null:
		gate_panel_mat.set_shader_parameter("u_time", t_now)

	# Sub-frame 120Hz interpolation alpha (reads sg-engine's interp_alpha cleanly!)
	var alpha: float = 1.0
	var alpha_v: Variant = engine.get("interp_alpha")
	if alpha_v != null:
		alpha = clampf(float(alpha_v), 0.0, 1.0)

	# Damped-spring directional camera kick on explosions / fortress smash / Colossus launch
	if engine.screen_shake > 0.01:
		var mag: float = engine.screen_shake * 0.52
		var st: float = t_now * 52.0
		camera.position = CAM_BASE_POS + Vector3(sin(st) * mag, cos(st * 1.35) * mag * 0.65, sin(st * 0.8) * mag * 0.35)
	else:
		camera.position = CAM_BASE_POS
	camera.look_at(CAM_LOOK_TARGET, Vector3.UP)

	var biome: Dictionary = BIOMES[current_biome]
	var pennant_col: Color = biome["pennant"]
	var accent_col: Color = biome["accent"]

	_struct_cursor = 0
	_shadow_cursor = 0
	_fx_write_cursor = 0

	# --- 1. Animated Viaduct Torches & Fluttering Royal Pennants ---
	var left_px: float = to_3d_x(SwarmEngine.ARENA_LEFT) - 0.72
	var right_px: float = to_3d_x(SwarmEngine.ARENA_RIGHT) + 0.72
	for t_idx in range(5):
		var tz: float = -11.5 + float(t_idx) * 6.2
		var flicker: float = 0.88 + 0.24 * sin(t_now * 16.0 + float(t_idx) * 2.1)
		var flame_col: Color = Color(1.35, 0.86 + 0.14 * flicker, 0.26)
		for side in [-1.0, 1.0]:
			var px: float = (left_px if side < 0.0 else right_px) + side * 0.06
			# Iron brazier bowl + flickering golden torch flame
			_push_struct_box(Vector3(px, 1.88, tz), Vector3(0.42, 0.28, 0.42), Color(0.24, 0.26, 0.32))
			_push_struct_box(Vector3(px, 2.22 + flicker * 0.06, tz), Vector3(0.28 * flicker, 0.48 * flicker, 0.28 * flicker), flame_col, t_now * 3.0 + float(t_idx))

	# Fluttering royal golden lane pennants hanging along inner parapets
	for p_idx in range(3):
		var pz: float = -8.4 + float(p_idx) * 9.2
		var flutter: float = sin(t_now * 4.5 + float(p_idx) * 1.6) * 0.18
		for side in [-1.0, 1.0]:
			var px: float = (left_px if side < 0.0 else right_px) - side * 0.48
			_push_struct_box(Vector3(px, 1.26, pz), Vector3(0.10, 0.92, 0.62), pennant_col, 0.0, flutter, side * 0.12)
			_push_struct_box(Vector3(px, 1.72, pz), Vector3(0.22, 0.12, 0.74), Color(0.92, 0.76, 0.28))

	# --- 2. Cannon Track Rail & Glowing Shield Barrier ---
	var rail_z: float = to_3d_z(SwarmEngine.CANNON_Y)
	_push_struct_box(Vector3(0.0, 0.16, rail_z + 0.32), Vector3(19.0, 0.28, 0.56), Color(0.26, 0.30, 0.38))
	_push_struct_box(Vector3(0.0, 0.32, rail_z + 0.32), Vector3(18.6, 0.10, 0.20), Color(0.92, 0.76, 0.28))
	_push_struct_box(Vector3(-9.5, 0.36, rail_z + 0.32), Vector3(0.55, 0.62, 0.92), Color(0.86, 0.66, 0.20))
	_push_struct_box(Vector3(9.5, 0.36, rail_z + 0.32), Vector3(0.55, 0.62, 0.92), Color(0.86, 0.66, 0.20))

	var shield_z: float = to_3d_z(SwarmEngine.SHIELD_LINE_Y)
	var shield_col: Color = Color(1.35, 0.32, 0.42) if engine.shield_flash > 0.1 else Color(0.24, 0.92, 1.25)
	if engine.shield_charges > 0:
		var shield_w: float = 18.4 * (float(engine.shield_charges) / float(SwarmEngine.MAX_SHIELD_CHARGES))
		_push_struct_box(Vector3(0.0, 0.16, shield_z), Vector3(shield_w, 0.16, 0.24), shield_col)

	# --- 3. Ornate Brass & Royal Blue Swarm Cannon (120Hz Interpolated + Animated Recoil + Muzzle Starburst + Aim Ribbon!) ---
	var raw_cx: float = engine.cannon_x
	var prev_cx_v: Variant = engine.get("prev_cannon_x")
	if prev_cx_v != null:
		raw_cx = lerpf(float(prev_cx_v), raw_cx, alpha)
	var cx: float = to_3d_x(raw_cx)
	var cz: float = to_3d_z(SwarmEngine.CANNON_Y)
	var rec: float = clampf(engine.cannon_recoil, 0.0, 1.2)
	var recoil_z: float = rec * 0.62
	var barrel_squash: float = 1.0 + rec * 0.18
	var charge_ratio: float = clampf(engine.champion_charge / SwarmEngine.CHAMPION_CHARGE_MAX, 0.0, 1.0)
	var colossus_ready: bool = charge_ratio >= 1.0
	var ready_pulse: float = (0.85 + 0.25 * sin(t_now * 12.0)) if colossus_ready else 1.0

	var brass_gold: Color = Color(0.96, 0.76, 0.22)
	var brass_bright: Color = Color(1.22, 1.02, 0.36)
	var royal_navy: Color = Color(0.14, 0.24, 0.44)
	var royal_cobalt: Color = Color(0.18, 0.54, 0.98)
	var trim_col: Color = (Color(1.35, 1.08, 0.26) * ready_pulse) if colossus_ready else Color(0.24, 0.88, 1.15)

	# Grounded contact shadow under cannon
	_push_blob_shadow(cx, cz + 0.1, 2.25, 0.95)

	# Carriage pedestal & chunky spoked brass-rimmed cannon wheels
	_push_struct_box(Vector3(cx, 0.44, cz + 0.20), Vector3(2.45, 0.56, 1.95), royal_navy)
	_push_struct_box(Vector3(cx, 0.74, cz + 0.20), Vector3(2.15, 0.16, 1.75), brass_gold)
	var wheel_spin: float = cx * 0.85
	_push_struct_box(Vector3(cx - 1.32, 0.58, cz + 0.20), Vector3(0.36, 1.08, 1.08), Color(0.18, 0.22, 0.30), 0.0, wheel_spin)
	_push_struct_box(Vector3(cx + 1.32, 0.58, cz + 0.20), Vector3(0.36, 1.08, 1.08), Color(0.18, 0.22, 0.30), 0.0, wheel_spin)
	_push_struct_box(Vector3(cx - 1.48, 0.58, cz + 0.20), Vector3(0.14, 0.52, 0.52), brass_bright, 0.0, wheel_spin)
	_push_struct_box(Vector3(cx + 1.48, 0.58, cz + 0.20), Vector3(0.14, 0.52, 0.52), brass_bright, 0.0, wheel_spin)

	# Ornate Royal Cobalt Turret + Recoiling Brass-Ringed Barrel
	_push_struct_box(Vector3(cx, 1.18, cz + 0.10 + recoil_z * 0.45), Vector3(1.72, 1.04, 1.82), royal_cobalt)
	_push_struct_box(Vector3(cx, 1.18, cz + 0.10 + recoil_z * 0.45), Vector3(1.84, 0.26, 1.55), brass_gold)
	# Recoiling main barrel with squash-and-stretch punch
	_push_struct_box(Vector3(cx, 1.28, cz - 1.22 + recoil_z), Vector3(0.96 * barrel_squash, 0.92 * barrel_squash, 2.05 / sqrt(barrel_squash)), royal_cobalt.lightened(0.12))
	_push_struct_box(Vector3(cx, 1.28, cz - 0.95 + recoil_z), Vector3(1.12 * barrel_squash, 1.06 * barrel_squash, 0.24), brass_gold)
	_push_struct_box(Vector3(cx, 1.28, cz - 2.18 + recoil_z), Vector3(1.22 * barrel_squash, 1.14 * barrel_squash, 0.32), brass_bright if rec < 0.4 else Color(1.45, 1.32, 0.65))
	# Glowing Colossus Charge Core Crystal on top of turret
	_push_struct_box(Vector3(cx, 1.82, cz + 0.14 + recoil_z * 0.45), Vector3(0.42 + charge_ratio * 0.96, 0.28, 0.96), trim_col)

	# Update Glowing Translucent Floor Aim Ribbon right in front of interpolated cannon!
	if aim_ribbon_inst != null:
		var show_ribbon: bool = (engine.phase == SwarmEngine.PHASE_PLAYING or engine.phase == SwarmEngine.PHASE_LOOT_FRENZY)
		aim_ribbon_inst.visible = show_ribbon
		if show_ribbon:
			aim_ribbon_inst.position = Vector3(cx, 0.068, cz - 14.3)
			var rib_col: Color = Color(1.00, 0.84, 0.22) if (colossus_ready or engine.phase == SwarmEngine.PHASE_LOOT_FRENZY) else Color(0.18, 0.90, 1.00)
			aim_ribbon_mat.set_shader_parameter("u_color", Vector3(rib_col.r, rib_col.g, rib_col.b))
			aim_ribbon_mat.set_shader_parameter("u_intensity", 0.95 if (engine.is_firing or colossus_ready) else 0.74)

	# Bright Muzzle Flash Starburst at barrel tip when firing!
	if rec > 0.34:
		var mf: float = clampf((rec - 0.34) / 0.66, 0.0, 1.0)
		var mz: float = cz - 2.48 + recoil_z
		var m_sc: float = 1.45 + mf * 2.2
		_push_direct_fx(Vector3(cx, 1.32, mz), Vector3(m_sc * 1.45, m_sc * 0.36, m_sc * 0.36), Color(1.55, 1.42, 0.65), t_now * 24.0)
		_push_direct_fx(Vector3(cx, 1.32, mz), Vector3(m_sc * 0.36, m_sc * 1.45, m_sc * 0.36), Color(1.55, 1.48, 0.82), t_now * 24.0)
		_push_direct_fx(Vector3(cx, 1.32, mz), Vector3(m_sc * 0.72, m_sc * 0.72, m_sc * 1.65), Color(0.55, 1.35, 1.65), 0.0)

	# --- 4. Detailed Multi-Tower Stone Enemy Fortress (with Cracks & Hit-Flash!) OR Golden Loot Vault ---
	var b_flash: float = engine.base_hit_flash
	var ff_v: Variant = engine.get("fortress_hit_flash")
	if ff_v != null:
		b_flash = maxf(b_flash, float(ff_v))

	if engine.phase == SwarmEngine.PHASE_PLAYING or engine.phase == SwarmEngine.PHASE_DEFEAT:
		var bx: float = 0.0
		var bz: float = to_3d_z(SwarmEngine.BASE_Y)
		var hp_ratio: float = clampf(engine.base_hp / maxf(1.0, engine.base_max_hp), 0.0, 1.0)
		var dmg: float = 1.0 - hp_ratio
		var hit_squash: float = 1.0 - b_flash * 0.06
		var hit_widen: float = 1.0 + b_flash * 0.04
		var flash_white: Color = Color(1.65, 1.58, 1.48)

		var keep_stone: Color = Color(0.76, 0.20, 0.28).lerp(Color(0.58, 0.16, 0.22), dmg * 0.45).lerp(flash_white, b_flash * 0.78)
		var trim_stone: Color = Color(0.56, 0.48, 0.46).lerp(flash_white, b_flash * 0.68)
		var turret_col: Color = Color(0.46, 0.16, 0.24).lerp(flash_white, b_flash * 0.72)
		var spire_col: Color = Color(0.96, 0.26, 0.34).lerp(flash_white, b_flash * 0.70)
		var gold_crest: Color = Color(1.00, 0.80, 0.24).lerp(flash_white, b_flash * 0.60)
		var crack_col: Color = Color(0.10, 0.06, 0.09)

		# Heavy stone foundation plinth & main citadel keep wall
		_push_struct_box(Vector3(bx, 0.35, bz + 0.1), Vector3(11.4 * hit_widen, 0.72, 3.6), trim_stone)
		_push_struct_box(Vector3(bx, 2.05 * hit_squash, bz), Vector3(8.6 * hit_widen, 3.55 * hit_squash, 2.7), keep_stone)
		# Stone masonry horizontal cornice band
		_push_struct_box(Vector3(bx, 3.82 * hit_squash, bz), Vector3(9.1 * hit_widen, 0.36, 3.0), trim_stone)

		# Twin Corner Turret Towers with conical/stepped crimson spires & gold finials!
		for side in [-1.0, 1.0]:
			var tx: float = bx + side * 4.85 * hit_widen
			_push_struct_box(Vector3(tx, 2.45 * hit_squash, bz + 0.15), Vector3(2.25, 4.9 * hit_squash, 3.2), turret_col)
			_push_struct_box(Vector3(tx, 4.85 * hit_squash, bz + 0.15), Vector3(2.55, 0.42, 3.45), trim_stone)
			# Stepped conical crimson roof spire
			_push_struct_box(Vector3(tx, 5.45 * hit_squash, bz + 0.15), Vector3(1.85, 0.88, 2.15), spire_col)
			_push_struct_box(Vector3(tx, 6.18 * hit_squash, bz + 0.15), Vector3(1.10, 0.76, 1.25), spire_col.lightened(0.08))
			# Golden flagpole + waving crimson royal banner
			var b_wave: float = sin(t_now * 6.0 + side) * 0.22
			_push_struct_box(Vector3(tx, 6.95 * hit_squash, bz + 0.15), Vector3(0.14, 1.2, 0.14), gold_crest)
			_push_struct_box(Vector3(tx + side * 0.65, 7.25 * hit_squash, bz + 0.15), Vector3(1.25, 0.56, 0.12), spire_col, b_wave)

		# Crenellated Battlement Merlons across the keep roof (crumble progressively as HP drops!)
		for m in range(5):
			var mx: float = bx - 3.2 + float(m) * 1.6
			if dmg > 0.68 and (m == 1 or m == 3):
				continue # Blown-out battlement gaps at critical HP!
			var tilt: float = (0.28 * (1.0 if m % 2 == 0 else -1.0)) if dmg > 0.45 else 0.0
			_push_struct_box(Vector3(mx, 4.30 * hit_squash, bz + 0.95), Vector3(1.05, 0.72, 0.68), keep_stone.lightened(0.06), 0.0, 0.0, tilt)

		# Upper center command keep + crimson crest emblem
		_push_struct_box(Vector3(bx, 4.55 * hit_squash, bz - 0.35), Vector3(4.2, 1.45 * hit_squash, 1.9), spire_col)
		_push_struct_box(Vector3(bx, 3.15 * hit_squash, bz + 1.42), Vector3(1.35, 0.95, 0.20), gold_crest)

		# Glowing Dark-Iron Portcullis Gate Arch
		_push_struct_box(Vector3(bx, 1.22, bz + 1.38), Vector3(3.25, 2.32, 0.32), trim_stone)
		_push_struct_box(Vector3(bx, 1.12, bz + 1.44), Vector3(2.55, 2.02, 0.28), Color(0.14, 0.04, 0.08))
		# Iron portcullis lattice bars with warm ember glow behind
		var ember_glow: Color = Color(1.25, 0.45 + 0.25 * sin(t_now * 7.0), 0.16)
		_push_struct_box(Vector3(bx, 1.10, bz + 1.50), Vector3(2.15, 0.22, 0.12), ember_glow)
		for bar_i in range(3):
			var bar_x: float = bx - 0.72 + float(bar_i) * 0.72
			_push_struct_box(Vector3(bar_x, 1.12, bz + 1.54), Vector3(0.16, 1.92, 0.14), Color(0.28, 0.26, 0.32))

		# Progressive Visual Damage Cracks on Fortress Front Face!
		if dmg >= 0.22:
			_push_struct_box(Vector3(bx - 2.35, 2.55, bz + 1.42), Vector3(0.24, 1.55, 0.18), crack_col, 0.0, 0.0, 0.42)
			_push_struct_box(Vector3(bx - 1.95, 1.85, bz + 1.42), Vector3(0.20, 0.95, 0.18), crack_col, 0.0, 0.0, -0.55)
		if dmg >= 0.48:
			_push_struct_box(Vector3(bx + 2.45, 2.65, bz + 1.42), Vector3(0.26, 1.75, 0.18), crack_col, 0.0, 0.0, -0.48)
			_push_struct_box(Vector3(bx + 1.90, 1.95, bz + 1.42), Vector3(0.22, 1.15, 0.18), crack_col, 0.0, 0.0, 0.58)
		if dmg >= 0.72:
			_push_struct_box(Vector3(bx + 0.25, 3.25, bz + 1.42), Vector3(0.28, 1.45, 0.18), crack_col, 0.0, 0.0, 0.32)
			_push_struct_box(Vector3(bx - 4.75, 2.75, bz + 1.78), Vector3(0.24, 1.85, 0.18), crack_col, 0.0, 0.0, -0.35)
			# Rising damaged fortress rubble & ember puffs!
			_rubble_smoke_timer += vfx_dt
			if _rubble_smoke_timer >= 0.12:
				_rubble_smoke_timer = 0.0
				_spawn_fx(
					bx + _randf_range(-4.0, 4.0),
					_randf_range(2.2, 4.2),
					bz + 1.3,
					_randf_range(-1.8, 1.8),
					_randf_range(2.8, 5.2),
					_randf_range(0.5, 2.2),
					0.55,
					_randf_range(0.85, 1.35),
					Color(1.0, 0.48, 0.16) if _randf() > 0.4 else Color(0.32, 0.30, 0.34),
					false
				)

		# Crisp 3D HP Bar hovering cleanly above the fortress
		_push_struct_box(Vector3(bx, 6.25, bz + 0.4), Vector3(8.2, 0.62, 0.32), Color(0.08, 0.10, 0.16))
		if hp_ratio > 0.005:
			var fill_w: float = 7.8 * hp_ratio
			var fill_x: float = bx - (7.8 - fill_w) * 0.5
			var hp_col: Color = Color(1.00, 0.24, 0.34).lerp(Color(1.00, 0.72, 0.18), 1.0 - hp_ratio)
			_push_struct_box(Vector3(fill_x, 6.27, bz + 0.48), Vector3(fill_w, 0.44, 0.36), hp_col)
	else:
		# LOOT FRENZY / VICTORY: Gleaming Open Golden Loot Vault + Continuous Coin Fountain!
		var vx: float = 0.0
		var vz: float = to_3d_z(SwarmEngine.VAULT_Y)
		var pulse: float = 1.0 + sin(t_now * 14.0) * 0.06 + engine.vault_flash * 0.14
		var gold_main: Color = Color(0.94, 0.72, 0.12).lerp(Color(1.28, 1.18, 0.62), engine.vault_flash * 0.55)
		var gold_deep: Color = Color(0.58, 0.38, 0.06)
		var bronze_frame: Color = Color(0.32, 0.22, 0.10)
		var crown_gem: Color = Color(1.25, 1.06, 0.30)

		_push_struct_box(Vector3(vx, 1.55 * pulse, vz), Vector3(7.6 * pulse, 3.1 * pulse, 2.7), bronze_frame)
		_push_struct_box(Vector3(vx, 1.60 * pulse, vz + 0.18), Vector3(6.8 * pulse, 2.6 * pulse, 2.6), gold_deep)
		_push_struct_box(Vector3(vx, 1.65 * pulse, vz + 0.36), Vector3(5.6 * pulse, 1.9 * pulse, 2.4), gold_main)
		# Swung-open ornate gold vault doors with dark bronze trim
		_push_struct_box(Vector3(vx - 4.35, 1.62, vz + 1.05), Vector3(0.52, 2.85, 2.35), gold_main, 0.52)
		_push_struct_box(Vector3(vx + 4.35, 1.62, vz + 1.05), Vector3(0.52, 2.85, 2.35), gold_main, -0.52)
		# Spinning radiant treasure crystal crown above vault
		_push_struct_box(Vector3(vx, 3.75 * pulse, vz), Vector3(2.8, 1.05, 1.45), crown_gem, t_now * 2.6, 0.22)

		# Continuous celebratory Golden Loot Vault Coin Fountain!
		_vault_fountain_timer += vfx_dt
		if _vault_fountain_timer >= 0.06:
			_vault_fountain_timer = 0.0
			for _c in range(2):
				_spawn_fx(
					vx + _randf_range(-2.6, 2.6),
					2.6,
					vz + _randf_range(-0.4, 1.2),
					_randf_range(-5.2, 5.2),
					_randf_range(7.5, 12.8),
					_randf_range(-2.2, 6.2),
					0.85,
					_randf_range(1.15, 1.65),
					Color(1.30, 1.08, 0.24),
					true
				)

	# --- 5. Rotating Ornate Bronze Revolving Doors ---
	for d_idx in range(engine.revolving_doors.size()):
		var door: Dictionary = engine.revolving_doors[d_idx]
		var dx: float = to_3d_x(door["x"])
		var dz: float = to_3d_z(door["y"])
		var arm_3d: float = float(door["arm_length"]) * SCALE * 2.0
		var thick_3d: float = float(door["thickness"]) * SCALE
		var ang: float = -float(door["angle"])
		var blades: int = door["blades"]
		_push_struct_box(Vector3(dx, 1.15, dz), Vector3(1.08, 2.30, 1.08), Color(0.96, 0.72, 0.18), ang)
		_push_struct_box(Vector3(dx, 2.36, dz), Vector3(1.25, 0.26, 1.25), Color(1.18, 0.94, 0.34), ang)
		_push_struct_box(Vector3(dx, 0.76, dz), Vector3(arm_3d, 1.42, thick_3d), Color(0.88, 0.34, 0.16), ang)
		if blades >= 4:
			_push_struct_box(Vector3(dx, 0.76, dz), Vector3(arm_3d, 1.42, thick_3d), Color(0.88, 0.34, 0.16), ang + PI * 0.5)

	# --- 6. Glowing Translucent Forcefield Multiplier Gates + Twin Metallic Pillars + Bold Labels ---
	var panel_count: int = 0
	var gate_count: int = engine.gates.size()
	var gate_timers_v: Variant = engine.get("gate_flash_timers")
	var has_gate_timers: bool = gate_timers_v is PackedFloat32Array
	var gate_timers: PackedFloat32Array = gate_timers_v if has_gate_timers else PackedFloat32Array()

	for g_idx in range(gate_count):
		var g: Dictionary = engine.gates[g_idx]
		var gx: float = to_3d_x(g["x"])
		var gz: float = to_3d_z(g["y"])
		var gw: float = float(g["width"]) * SCALE
		var gkind: int = g["kind"]
		var gval: int = g["value"]
		var gflash: float = float(g.get("flash", 0.0))
		if has_gate_timers and g_idx < gate_timers.size():
			gflash = maxf(gflash, clampf(gate_timers[g_idx] * 2.0, 0.0, 1.0))

		# Emit bright golden/cyan sparkle burst on rising edge of gate multiplication flash!
		if g_idx < MAX_GATE_LABELS:
			if gflash > _last_gate_flashes[g_idx] + 0.28 and gkind != SwarmEngine.GATE_DIV:
				var spark_c: Color = Color(1.25, 1.06, 0.32) if gkind == SwarmEngine.GATE_MUL else Color(0.32, 1.35, 0.78)
				for _sp in range(4):
					_spawn_fx(
						gx + _randf_range(-gw * 0.42, gw * 0.42),
						_randf_range(0.6, 2.2),
						gz,
						_randf_range(-3.6, 3.6),
						_randf_range(3.2, 7.2),
						_randf_range(-2.5, 2.5),
						0.36,
						_randf_range(0.75, 1.25),
						spark_c,
						false
					)
			_last_gate_flashes[g_idx] = gflash

		var emit_col: Color
		var panel_col: Color
		var txt: String
		if gkind == SwarmEngine.GATE_MUL:
			emit_col = Color(0.16, 0.78, 1.15)
			panel_col = Color(0.08, 0.66, 1.12, 0.46 + gflash * 0.42)
			txt = "×%d" % gval
		elif gkind == SwarmEngine.GATE_ADD:
			emit_col = Color(0.14, 0.94, 0.56)
			panel_col = Color(0.08, 0.86, 0.50, 0.46 + gflash * 0.42)
			txt = "+%d" % gval
		else:
			emit_col = Color(1.06, 0.24, 0.34)
			panel_col = Color(0.98, 0.16, 0.28, 0.48 + gflash * 0.38)
			txt = "÷%d" % gval

		var flash_gold: Color = Color(1.48, 1.26, 0.48) if gkind != SwarmEngine.GATE_DIV else Color(1.45, 0.60, 0.60)
		var pillar_metal: Color = Color(0.16, 0.22, 0.34).lerp(flash_gold, gflash * 0.45)
		var emit_lit: Color = emit_col.lerp(flash_gold, gflash * 0.78)
		var half_gw: float = gw * 0.5

		# Ornate Twin Metallic Pillars + Golden Base Footings + Glowing Energy Emitters + Arch Header
		_push_struct_box(Vector3(gx - half_gw, 1.25, gz), Vector3(0.46, 2.50, 0.52), pillar_metal)
		_push_struct_box(Vector3(gx + half_gw, 1.25, gz), Vector3(0.46, 2.50, 0.52), pillar_metal)
		_push_struct_box(Vector3(gx - half_gw, 0.18, gz), Vector3(0.68, 0.36, 0.74), Color(0.90, 0.74, 0.26))
		_push_struct_box(Vector3(gx + half_gw, 0.18, gz), Vector3(0.68, 0.36, 0.74), Color(0.90, 0.74, 0.26))
		_push_struct_box(Vector3(gx - half_gw, 2.56, gz), Vector3(0.62, 0.28, 0.64), emit_lit)
		_push_struct_box(Vector3(gx + half_gw, 2.56, gz), Vector3(0.62, 0.28, 0.64), emit_lit)
		_push_struct_box(Vector3(gx, 2.52, gz), Vector3(gw + 0.34, 0.26, 0.36), emit_lit)

		# Glowing Translucent Forcefield Energy Curtain
		if panel_count < MAX_GATE_PANELS:
			var pbasis: Basis = Basis.IDENTITY.scaled(Vector3(gw - 0.22, 2.34, 1.0))
			gate_panel_mm.set_instance_transform(panel_count, Transform3D(pbasis, Vector3(gx, 1.24, gz)))
			gate_panel_mm.set_instance_color(panel_count, panel_col)
			panel_count += 1

		# Razor-Sharp Bold Billboard Gate Label with Golden Multiplication Pop!
		if g_idx < MAX_GATE_LABELS:
			var lbl: Label3D = gate_labels[g_idx]
			lbl.visible = true
			lbl.text = txt
			lbl.position = Vector3(gx, 1.56 + gflash * 0.14, gz + 0.46)
			var pop_s: float = 1.0 + gflash * 0.34
			lbl.scale = Vector3(pop_s, pop_s, 1.0)
			if gkind == SwarmEngine.GATE_DIV:
				lbl.modulate = Color(1.0, 0.88, 0.88)
			else:
				lbl.modulate = Color.WHITE.lerp(Color(1.0, 0.94, 0.48), gflash * 0.75)

	for unused_idx in range(gate_count, MAX_GATE_LABELS):
		gate_labels[unused_idx].visible = false

	struct_mm.visible_instance_count = _struct_cursor
	gate_panel_mm.visible_instance_count = panel_count

	# --- 7. Faceted Iridescent Splitter Prisms ---
	var prism_count: int = mini(engine.splitter_prisms.size(), MAX_PRISMS)
	for p_idx in range(prism_count):
		var pr: Dictionary = engine.splitter_prisms[p_idx]
		var prx: float = to_3d_x(pr["x"])
		var prz: float = to_3d_z(pr["y"])
		var pr_r: float = float(pr["radius"]) * SCALE
		var pr_flash: float = pr["flash"]
		var spin: float = t_now * 2.1 + float(p_idx) * 1.4
		var pbasis: Basis = Basis.IDENTITY.rotated(Vector3.UP, spin).scaled(Vector3(pr_r, 1.18 + pr_flash * 0.28, pr_r))
		prism_mm.set_instance_transform(p_idx, Transform3D(pbasis, Vector3(prx, 0.08, prz)))
		prism_mm.set_instance_color(p_idx, Color(0.24, 0.96, 1.15).lerp(Color(1.5, 1.45, 1.0), pr_flash * 0.72))
		_push_blob_shadow(prx, prz, pr_r * 1.15, 0.72)
	prism_mm.visible_instance_count = prism_count

	# --- 8. Stylized Warrior Crowds + 120Hz Interpolation + Blob Contact Shadows + Auto KO Ragdolls ---
	_sync_units(engine, alpha, vfx_dt, accent_col, drained_engine_ko)

	# --- 9. Spinning Ballistic KO Ragdolls ---
	_sync_ragdolls()

	blob_shadow_mm.visible_instance_count = _shadow_cursor

	# --- 10. Pooled Engine + Renderer Impact/Coin/Rubble/Aura Particles ---
	_sync_particles(engine)


func _push_direct_fx(pos: Vector3, sz: Vector3, col: Color, rot_z: float = 0.0, rot_y: float = 0.0) -> void:
	if _fx_write_cursor >= MAX_TOTAL_PARTICLES:
		return
	var b: Basis = Basis.IDENTITY
	if rot_y != 0.0:
		b = b.rotated(Vector3.UP, rot_y)
	if rot_z != 0.0:
		b = b.rotated(Vector3.FORWARD, rot_z)
	b = b.scaled(sz)
	particle_mm.set_instance_transform(_fx_write_cursor, Transform3D(b, pos))
	particle_mm.set_instance_color(_fx_write_cursor, col)
	_fx_write_cursor += 1


func _sync_units(engine: SwarmEngine, alpha: float, vfx_dt: float, _accent_col: Color, skip_fallback_ko: bool = false) -> void:
	var l_ux: PackedFloat32Array = engine.ux
	var l_uy: PackedFloat32Array = engine.uy
	var l_uflash: PackedFloat32Array = engine.uflash
	var l_uteam: PackedInt32Array = engine.uteam
	var l_ukind: PackedInt32Array = engine.ukind
	var l_uactive: PackedInt32Array = engine.uactive
	var l_active: PackedInt32Array = engine.active_indices

	# Safe 120Hz interpolation check for sg-engine's u_prev_x + u_prev_z (or u_prev_y)
	var l_px_v: Variant = engine.get("u_prev_x")
	var l_py_v: Variant = engine.get("u_prev_z")
	if l_py_v == null:
		l_py_v = engine.get("u_prev_y")
	var use_interp: bool = (l_px_v is PackedFloat32Array) and (l_py_v is PackedFloat32Array)
	var l_prev_x: PackedFloat32Array = l_px_v if use_interp else PackedFloat32Array()
	var l_prev_y: PackedFloat32Array = l_py_v if use_interp else PackedFloat32Array()
	if use_interp and (l_prev_x.size() < SwarmEngine.MAX_UNITS or l_prev_y.size() < SwarmEngine.MAX_UNITS):
		use_interp = false

	var p_mm: MultiMesh = player_mm
	var e_mm: MultiMesh = enemy_mm
	var c_mm: MultiMesh = champ_mm

	var p_cnt: int = 0
	var e_cnt: int = 0
	var c_cnt: int = 0
	var t: float = engine.elapsed_time
	_colossus_step_timer += vfx_dt
	var emit_colossus_step: bool = false
	if _colossus_step_timer >= 0.36:
		_colossus_step_timer = 0.0
		emit_colossus_step = true

	# Vivid Supercell-grade saturated team hues for crisp contrast on warm sunlit limestone
	var col_player: Color = Color(0.12, 0.50, 1.00)
	var col_player_flash: Color = Color(1.65, 1.72, 1.80)
	var col_enemy_cadet: Color = Color(0.95, 0.16, 0.26)
	var col_enemy_sprinter: Color = Color(1.04, 0.42, 0.16)
	var col_enemy_bruiser: Color = Color(0.68, 0.10, 0.24)
	var col_enemy_flash: Color = Color(1.75, 1.58, 1.48)
	var col_colossus_gold: Color = Color(1.04, 0.78, 0.16)
	var col_colossus_flash: Color = Color(1.65, 1.56, 1.10)

	var basis_knight: Basis = Basis.IDENTITY.scaled(Vector3(1.06, 1.06, 1.06))
	var basis_raider: Basis = Basis.IDENTITY.scaled(Vector3(1.06, 1.06, 1.06))
	var basis_sprinter: Basis = Basis.IDENTITY.rotated(Vector3.RIGHT, 0.18).scaled(Vector3(0.94, 0.96, 0.94))
	var basis_bruiser: Basis = Basis.IDENTITY.scaled(Vector3(1.42, 1.32, 1.42))

	# Fallback KO detector when engine didn't emit ring events this frame (zero-GC!)
	var ko_budget: int = 0 if skip_fallback_ko else 10
	for s in range(SwarmEngine.MAX_UNITS):
		if _prev_alive[s] == 1 and l_uactive[s] == 0:
			_prev_alive[s] = 0
			if ko_budget > 0:
				var py_old: float = _prev_slot_y[s]
				if py_old > SwarmEngine.BASE_Y + 26.0 and py_old < SwarmEngine.SHIELD_LINE_Y - 12.0:
					_spawn_ragdoll(to_3d_x(_prev_slot_x[s]), to_3d_z(py_old), _prev_slot_team[s], _prev_slot_kind[s])
					ko_budget -= 1

	for idx in range(engine.active_count):
		var slot: int = l_active[idx]
		var ux_raw: float = l_ux[slot]
		var uy_raw: float = l_uy[slot]
		var ux_val: float = ux_raw
		var uy_val: float = uy_raw
		if use_interp:
			var px0: float = l_prev_x[slot]
			var py0: float = l_prev_y[slot]
			if absf(ux_raw - px0) < 46.0 and absf(uy_raw - py0) < 46.0:
				ux_val = lerpf(px0, ux_raw, alpha)
				uy_val = lerpf(py0, uy_raw, alpha)

		var wx: float = (ux_val - HALF_W) * SCALE
		var wz: float = (uy_val - HALF_H) * SCALE
		var fl: float = l_uflash[slot]
		var team: int = l_uteam[slot]
		var kind: int = l_ukind[slot]

		_prev_alive[slot] = 1
		_prev_slot_x[slot] = ux_raw
		_prev_slot_y[slot] = uy_raw
		_prev_slot_team[slot] = team
		_prev_slot_kind[slot] = kind

		if team == SwarmEngine.TEAM_PLAYER:
			if kind == SwarmEngine.KIND_COLOSSUS:
				if c_cnt < MAX_CHAMPIONS:
					var sway: float = sin(t * 7.8 + float(slot)) * 0.08
					var stomp: float = absf(sin(t * 7.8 + float(slot))) * 0.14
					var cb: Basis = Basis.IDENTITY.rotated(Vector3.FORWARD, sway).scaled(Vector3(1.12, 1.12, 1.12))
					c_mm.set_instance_transform(c_cnt, Transform3D(cb, Vector3(wx, 0.04 + stomp, wz)))
					c_mm.set_instance_color(c_cnt, col_colossus_gold if fl <= 0.02 else col_colossus_gold.lerp(col_colossus_flash, fl))
					c_cnt += 1
					_push_blob_shadow(wx, wz, 1.48, 0.92)
					# Radiant Golden Aura Ring orbiting Colossus feet (8 glowing arc segments in FX pool)
					for a_i in range(6):
						var ang: float = t * 3.2 + float(a_i) * (TAU / 6.0)
						var ax: float = wx + cos(ang) * 1.45
						var az: float = wz + sin(ang) * 1.45
						_push_direct_fx(Vector3(ax, 0.14, az), Vector3(1.45, 0.24, 0.42), Color(1.42, 1.16, 0.30), 0.0, -ang + PI * 0.5)
					# Periodic golden shockwave footstep sparks!
					if emit_colossus_step:
						for st_i in range(5):
							var sang: float = float(st_i) * (TAU / 5.0) + t
							_spawn_fx(wx + cos(sang) * 0.9, 0.22, wz + sin(sang) * 0.9, cos(sang) * 4.4, 2.2, sin(sang) * 4.4, 0.34, 0.95, Color(1.35, 1.12, 0.32), true)
			else:
				p_mm.set_instance_transform(p_cnt, Transform3D(basis_knight, Vector3(wx, 0.02, wz)))
				p_mm.set_instance_color(p_cnt, col_player if fl <= 0.02 else col_player.lerp(col_player_flash, fl))
				p_cnt += 1
				_push_blob_shadow(wx, wz, 0.50, 0.85)
		else:
			var eb: Basis = basis_raider
			var ec: Color = col_enemy_cadet
			var sh_r: float = 0.52
			if kind == SwarmEngine.KIND_BRUISER:
				eb = basis_bruiser
				ec = col_enemy_bruiser
				sh_r = 0.76
			elif kind == SwarmEngine.KIND_SPRINTER:
				eb = basis_sprinter
				ec = col_enemy_sprinter
				sh_r = 0.44
			e_mm.set_instance_transform(e_cnt, Transform3D(eb, Vector3(wx, 0.02, wz)))
			e_mm.set_instance_color(e_cnt, ec if fl <= 0.02 else ec.lerp(col_enemy_flash, fl))
			e_cnt += 1
			_push_blob_shadow(wx, wz, sh_r, 0.86)

	p_mm.visible_instance_count = p_cnt
	e_mm.visible_instance_count = e_cnt
	c_mm.visible_instance_count = c_cnt


func _sync_ragdolls() -> void:
	var vis: int = 0
	var col_blue_ko: Color = Color(0.28, 0.72, 1.15)
	var col_red_ko: Color = Color(1.08, 0.28, 0.36)
	for i in range(MAX_RAGDOLLS):
		var life: float = _rd_life[i]
		if life <= 0.0:
			continue
		var frac: float = clampf(life / maxf(0.05, _rd_max_life[i]), 0.0, 1.0)
		var sc: float = _rd_scale[i] * (0.42 + frac * 0.68)
		var b: Basis = Basis.IDENTITY.rotated(Vector3.RIGHT, _rd_rx[i]).rotated(Vector3.UP, _rd_ry[i]).rotated(Vector3.FORWARD, _rd_rz[i]).scaled(Vector3(sc, sc, sc))
		var rx: float = _rd_x[i]
		var ry: float = _rd_y[i]
		var rz: float = _rd_z[i]
		ragdoll_mm.set_instance_transform(vis, Transform3D(b, Vector3(rx, ry, rz)))
		var base_c: Color = col_red_ko if _rd_team[i] == SwarmEngine.TEAM_ENEMY else col_blue_ko
		# Flash bright on initial launch then settle to team color
		ragdoll_mm.set_instance_color(vis, base_c.lerp(Color(1.5, 1.4, 1.2), clampf((frac - 0.72) * 3.5, 0.0, 1.0)))
		vis += 1
		# Shrinking grounded shadow tracks jump height!
		var h_atten: float = clampf(1.0 - ry * 0.14, 0.22, 1.0)
		_push_blob_shadow(rx, rz, 0.48 * sc * h_atten, 0.65 * frac * h_atten)
	ragdoll_mm.visible_instance_count = vis


func _sync_particles(engine: SwarmEngine) -> void:
	var l_plife: PackedFloat32Array = engine.plife
	var l_pmax: PackedFloat32Array = engine.pmax_life
	var l_px: PackedFloat32Array = engine.px
	var l_py: PackedFloat32Array = engine.py
	var l_pz: PackedFloat32Array = engine.pz
	var l_pscale: PackedFloat32Array = engine.pscale
	var l_pkind: PackedInt32Array = engine.pkind

	var p_mm: MultiMesh = particle_mm
	var vis: int = _fx_write_cursor
	var spin_t: float = engine.elapsed_time * 10.5

	# 1. Engine-driven particles (coins, hits, gate sparkles, Colossus slams)
	for i in range(SwarmEngine.MAX_PARTICLES):
		if vis >= MAX_TOTAL_PARTICLES:
			break
		var life: float = l_plife[i]
		if life <= 0.0:
			continue
		var frac: float = clampf(life / maxf(0.01, l_pmax[i]), 0.0, 1.0)
		var sc: float = l_pscale[i] * (0.42 + frac * 0.85)
		var wx: float = (l_px[i] - HALF_W) * SCALE
		var wz: float = (l_py[i] - HALF_H) * SCALE
		var wy: float = l_pz[i]
		var pk: int = l_pkind[i]
		var col: Color
		var b: Basis
		if pk == SwarmEngine.PARTICLE_GOLD_COIN:
			col = Color(1.30, 1.08, 0.22)
			b = Basis.IDENTITY.rotated(Vector3.UP, spin_t + float(i)).scaled(Vector3(sc * 1.45, sc * 0.42, sc * 1.45))
		elif pk == SwarmEngine.PARTICLE_GATE_CYAN:
			col = Color(0.32, 1.25, 1.45)
			b = Basis.IDENTITY.rotated(Vector3.UP, spin_t * 0.7 + float(i)).scaled(Vector3(sc * 1.15, sc * 1.15, sc * 1.15))
		elif pk == SwarmEngine.PARTICLE_COLOSSUS_SLAM:
			col = Color(1.42, 1.18, 0.34)
			b = Basis.IDENTITY.rotated(Vector3.UP, spin_t + float(i)).scaled(Vector3(sc * 1.55, sc * 1.55, sc * 1.55))
		elif pk == SwarmEngine.PARTICLE_HIT_RED:
			col = Color(1.30, 0.34, 0.44)
			b = Basis.IDENTITY.rotated(Vector3.RIGHT, spin_t + float(i)).scaled(Vector3(sc * 1.15, sc * 1.15, sc * 1.15))
		else:
			col = Color(0.34, 0.92, 1.40)
			b = Basis.IDENTITY.rotated(Vector3.RIGHT, spin_t + float(i)).scaled(Vector3(sc * 1.15, sc * 1.15, sc * 1.15))

		p_mm.set_instance_transform(vis, Transform3D(b, Vector3(wx, wy, wz)))
		p_mm.set_instance_color(vis, col)
		vis += 1

	# 2. Renderer-driven VFX pool (fortress rubble, KO sparks, gate sparkles, vault fountain coins)
	for i in range(MAX_FX_PARTICLES):
		if vis >= MAX_TOTAL_PARTICLES:
			break
		var life: float = _fx_life[i]
		if life <= 0.0:
			continue
		var frac: float = clampf(life / _fx_max_life[i], 0.0, 1.0)
		var sc: float = _fx_scale[i] * (0.38 + frac * 0.78)
		var ang: float = spin_t * 0.8 + float(i) * 1.3 + _fx_spin[i] * (1.0 - frac)
		var b: Basis
		if _fx_flat[i] == 1:
			b = Basis.IDENTITY.rotated(Vector3.UP, ang).scaled(Vector3(sc * 1.35, sc * 0.38, sc * 1.35))
		else:
			b = Basis.IDENTITY.rotated(Vector3.UP, ang).rotated(Vector3.RIGHT, ang * 0.7).scaled(Vector3(sc, sc, sc))
		p_mm.set_instance_transform(vis, Transform3D(b, Vector3(_fx_x[i], _fx_y[i], _fx_z[i])))
		p_mm.set_instance_color(vis, Color(_fx_r[i], _fx_g[i], _fx_b[i]))
		vis += 1

	p_mm.visible_instance_count = vis
