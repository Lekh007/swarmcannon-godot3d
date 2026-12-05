class_name SwarmEngine
extends RefCounted

# Logical arena dimensions (matches 420x720 portrait viewport)
const WORLD_WIDTH: float = 420.0
const WORLD_HEIGHT: float = 720.0
const ARENA_LEFT: float = 18.0
const ARENA_RIGHT: float = 402.0

const CANNON_Y: float = 668.0
const CANNON_MIN_X: float = 44.0
const CANNON_MAX_X: float = 376.0

const BASE_Y: float = 76.0
const BASE_HALF_W: float = 82.0
const BASE_HALF_H: float = 28.0
const VAULT_Y: float = 134.0
const VAULT_HALF_W: float = 74.0
const VAULT_HALF_H: float = 28.0

const SHIELD_LINE_Y: float = 656.0
const MAX_SHIELD_CHARGES: int = 3

const MAX_UNITS: int = 1024
const MAX_PARTICLES: int = 256

const GRID_COLS: int = 14
const GRID_ROWS: int = 24
const GRID_CELLS: int = GRID_COLS * GRID_ROWS # 336
const CELL_WIDTH: float = WORLD_WIDTH / float(GRID_COLS) # 30.0
const CELL_HEIGHT: float = WORLD_HEIGHT / float(GRID_ROWS) # 30.0
const INV_CELL_W: float = 1.0 / CELL_WIDTH
const INV_CELL_H: float = 1.0 / CELL_HEIGHT

const FIXED_DT: float = 1.0 / 60.0
const LOOT_FRENZY_DURATION: float = 5.0
const CHAMPION_CHARGE_MAX: float = 100.0

const TEAM_PLAYER: int = 0
const TEAM_ENEMY: int = 1

const KIND_CADET: int = 0
const KIND_COLOSSUS: int = 1
const KIND_SPRINTER: int = 2
const KIND_BRUISER: int = 3

const PHASE_PLAYING: int = 0
const PHASE_LOOT_FRENZY: int = 1
const PHASE_VICTORY: int = 2
const PHASE_DEFEAT: int = 3

const GATE_MUL: int = 0
const GATE_ADD: int = 1
const GATE_DIV: int = 2

const PARTICLE_HIT_BLUE: int = 0
const PARTICLE_HIT_RED: int = 1
const PARTICLE_GATE_CYAN: int = 2
const PARTICLE_GOLD_COIN: int = 3
const PARTICLE_COLOSSUS_SLAM: int = 4

# Archetype lookup tables indexed by kind (0=Cadet, 1=Colossus, 2=Sprinter, 3=Bruiser)
var ARCH_HP: PackedFloat32Array = PackedFloat32Array([22.0, 264.0, 14.0, 58.0])
var ARCH_SPEED: PackedFloat32Array = PackedFloat32Array([152.0, 114.0, 206.0, 108.0])
var ARCH_RADIUS: PackedFloat32Array = PackedFloat32Array([5.5, 12.1, 4.8, 7.4])
var ARCH_DAMAGE: PackedFloat32Array = PackedFloat32Array([12.0, 46.0, 9.0, 18.0])
var ARCH_BASE_DMG: PackedFloat32Array = PackedFloat32Array([5.0, 42.0, 3.5, 10.0])
var ARCH_MASS: PackedFloat32Array = PackedFloat32Array([1.0, 8.5, 0.7, 2.3])

# Pure SoA unit pools (1024 capacity, zero runtime allocations)
var ux: PackedFloat32Array = PackedFloat32Array()
var uy: PackedFloat32Array = PackedFloat32Array()
var uvx: PackedFloat32Array = PackedFloat32Array()
var uvy: PackedFloat32Array = PackedFloat32Array()
var uhp: PackedFloat32Array = PackedFloat32Array()
var umax_hp: PackedFloat32Array = PackedFloat32Array()
var uradius: PackedFloat32Array = PackedFloat32Array()
var uspeed: PackedFloat32Array = PackedFloat32Array()
var uflash: PackedFloat32Array = PackedFloat32Array()

var uactive: PackedInt32Array = PackedInt32Array()
var uteam: PackedInt32Array = PackedInt32Array()
var ukind: PackedInt32Array = PackedInt32Array()
var ulast_gate_id: PackedInt32Array = PackedInt32Array()

# O(1) free stack & dense active slot list
var free_stack: PackedInt32Array = PackedInt32Array()
var free_top: int = 0
var active_indices: PackedInt32Array = PackedInt32Array()
var slot_to_dense: PackedInt32Array = PackedInt32Array()
var active_count: int = 0
var player_count: int = 0
var enemy_count: int = 0

# Pre-allocated 14x24 spatial hash linked lists (zero alloc per tick)
var cell_head: PackedInt32Array = PackedInt32Array()
var unit_next: PackedInt32Array = PackedInt32Array()

# Pre-allocated pooled particles (SoA)
var px: PackedFloat32Array = PackedFloat32Array()
var py: PackedFloat32Array = PackedFloat32Array()
var pz: PackedFloat32Array = PackedFloat32Array()
var pvx: PackedFloat32Array = PackedFloat32Array()
var pvy: PackedFloat32Array = PackedFloat32Array()
var pvz: PackedFloat32Array = PackedFloat32Array()
var plife: PackedFloat32Array = PackedFloat32Array()
var pmax_life: PackedFloat32Array = PackedFloat32Array()
var pscale: PackedFloat32Array = PackedFloat32Array()
var pkind: PackedInt32Array = PackedInt32Array()
var particle_cursor: int = 0

# Game & stage state
var stage_number: int = 1
var stage_name: String = "Cobalt Breach"
var biome_id: int = 0
var is_endless: bool = false
var phase: int = PHASE_PLAYING
var elapsed_time: float = 0.0
var tick_count: int = 0

# Cannon state
var cannon_x: float = WORLD_WIDTH * 0.5
var cannon_target_x: float = WORLD_WIDTH * 0.5
var cannon_recoil: float = 0.0
var is_firing: bool = false
var fire_rate: float = 7.4
var fire_accum: float = 0.0
var champion_charge: float = 0.0
var shield_charges: int = MAX_SHIELD_CHARGES
var shield_flash: float = 0.0

# Enemy Stronghold & Gold Vault state
var base_hp: float = 180.0
var base_max_hp: float = 180.0
var base_hit_flash: float = 0.0
var enemy_spawn_timer: float = 0.0
var enemy_spawn_interval: float = 2.4
var enemy_wave_size: int = 4
var enemy_bruiser_chance: float = 0.0
var enemy_sprinter_chance: float = 0.0

var loot_timer: float = 0.0
var vault_hits: int = 0
var vault_flash: float = 0.0
var coins: int = 0
var stage_coins: int = 0
var total_kills: int = 0
var screen_shake: float = 0.0

# Stage entities: Arrays of lightweight Dictionaries (small count: 2..6 per stage)
# Gate: {id, kind, value, x, y, width, height, base_x, move_amp, move_speed, move_phase, div_parity, add_cd, flash}
var gates: Array[Dictionary] = []
# RevolvingDoor: {id, x, y, arm_length, thickness, angle, angular_speed, blades}
var revolving_doors: Array[Dictionary] = []
# SplitterPrism: {id, x, y, radius, flash}
var splitter_prisms: Array[Dictionary] = []

# Deterministic PRNG
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

# Frame audio event counters (drained by controller/audio_synth)
var sfx_cannon: int = 0
var sfx_gate_good: int = 0
var sfx_gate_bad: int = 0
var sfx_clash: int = 0
var sfx_champion: int = 0
var sfx_base_hit: int = 0
var sfx_frenzy_start: int = 0
var sfx_vault_coin: int = 0
var sfx_shield_hit: int = 0
var sfx_victory: int = 0
var sfx_defeat: int = 0


func _init() -> void:
	_allocate_pools()
	load_stage(1)


func _allocate_pools() -> void:
	ux.resize(MAX_UNITS)
	uy.resize(MAX_UNITS)
	uvx.resize(MAX_UNITS)
	uvy.resize(MAX_UNITS)
	uhp.resize(MAX_UNITS)
	umax_hp.resize(MAX_UNITS)
	uradius.resize(MAX_UNITS)
	uspeed.resize(MAX_UNITS)
	uflash.resize(MAX_UNITS)

	uactive.resize(MAX_UNITS)
	uteam.resize(MAX_UNITS)
	ukind.resize(MAX_UNITS)
	ulast_gate_id.resize(MAX_UNITS)

	free_stack.resize(MAX_UNITS)
	active_indices.resize(MAX_UNITS)
	slot_to_dense.resize(MAX_UNITS)

	cell_head.resize(GRID_CELLS)
	unit_next.resize(MAX_UNITS)

	px.resize(MAX_PARTICLES)
	py.resize(MAX_PARTICLES)
	pz.resize(MAX_PARTICLES)
	pvx.resize(MAX_PARTICLES)
	pvy.resize(MAX_PARTICLES)
	pvz.resize(MAX_PARTICLES)
	plife.resize(MAX_PARTICLES)
	pmax_life.resize(MAX_PARTICLES)
	pscale.resize(MAX_PARTICLES)
	pkind.resize(MAX_PARTICLES)

	clear_units()
	clear_particles()


func clear_units() -> void:
	active_count = 0
	player_count = 0
	enemy_count = 0
	free_top = MAX_UNITS
	for i in range(MAX_UNITS):
		uactive[i] = 0
		uhp[i] = 0.0
		ulast_gate_id[i] = 0
		slot_to_dense[i] = -1
		free_stack[i] = MAX_UNITS - 1 - i


func clear_particles() -> void:
	particle_cursor = 0
	for i in range(MAX_PARTICLES):
		plife[i] = 0.0


func reset_audio_events() -> void:
	sfx_cannon = 0
	sfx_gate_good = 0
	sfx_gate_bad = 0
	sfx_clash = 0
	sfx_champion = 0
	sfx_base_hit = 0
	sfx_frenzy_start = 0
	sfx_vault_coin = 0
	sfx_shield_hit = 0
	sfx_victory = 0
	sfx_defeat = 0


func load_stage(num: int) -> void:
	stage_number = maxi(1, num)
	is_endless = stage_number > 10
	rng.seed = 47200 + stage_number * 997

	clear_units()
	clear_particles()
	reset_audio_events()

	phase = PHASE_PLAYING
	elapsed_time = 0.0
	tick_count = 0
	cannon_x = WORLD_WIDTH * 0.5
	cannon_target_x = WORLD_WIDTH * 0.5
	cannon_recoil = 0.0
	fire_accum = 0.0
	champion_charge = 0.0
	shield_charges = MAX_SHIELD_CHARGES
	shield_flash = 0.0
	base_hit_flash = 0.0
	loot_timer = 0.0
	vault_hits = 0
	vault_flash = 0.0
	stage_coins = 0
	screen_shake = 0.0

	gates.clear()
	revolving_doors.clear()
	splitter_prisms.clear()

	_build_stage_layout(stage_number)
	base_hp = base_max_hp
	enemy_spawn_timer = 0.55


func _make_gate(id: int, kind: int, value: int, x: float, y: float, w: float = 112.0, move_amp: float = 0.0, move_speed: float = 1.2, move_phase: float = 0.0) -> Dictionary:
	return {
		"id": id,
		"kind": kind,
		"value": value,
		"x": x,
		"y": y,
		"width": w,
		"height": 22.0,
		"base_x": x,
		"move_amp": move_amp,
		"move_speed": move_speed,
		"move_phase": move_phase,
		"div_parity": 0,
		"add_cd": 0.0,
		"flash": 0.0,
	}


func _make_door(id: int, x: float, y: float, arm_length: float, angular_speed: float, blades: int = 2) -> Dictionary:
	return {
		"id": id,
		"x": x,
		"y": y,
		"arm_length": arm_length,
		"thickness": 11.0,
		"angle": 0.0,
		"angular_speed": angular_speed,
		"blades": blades,
	}


func _make_prism(id: int, x: float, y: float, radius: float = 20.0) -> Dictionary:
	return {
		"id": id,
		"x": x,
		"y": y,
		"radius": radius,
		"flash": 0.0,
	}


func _build_stage_layout(num: int) -> void:
	biome_id = ((num - 1) / 2) % 5
	match num:
		1:
			stage_name = "Cobalt Breach"
			base_max_hp = 180.0
			enemy_spawn_interval = 2.45
			enemy_wave_size = 4
			enemy_bruiser_chance = 0.0
			enemy_sprinter_chance = 0.0
			gates.append(_make_gate(101, GATE_MUL, 2, 128.0, 445.0, 120.0, 0.0, 0.0))
			gates.append(_make_gate(102, GATE_ADD, 10, 292.0, 445.0, 120.0, 28.0, 1.1))
			gates.append(_make_gate(103, GATE_MUL, 3, 210.0, 270.0, 108.0, 82.0, 1.35))
		2:
			stage_name = "Twin Oscillators"
			base_max_hp = 290.0
			enemy_spawn_interval = 2.25
			enemy_wave_size = 5
			enemy_bruiser_chance = 0.08
			enemy_sprinter_chance = 0.12
			gates.append(_make_gate(201, GATE_MUL, 2, 130.0, 485.0, 114.0, 45.0, 1.4, 0.0))
			gates.append(_make_gate(202, GATE_DIV, 2, 290.0, 485.0, 108.0, 45.0, 1.4, PI))
			gates.append(_make_gate(203, GATE_MUL, 3, 210.0, 305.0, 104.0, 96.0, 1.75))
		3:
			stage_name = "Clockwork Sweep"
			base_max_hp = 420.0
			enemy_spawn_interval = 2.10
			enemy_wave_size = 6
			enemy_bruiser_chance = 0.12
			enemy_sprinter_chance = 0.15
			gates.append(_make_gate(301, GATE_MUL, 2, 116.0, 505.0, 108.0, 24.0, 1.2))
			gates.append(_make_gate(302, GATE_ADD, 10, 304.0, 505.0, 108.0, 24.0, 1.2, PI))
			revolving_doors.append(_make_door(311, 210.0, 355.0, 74.0, 1.55, 2))
			gates.append(_make_gate(303, GATE_MUL, 2, 210.0, 225.0, 106.0, 90.0, 1.6))
		4:
			stage_name = "Foundry Crossfire"
			base_max_hp = 560.0
			enemy_spawn_interval = 1.95
			enemy_wave_size = 7
			enemy_bruiser_chance = 0.18
			enemy_sprinter_chance = 0.18
			revolving_doors.append(_make_door(411, 132.0, 395.0, 62.0, 1.85, 2))
			revolving_doors.append(_make_door(412, 288.0, 395.0, 62.0, -1.85, 2))
			gates.append(_make_gate(401, GATE_ADD, 10, 210.0, 520.0, 110.0, 88.0, 1.45))
			gates.append(_make_gate(402, GATE_MUL, 3, 210.0, 255.0, 102.0, 98.0, 1.9))
		5:
			stage_name = "Prism Refraction"
			base_max_hp = 720.0
			enemy_spawn_interval = 1.85
			enemy_wave_size = 8
			enemy_bruiser_chance = 0.18
			enemy_sprinter_chance = 0.22
			splitter_prisms.append(_make_prism(521, 210.0, 455.0, 22.0))
			gates.append(_make_gate(501, GATE_MUL, 2, 114.0, 325.0, 104.0, 20.0, 1.2))
			gates.append(_make_gate(502, GATE_MUL, 2, 306.0, 325.0, 104.0, 20.0, 1.2, PI))
			gates.append(_make_gate(503, GATE_DIV, 2, 210.0, 215.0, 92.0, 75.0, 1.8))
		6:
			stage_name = "Shatter Gauntlet"
			base_max_hp = 900.0
			enemy_spawn_interval = 1.75
			enemy_wave_size = 9
			enemy_bruiser_chance = 0.22
			enemy_sprinter_chance = 0.22
			splitter_prisms.append(_make_prism(621, 136.0, 465.0, 20.0))
			splitter_prisms.append(_make_prism(622, 284.0, 465.0, 20.0))
			gates.append(_make_gate(601, GATE_MUL, 3, 210.0, 350.0, 100.0, 102.0, 2.0))
			gates.append(_make_gate(602, GATE_DIV, 2, 128.0, 235.0, 96.0, 42.0, 1.65))
			gates.append(_make_gate(603, GATE_ADD, 12, 292.0, 235.0, 96.0, 42.0, 1.65, PI))
		7:
			stage_name = "Molten Grinder"
			base_max_hp = 1100.0
			enemy_spawn_interval = 1.68
			enemy_wave_size = 10
			enemy_bruiser_chance = 0.26
			enemy_sprinter_chance = 0.20
			revolving_doors.append(_make_door(711, 210.0, 380.0, 78.0, 1.5, 4))
			gates.append(_make_gate(701, GATE_MUL, 2, 122.0, 518.0, 106.0, 36.0, 1.55))
			gates.append(_make_gate(702, GATE_ADD, 12, 298.0, 518.0, 106.0, 36.0, 1.55, PI))
			gates.append(_make_gate(703, GATE_MUL, 3, 210.0, 235.0, 98.0, 102.0, 2.15))
		8:
			stage_name = "Siege Labyrinth"
			base_max_hp = 1320.0
			enemy_spawn_interval = 1.58
			enemy_wave_size = 11
			enemy_bruiser_chance = 0.28
			enemy_sprinter_chance = 0.24
			revolving_doors.append(_make_door(811, 120.0, 340.0, 56.0, 2.0, 2))
			revolving_doors.append(_make_door(812, 300.0, 340.0, 56.0, -2.0, 2))
			splitter_prisms.append(_make_prism(821, 210.0, 445.0, 22.0))
			gates.append(_make_gate(801, GATE_MUL, 2, 210.0, 535.0, 108.0, 88.0, 1.7))
			gates.append(_make_gate(802, GATE_MUL, 3, 210.0, 225.0, 96.0, 98.0, 2.2))
		9:
			stage_name = "Aether Convergence"
			base_max_hp = 1540.0
			enemy_spawn_interval = 1.50
			enemy_wave_size = 12
			enemy_bruiser_chance = 0.30
			enemy_sprinter_chance = 0.26
			gates.append(_make_gate(901, GATE_MUL, 2, 210.0, 530.0, 104.0, 94.0, 1.85))
			splitter_prisms.append(_make_prism(921, 210.0, 420.0, 21.0))
			gates.append(_make_gate(902, GATE_MUL, 3, 126.0, 305.0, 98.0, 34.0, 1.9))
			gates.append(_make_gate(903, GATE_DIV, 2, 294.0, 305.0, 98.0, 34.0, 1.9, PI))
			revolving_doors.append(_make_door(911, 210.0, 210.0, 68.0, -2.1, 2))
		10:
			stage_name = "Citadel Overlord"
			base_max_hp = 1800.0
			enemy_spawn_interval = 1.42
			enemy_wave_size = 13
			enemy_bruiser_chance = 0.32
			enemy_sprinter_chance = 0.26
			gates.append(_make_gate(1001, GATE_ADD, 15, 118.0, 535.0, 102.0, 30.0, 1.6))
			gates.append(_make_gate(1002, GATE_MUL, 2, 302.0, 535.0, 102.0, 30.0, 1.6, PI))
			splitter_prisms.append(_make_prism(1021, 148.0, 435.0, 19.0))
			splitter_prisms.append(_make_prism(1022, 272.0, 435.0, 19.0))
			revolving_doors.append(_make_door(1011, 210.0, 330.0, 74.0, 1.95, 4))
			gates.append(_make_gate(1003, GATE_MUL, 3, 210.0, 220.0, 98.0, 104.0, 2.3))
		_:
			# Endless Mode (Stage 11+)
			var tier: int = num - 10
			stage_name = "Endless Sector %d" % tier
			base_max_hp = 1800.0 + float(tier) * 340.0
			enemy_spawn_interval = maxf(0.88, 1.42 - float(tier) * 0.04)
			enemy_wave_size = mini(22, 13 + tier)
			enemy_bruiser_chance = minf(0.42, 0.30 + float(tier) * 0.015)
			enemy_sprinter_chance = minf(0.32, 0.24 + float(tier) * 0.01)

			var base_id: int = num * 100
			var mul_val: int = 3 if (tier % 2 == 1) else 2
			gates.append(_make_gate(base_id + 1, GATE_MUL, mul_val, 130.0, 520.0, 102.0, 46.0, 1.7 + float(tier % 3) * 0.2))
			gates.append(_make_gate(base_id + 2, GATE_ADD, 10 + (tier % 3) * 3, 290.0, 520.0, 102.0, 46.0, 1.7, PI))
			gates.append(_make_gate(base_id + 3, GATE_MUL, 3, 210.0, 240.0, 96.0, 102.0, 2.1 + float(tier % 4) * 0.15))
			if tier % 2 == 0:
				gates.append(_make_gate(base_id + 4, GATE_DIV, 2, 210.0, 375.0, 90.0, 95.0, 1.85, 1.2))
			var door_blades: int = 4 if (tier % 3 == 0) else 2
			var door_speed: float = (1.7 + float(tier % 4) * 0.22) * (1.0 if tier % 2 == 0 else -1.0)
			revolving_doors.append(_make_door(base_id + 11, 210.0, 355.0, 72.0, door_speed, door_blades))
			splitter_prisms.append(_make_prism(base_id + 21, 135.0 + rng.randf_range(-12.0, 12.0), 435.0, 20.0))
			if tier >= 2:
				splitter_prisms.append(_make_prism(base_id + 22, 285.0 + rng.randf_range(-12.0, 12.0), 435.0, 20.0))


func set_custom_gates(custom_gates: Array[Dictionary]) -> void:
	gates = custom_gates


func spawn_unit(x: float, y: float, team: int, kind: int = KIND_CADET, vx: float = 0.0, vy: float = 0.0, last_gate_id: int = 0) -> int:
	if free_top <= 0:
		return -1
	free_top -= 1
	var slot: int = free_stack[free_top]

	uactive[slot] = 1
	uteam[slot] = team
	ukind[slot] = kind
	ulast_gate_id[slot] = last_gate_id

	var hp_val: float = ARCH_HP[kind]
	var spd_val: float = ARCH_SPEED[kind]
	if team == TEAM_ENEMY:
		var stage_scale: float = 1.0 + float(stage_number - 1) * 0.06
		hp_val *= stage_scale
		spd_val *= 0.86

	ux[slot] = clampf(x, ARENA_LEFT + 6.0, ARENA_RIGHT - 6.0)
	uy[slot] = y
	uvx[slot] = vx
	uvy[slot] = vy if vy != 0.0 else (-spd_val if team == TEAM_PLAYER else spd_val)
	uhp[slot] = hp_val
	umax_hp[slot] = hp_val
	uradius[slot] = ARCH_RADIUS[kind]
	uspeed[slot] = spd_val
	uflash[slot] = 0.0

	var d: int = active_count
	active_indices[d] = slot
	slot_to_dense[slot] = d
	active_count += 1
	if team == TEAM_PLAYER:
		player_count += 1
	else:
		enemy_count += 1
	return slot


func _kill_slot(slot: int) -> void:
	if uactive[slot] == 0:
		return
	uactive[slot] = 0
	if uteam[slot] == TEAM_PLAYER:
		player_count -= 1
	else:
		enemy_count -= 1
		total_kills += 1

	var d: int = slot_to_dense[slot]
	active_count -= 1
	if d < active_count:
		var last_slot: int = active_indices[active_count]
		active_indices[d] = last_slot
		slot_to_dense[last_slot] = d
	slot_to_dense[slot] = -1
	free_stack[free_top] = slot
	free_top += 1


func spawn_particle(x: float, y: float, z: float, vx: float, vy: float, vz: float, life: float, scale_val: float, kind: int) -> void:
	var idx: int = particle_cursor
	particle_cursor = (particle_cursor + 1) % MAX_PARTICLES
	px[idx] = x
	py[idx] = y
	pz[idx] = z
	pvx[idx] = vx
	pvy[idx] = vy
	pvz[idx] = vz
	plife[idx] = life
	pmax_life[idx] = life
	pscale[idx] = scale_val
	pkind[idx] = kind


func launch_champion() -> bool:
	if phase != PHASE_PLAYING and phase != PHASE_LOOT_FRENZY:
		return false
	if champion_charge < CHAMPION_CHARGE_MAX:
		return false
	champion_charge = 0.0
	var slot: int = spawn_unit(cannon_x, CANNON_Y - 22.0, TEAM_PLAYER, KIND_COLOSSUS, 0.0, -145.0, 0)
	if slot >= 0:
		cannon_recoil = 1.0
		screen_shake = maxf(screen_shake, 0.42)
		sfx_champion += 1
		for _p in range(10):
			var ang: float = rng.randf_range(0.0, TAU)
			var spd: float = rng.randf_range(40.0, 120.0)
			spawn_particle(cannon_x, CANNON_Y - 18.0, 0.5, cos(ang) * spd, sin(ang) * spd, rng.randf_range(2.5, 6.0), 0.45, 1.3, PARTICLE_COLOSSUS_SLAM)
		return true
	return false


func damage_stronghold(amount: float) -> void:
	if phase != PHASE_PLAYING:
		return
	base_hp = maxf(0.0, base_hp - amount)
	base_hit_flash = 1.0
	sfx_base_hit += 1
	if base_hp <= 0.0:
		_enter_loot_frenzy()


func _enter_loot_frenzy() -> void:
	phase = PHASE_LOOT_FRENZY
	loot_timer = LOOT_FRENZY_DURATION
	vault_hits = 0
	vault_flash = 1.0
	screen_shake = 0.7
	sfx_frenzy_start += 1

	# Clear all enemy units in celebratory shatter burst
	var idx: int = active_count - 1
	while idx >= 0:
		var s: int = active_indices[idx]
		if uteam[s] == TEAM_ENEMY:
			spawn_particle(ux[s], uy[s], 0.4, rng.randf_range(-65.0, 65.0), rng.randf_range(-65.0, 65.0), rng.randf_range(3.0, 7.0), 0.55, 1.1, PARTICLE_HIT_RED)
			_kill_slot(s)
		idx -= 1

	for _k in range(18):
		spawn_particle(WORLD_WIDTH * 0.5 + rng.randf_range(-70.0, 70.0), BASE_Y + rng.randf_range(-16.0, 24.0), 1.0, rng.randf_range(-110.0, 110.0), rng.randf_range(-30.0, 110.0), rng.randf_range(4.0, 9.0), 0.75, 1.4, PARTICLE_GOLD_COIN)


func set_cannon_target_x(target_x: float) -> void:
	cannon_target_x = clampf(target_x, CANNON_MIN_X, CANNON_MAX_X)


func steer_cannon(delta_x: float) -> void:
	cannon_target_x = clampf(cannon_target_x + delta_x, CANNON_MIN_X, CANNON_MAX_X)


func step_fixed(dt: float = FIXED_DT) -> void:
	elapsed_time += dt
	tick_count += 1

	# Decay visual timers
	cannon_recoil = maxf(0.0, cannon_recoil - dt * 6.5)
	base_hit_flash = maxf(0.0, base_hit_flash - dt * 5.0)
	vault_flash = maxf(0.0, vault_flash - dt * 5.5)
	shield_flash = maxf(0.0, shield_flash - dt * 3.5)
	screen_shake = maxf(0.0, screen_shake - dt * 2.8)

	# Smooth cannon tracking
	cannon_x = lerpf(cannon_x, cannon_target_x, minf(1.0, dt * 18.0))
	cannon_x = clampf(cannon_x, CANNON_MIN_X, CANNON_MAX_X)

	_update_particles(dt)

	if phase == PHASE_VICTORY or phase == PHASE_DEFEAT:
		return

	_update_stage_mechanisms(dt)

	if phase == PHASE_PLAYING:
		_update_cannon_fire(dt, 1.0)
		_update_enemy_waves(dt)
	elif phase == PHASE_LOOT_FRENZY:
		# Rapid overdrive fire during 5-second Loot Frenzy!
		_update_cannon_fire(dt, 2.35)
		loot_timer -= dt
		if loot_timer <= 0.0:
			loot_timer = 0.0
			phase = PHASE_VICTORY
			var stage_bonus: int = 60 + stage_number * 25
			coins += stage_bonus
			stage_coins += stage_bonus
			sfx_victory += 1
			return

	_integrate_units(dt)
	_apply_revolving_doors(dt)
	_apply_splitter_prisms()
	_apply_gates()
	_resolve_spatial_collisions(dt)
	_resolve_goals_and_deaths()


func _update_stage_mechanisms(dt: float) -> void:
	for i in range(gates.size()):
		var g: Dictionary = gates[i]
		var amp: float = g["move_amp"]
		if amp > 0.01:
			var bx: float = g["base_x"]
			var spd: float = g["move_speed"]
			var ph: float = g["move_phase"]
			var nx: float = bx + sin(elapsed_time * spd + ph) * amp
			var half_w: float = float(g["width"]) * 0.5
			g["x"] = clampf(nx, ARENA_LEFT + half_w + 4.0, ARENA_RIGHT - half_w - 4.0)
		if float(g["add_cd"]) > 0.0:
			g["add_cd"] = maxf(0.0, float(g["add_cd"]) - dt)
		if float(g["flash"]) > 0.0:
			g["flash"] = maxf(0.0, float(g["flash"]) - dt * 5.0)

	for i in range(revolving_doors.size()):
		var d: Dictionary = revolving_doors[i]
		d["angle"] = wrapf(float(d["angle"]) + float(d["angular_speed"]) * dt, -PI, PI)

	for i in range(splitter_prisms.size()):
		var p: Dictionary = splitter_prisms[i]
		if float(p["flash"]) > 0.0:
			p["flash"] = maxf(0.0, float(p["flash"]) - dt * 5.0)


func _update_cannon_fire(dt: float, rate_mult: float) -> void:
	if not is_firing and phase != PHASE_LOOT_FRENZY:
		return
	fire_accum += dt * fire_rate * rate_mult
	while fire_accum >= 1.0:
		fire_accum -= 1.0
		var spread: float = rng.randf_range(-16.0, 16.0)
		var slot: int = spawn_unit(cannon_x + rng.randf_range(-4.0, 4.0), CANNON_Y - 18.0, TEAM_PLAYER, KIND_CADET, spread, -225.0, 0)
		if slot >= 0:
			cannon_recoil = 0.65
			sfx_cannon += 1
			if phase == PHASE_PLAYING:
				champion_charge = minf(CHAMPION_CHARGE_MAX, champion_charge + 2.2)


func _update_enemy_waves(dt: float) -> void:
	enemy_spawn_timer -= dt
	if enemy_spawn_timer > 0.0:
		return
	enemy_spawn_timer = enemy_spawn_interval
	var count_to_spawn: int = enemy_wave_size
	for _k in range(count_to_spawn):
		var roll: float = rng.randf()
		var kind: int = KIND_CADET
		if roll < enemy_bruiser_chance:
			kind = KIND_BRUISER
		elif roll < enemy_bruiser_chance + enemy_sprinter_chance:
			kind = KIND_SPRINTER
		var sx: float = WORLD_WIDTH * 0.5 + rng.randf_range(-74.0, 74.0)
		var sy: float = BASE_Y + 34.0 + rng.randf_range(-6.0, 14.0)
		spawn_unit(sx, sy, TEAM_ENEMY, kind, rng.randf_range(-18.0, 18.0), ARCH_SPEED[kind] * 0.85, 0)


func _integrate_units(dt: float) -> void:
	var l_ux: PackedFloat32Array = ux
	var l_uy: PackedFloat32Array = uy
	var l_uvx: PackedFloat32Array = uvx
	var l_uvy: PackedFloat32Array = uvy
	var l_urad: PackedFloat32Array = uradius
	var l_uspd: PackedFloat32Array = uspeed
	var l_uflash: PackedFloat32Array = uflash
	var l_uteam: PackedInt32Array = uteam
	var l_active: PackedInt32Array = active_indices

	var target_goal_x: float = WORLD_WIDTH * 0.5
	var blend: float = minf(1.0, dt * 6.0)
	var damp_x: float = maxf(0.0, 1.0 - dt * 4.2)

	for idx in range(active_count):
		var i: int = l_active[idx]
		var team: int = l_uteam[i]
		var spd: float = l_uspd[i]
		var cur_x: float = l_ux[i]
		var cur_y: float = l_uy[i]

		var desired_vy: float = -spd if team == TEAM_PLAYER else spd
		var desired_vx: float = 0.0
		if team == TEAM_PLAYER and cur_y < 200.0:
			# Funnel gently toward Stronghold / Gold Vault
			desired_vx = clampf((target_goal_x - cur_x) * 1.4, -spd * 0.65, spd * 0.65)
		elif team == TEAM_ENEMY and cur_y > 540.0:
			desired_vx = clampf((cannon_x - cur_x) * 0.75, -spd * 0.5, spd * 0.5)

		var nvx: float = l_uvx[i] * damp_x + desired_vx * blend
		var nvy: float = lerpf(l_uvy[i], desired_vy, blend)

		cur_x += nvx * dt
		cur_y += nvy * dt

		var r: float = l_urad[i]
		var min_x: float = ARENA_LEFT + r
		var max_x: float = ARENA_RIGHT - r
		if cur_x < min_x:
			cur_x = min_x
			nvx = absf(nvx) * 0.4
		elif cur_x > max_x:
			cur_x = max_x
			nvx = -absf(nvx) * 0.4

		l_ux[i] = cur_x
		l_uy[i] = cur_y
		l_uvx[i] = nvx
		l_uvy[i] = nvy

		var fl: float = l_uflash[i]
		if fl > 0.0:
			l_uflash[i] = maxf(0.0, fl - dt * 6.5)


func _apply_revolving_doors(dt: float) -> void:
	if revolving_doors.is_empty():
		return
	var l_ux: PackedFloat32Array = ux
	var l_uy: PackedFloat32Array = uy
	var l_uvx: PackedFloat32Array = uvx
	var l_uvy: PackedFloat32Array = uvy
	var l_urad: PackedFloat32Array = uradius
	var l_active: PackedInt32Array = active_indices

	for d_idx in range(revolving_doors.size()):
		var door: Dictionary = revolving_doors[d_idx]
		var cx: float = door["x"]
		var cy: float = door["y"]
		var arm: float = door["arm_length"]
		var thick: float = float(door["thickness"]) * 0.5
		var base_ang: float = door["angle"]
		var omega: float = door["angular_speed"]
		var blades: int = door["blades"]
		var reach: float = arm + 16.0
		var reach_sq: float = reach * reach
		var step_ang: float = PI if blades == 2 else (PI * 0.5)

		for idx in range(active_count):
			var i: int = l_active[idx]
			var dx: float = l_ux[i] - cx
			var dy: float = l_uy[i] - cy
			if dx * dx + dy * dy > reach_sq:
				continue

			var r: float = l_urad[i]
			var min_dist: float = thick + r
			var min_dist_sq: float = min_dist * min_dist

			# Check blades (each line segment spans -arm to +arm for 2 blades, or 2 perpendicular axes for 4 blades)
			var axis_count: int = 1 if blades == 2 else 2
			for b in range(axis_count):
				var ang: float = base_ang + float(b) * step_ang
				var dir_x: float = cos(ang)
				var dir_y: float = sin(ang)
				var proj: float = clampf(dx * dir_x + dy * dir_y, -arm, arm)
				var closest_x: float = cx + dir_x * proj
				var closest_y: float = cy + dir_y * proj
				var sep_x: float = l_ux[i] - closest_x
				var sep_y: float = l_uy[i] - closest_y
				var dist_sq: float = sep_x * sep_x + sep_y * sep_y
				if dist_sq < min_dist_sq:
					var dist: float = sqrt(dist_sq)
					var nx: float
					var ny: float
					if dist > 0.001:
						nx = sep_x / dist
						ny = sep_y / dist
					else:
						nx = -dir_y
						ny = dir_x
					var push: float = min_dist - dist
					l_ux[i] += nx * push
					l_uy[i] += ny * push
					# Tangential sweep impulse from rotating arm
					var tang_x: float = -dir_y * omega * proj
					var tang_y: float = dir_x * omega * proj
					l_uvx[i] += (nx * 140.0 + tang_x * 0.7) * dt * 10.0
					l_uvy[i] += (ny * 140.0 + tang_y * 0.7) * dt * 10.0


func _apply_splitter_prisms() -> void:
	if splitter_prisms.is_empty():
		return
	var current_active: int = active_count
	for p_idx in range(splitter_prisms.size()):
		var prism: Dictionary = splitter_prisms[p_idx]
		var px_pos: float = prism["x"]
		var py_pos: float = prism["y"]
		var prad: float = prism["radius"]
		var pid: int = prism["id"]

		for idx in range(current_active):
			var i: int = active_indices[idx]
			if uactive[i] == 0 or uhp[i] <= 0.0:
				continue
			var dx: float = ux[i] - px_pos
			var dy: float = uy[i] - py_pos
			var hit_r: float = prad + uradius[i]
			var dist_sq: float = dx * dx + dy * dy
			if dist_sq >= hit_r * hit_r:
				continue

			var dist: float = maxf(0.001, sqrt(dist_sq))
			var nx: float = dx / dist
			var ny: float = dy / dist
			ux[i] = px_pos + nx * (hit_r + 1.5)
			uy[i] = py_pos + ny * (hit_r + 1.5)

			if uteam[i] == TEAM_PLAYER and ulast_gate_id[i] != pid:
				ulast_gate_id[i] = pid
				prism["flash"] = 1.0
				# Refract original left & spawn twin refracted right
				var orig_kind: int = ukind[i]
				uvx[i] = -115.0
				uvy[i] = -uspeed[i]
				if orig_kind != KIND_COLOSSUS:
					spawn_unit(px_pos + hit_r + 2.0, py_pos - 4.0, TEAM_PLAYER, orig_kind, 115.0, -uspeed[i], pid)
				sfx_gate_good += 1
				spawn_particle(px_pos, py_pos, 0.8, rng.randf_range(-55.0, 55.0), rng.randf_range(-55.0, 55.0), 3.2, 0.32, 0.9, PARTICLE_GATE_CYAN)
			else:
				# Smooth diamond deflection
				uvx[i] += (1.0 if dx >= 0.0 else -1.0) * 85.0


func _apply_gates() -> void:
	if gates.is_empty():
		return
	var snapshot_count: int = active_count
	for g_idx in range(gates.size()):
		var g: Dictionary = gates[g_idx]
		var gid: int = g["id"]
		var gkind: int = g["kind"]
		var gval: int = g["value"]
		var gx: float = g["x"]
		var gy: float = g["y"]
		var half_w: float = float(g["width"]) * 0.5
		var half_h: float = float(g["height"]) * 0.5

		for idx in range(snapshot_count):
			var i: int = active_indices[idx]
			if uactive[i] == 0 or uhp[i] <= 0.0:
				continue
			if uteam[i] != TEAM_PLAYER:
				continue
			if ulast_gate_id[i] == gid:
				continue

			var x: float = ux[i]
			var y: float = uy[i]
			if absf(x - gx) > half_w or absf(y - gy) > half_h:
				continue

			# Single-pass anti-infinite-multiply guard: stamp original immediately
			ulast_gate_id[i] = gid
			var unit_kind: int = ukind[i]

			if gkind == GATE_MUL:
				g["flash"] = 1.0
				sfx_gate_good += 1
				if phase == PHASE_PLAYING:
					champion_charge = minf(CHAMPION_CHARGE_MAX, champion_charge + 0.55)
				var clones: int = maxi(0, gval - 1)
				# Cap colossal multiplication to +1 so giant titans stay balanced
				if unit_kind == KIND_COLOSSUS:
					clones = mini(clones, 1)
				for c in range(clones):
					var offset_x: float = (float(c) - float(clones - 1) * 0.5) * 11.0 + rng.randf_range(-3.0, 3.0)
					var offset_y: float = rng.randf_range(-5.0, 5.0)
					spawn_unit(x + offset_x, y + offset_y, TEAM_PLAYER, unit_kind, uvx[i] + offset_x * 2.2, uvy[i], gid)
				spawn_particle(x, y, 0.7, rng.randf_range(-40.0, 40.0), rng.randf_range(-40.0, 20.0), 3.0, 0.28, 0.85, PARTICLE_GATE_CYAN)
			elif gkind == GATE_ADD:
				g["flash"] = 1.0
				if float(g["add_cd"]) <= 0.0:
					g["add_cd"] = 0.55
					sfx_gate_good += 1
					if phase == PHASE_PLAYING:
						champion_charge = minf(CHAMPION_CHARGE_MAX, champion_charge + 1.5)
					for c in range(gval):
						var ox: float = rng.randf_range(-half_w * 0.65, half_w * 0.65)
						var oy: float = rng.randf_range(-8.0, 8.0)
						spawn_unit(gx + ox, gy + oy, TEAM_PLAYER, KIND_CADET, ox * 0.8, -ARCH_SPEED[KIND_CADET], gid)
					spawn_particle(gx, gy, 0.8, rng.randf_range(-50.0, 50.0), -30.0, 3.5, 0.35, 1.0, PARTICLE_GATE_CYAN)
			elif gkind == GATE_DIV:
				g["flash"] = 1.0
				var parity: int = int(g["div_parity"]) + 1
				g["div_parity"] = parity
				if unit_kind != KIND_COLOSSUS and (parity % maxi(2, gval)) != 0:
					uhp[i] = 0.0
					sfx_gate_bad += 1
					spawn_particle(x, y, 0.6, rng.randf_range(-50.0, 50.0), rng.randf_range(-40.0, 40.0), 2.8, 0.3, 0.85, PARTICLE_HIT_RED)


func _resolve_spatial_collisions(dt: float) -> void:
	# 1. Clear 14x24 spatial hash heads (336 ints)
	cell_head.fill(-1)

	var l_ux: PackedFloat32Array = ux
	var l_uy: PackedFloat32Array = uy
	var l_uvx: PackedFloat32Array = uvx
	var l_uvy: PackedFloat32Array = uvy
	var l_uhp: PackedFloat32Array = uhp
	var l_urad: PackedFloat32Array = uradius
	var l_uflash: PackedFloat32Array = uflash
	var l_uteam: PackedInt32Array = uteam
	var l_ukind: PackedInt32Array = ukind
	var l_active: PackedInt32Array = active_indices
	var l_head: PackedInt32Array = cell_head
	var l_next: PackedInt32Array = unit_next

	var n: int = active_count
	# 2. Insert all active units into 14x24 grid
	for idx in range(n):
		var slot: int = l_active[idx]
		var col: int = clampi(int(l_ux[slot] * INV_CELL_W), 0, GRID_COLS - 1)
		var row: int = clampi(int(l_uy[slot] * INV_CELL_H), 0, GRID_ROWS - 1)
		var cell: int = row * GRID_COLS + col
		l_next[slot] = l_head[cell]
		l_head[cell] = slot

	# 3. Same-team separation & opposing-team clash (bounded per-unit checks for strict O(N) at 450+ units)
	var clash_scale: float = dt * 6.0
	for idx in range(n):
		var i: int = l_active[idx]
		if l_uhp[i] <= 0.0:
			continue

		var xi: float = l_ux[i]
		var yi: float = l_uy[i]
		var ri: float = l_urad[i]
		var ti: int = l_uteam[i]
		var ki: int = l_ukind[i]

		var col: int = clampi(int(xi * INV_CELL_W), 0, GRID_COLS - 1)
		var row: int = clampi(int(yi * INV_CELL_H), 0, GRID_ROWS - 1)
		var r0: int = maxi(0, row - 1)
		var r1: int = mini(GRID_ROWS - 1, row + 1)
		var c0: int = maxi(0, col - 1)
		var c1: int = mini(GRID_COLS - 1, col + 1)

		var checks: int = 0
		var r_iter: int = r0
		while r_iter <= r1 and checks < 14:
			var row_base: int = r_iter * GRID_COLS
			var c_iter: int = c0
			while c_iter <= c1 and checks < 14:
				var j: int = l_head[row_base + c_iter]
				while j != -1 and checks < 14:
					if j > i and l_uhp[j] > 0.0:
						checks += 1
						var dx: float = l_ux[j] - xi
						var dy: float = l_uy[j] - yi
						var min_d: float = ri + l_urad[j]
						var dist_sq: float = dx * dx + dy * dy
						if dist_sq < min_d * min_d:
							var dist: float = sqrt(dist_sq)
							var nx: float
							var ny: float
							if dist > 0.001:
								nx = dx / dist
								ny = dy / dist
							else:
								nx = 1.0
								ny = 0.0
							var overlap: float = min_d - dist

							if ti == l_uteam[j]:
								# Same-team soft separation
								var push: float = overlap * 0.36
								xi -= nx * push
								yi -= ny * push
								l_ux[j] += nx * push
								l_uy[j] += ny * push
							else:
								# Opposing-team clash!
								var kj: int = l_ukind[j]
								var mi: float = ARCH_MASS[ki]
								var mj: float = ARCH_MASS[kj]
								var inv_m: float = 1.0 / (mi + mj)
								var pi_push: float = overlap * (mj * inv_m)
								var pj_push: float = overlap * (mi * inv_m)
								xi -= nx * pi_push
								yi -= ny * pi_push
								l_ux[j] += nx * pj_push
								l_uy[j] += ny * pj_push

								# Mutual melee damage
								var dmg_i_to_j: float = ARCH_DAMAGE[ki] * clash_scale
								var dmg_j_to_i: float = ARCH_DAMAGE[kj] * clash_scale
								l_uhp[j] -= dmg_i_to_j
								l_uhp[i] -= dmg_j_to_i
								l_uflash[i] = 0.85
								l_uflash[j] = 0.85

								# Colossus knockback punch
								if ki == KIND_COLOSSUS:
									l_uvx[j] += nx * 130.0
									l_uvy[j] += ny * 130.0
								elif kj == KIND_COLOSSUS:
									l_uvx[i] -= nx * 130.0
									l_uvy[i] -= ny * 130.0

								if sfx_clash < 3:
									sfx_clash += 1
								if l_uhp[j] <= 0.0:
									var p_col: int = PARTICLE_HIT_RED if l_uteam[j] == TEAM_ENEMY else PARTICLE_HIT_BLUE
									spawn_particle(l_ux[j], l_uy[j], 0.45, nx * 55.0, ny * 55.0, 3.0, 0.3, 0.85, p_col)
									if ti == TEAM_PLAYER and phase == PHASE_PLAYING:
										champion_charge = minf(CHAMPION_CHARGE_MAX, champion_charge + 1.2)
										coins += 1
										stage_coins += 1
								if l_uhp[i] <= 0.0:
									var p_col2: int = PARTICLE_HIT_RED if ti == TEAM_ENEMY else PARTICLE_HIT_BLUE
									spawn_particle(xi, yi, 0.45, -nx * 55.0, -ny * 55.0, 3.0, 0.3, 0.85, p_col2)
									break
					j = l_next[j]
				c_iter += 1
			r_iter += 1

		l_ux[i] = clampf(xi, ARENA_LEFT + ri, ARENA_RIGHT - ri)
		l_uy[i] = yi


func _resolve_goals_and_deaths() -> void:
	var idx: int = active_count - 1
	while idx >= 0:
		var s: int = active_indices[idx]
		if uhp[s] <= 0.0:
			_kill_slot(s)
			idx -= 1
			continue

		var team: int = uteam[s]
		var x: float = ux[s]
		var y: float = uy[s]
		var kind: int = ukind[s]

		if team == TEAM_PLAYER:
			if phase == PHASE_PLAYING:
				if y <= BASE_Y + BASE_HALF_H and absf(x - WORLD_WIDTH * 0.5) <= BASE_HALF_W + uradius[s]:
					var dmg: float = ARCH_BASE_DMG[kind]
					spawn_particle(x, BASE_Y + BASE_HALF_H, 0.7, rng.randf_range(-55.0, 55.0), rng.randf_range(20.0, 70.0), 3.4, 0.35, 0.95, PARTICLE_HIT_BLUE)
					_kill_slot(s)
					damage_stronghold(dmg)
					if phase == PHASE_LOOT_FRENZY:
						break
					idx = mini(idx - 1, active_count - 1)
					continue
			elif phase == PHASE_LOOT_FRENZY:
				if y <= VAULT_Y + VAULT_HALF_H and absf(x - WORLD_WIDTH * 0.5) <= VAULT_HALF_W + uradius[s]:
					vault_hits += 1
					vault_flash = 1.0
					var payout: int = 8 if kind == KIND_COLOSSUS else 2
					coins += payout
					stage_coins += payout
					sfx_vault_coin += 1
					spawn_particle(x, VAULT_Y, 1.0, rng.randf_range(-70.0, 70.0), rng.randf_range(25.0, 95.0), rng.randf_range(4.0, 8.0), 0.55, 1.15, PARTICLE_GOLD_COIN)
					_kill_slot(s)
					idx -= 1
					continue
			if y < 18.0:
				_kill_slot(s)
				idx -= 1
				continue
		else:
			# Enemy breaches player defense line
			if y >= SHIELD_LINE_Y:
				_kill_slot(s)
				_trigger_shield_hit()
				idx = mini(idx - 1, active_count - 1)
				continue

		idx -= 1


func _trigger_shield_hit() -> void:
	if phase != PHASE_PLAYING:
		return
	shield_charges -= 1
	shield_flash = 1.0
	screen_shake = 0.55
	sfx_shield_hit += 1
	if shield_charges <= 0:
		phase = PHASE_DEFEAT
		sfx_defeat += 1
		return
	# Defensive shockwave pushes nearby enemies back up the lane
	for idx in range(active_count):
		var s: int = active_indices[idx]
		if uteam[s] == TEAM_ENEMY and uy[s] > 480.0:
			uvy[s] = -180.0
			uy[s] -= 36.0
			uhp[s] -= 14.0


func _update_particles(dt: float) -> void:
	var l_plife: PackedFloat32Array = plife
	var l_px: PackedFloat32Array = px
	var l_py: PackedFloat32Array = py
	var l_pz: PackedFloat32Array = pz
	var l_pvx: PackedFloat32Array = pvx
	var l_pvy: PackedFloat32Array = pvy
	var l_pvz: PackedFloat32Array = pvz

	for i in range(MAX_PARTICLES):
		var life: float = l_plife[i]
		if life <= 0.0:
			continue
		life -= dt
		l_plife[i] = life
		if life <= 0.0:
			continue
		l_px[i] += l_pvx[i] * dt
		l_py[i] += l_pvy[i] * dt
		l_pz[i] += l_pvz[i] * dt
		l_pvz[i] -= 16.0 * dt
		if l_pz[i] < 0.15:
			l_pz[i] = 0.15
			l_pvz[i] = absf(l_pvz[i]) * 0.45
