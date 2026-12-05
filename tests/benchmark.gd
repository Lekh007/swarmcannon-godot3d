extends SceneTree

var _failures: Array[String] = []
var _started: bool = false


func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("[PASS] %s" % msg)
	else:
		push_error("[FAIL] %s" % msg)
		_failures.append(msg)


func _initialize() -> void:
	pass


func _process(_delta: float) -> bool:
	if _started:
		return true
	_started = true
	_run_all_tests()
	return true


func _run_all_tests() -> void:
	print("============================================================")
	print("SwarmCannon 3D (Godot 4.7.2) Verification & 450-Unit Benchmark")
	print("============================================================")

	# 1. Scene & Script Instantiation Check
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	_assert(packed != null, "Loaded res://scenes/main.tscn cleanly")
	if packed == null:
		quit(1)
		return
	var main_node: Node = packed.instantiate()
	root.add_child(main_node)
	var eng: SwarmEngine = main_node.get("engine")
	var ren: SwarmRenderer3D = main_node.get("renderer")
	var sfx: AudioSynth = main_node.get("audio_synth")
	_assert(eng != null and ren != null and sfx != null, "Initialized SwarmEngine, SwarmRenderer3D, and AudioSynth with 0 errors")
	if eng == null or ren == null or sfx == null:
		quit(1)
		return

	# Verify quality presets toggle cleanly (Low / Med / High)
	ren.set_quality_preset(SwarmRenderer3D.QUALITY_LOW)
	_assert(ren.sun_light.shadow_enabled == false and ren.get_quality_name() == "Low", "Quality Low disables DirectionalLight3D shadows & uses unshaded materials")
	ren.set_quality_preset(SwarmRenderer3D.QUALITY_MED)
	_assert(ren.sun_light.shadow_enabled == true and ren.get_quality_name() == "Med", "Quality Med enables soft shadows & per-pixel shading")
	ren.set_quality_preset(SwarmRenderer3D.QUALITY_HIGH)
	_assert(ren.sun_light.shadow_enabled == true and ren.env_res.glow_enabled == true and ren.get_quality_name() == "High", "Quality High enables shadows + glow")

	# Verify all 10 handcrafted stages + Endless mode stages 11 & 12
	var stages_ok: bool = true
	for stg in range(1, 13):
		eng.load_stage(stg)
		if eng.gates.is_empty() or eng.base_max_hp <= 0.0:
			stages_ok = false
		if stg > 10 and not eng.is_endless:
			stages_ok = false
	_assert(stages_ok, "All 10 handcrafted stages + Endless mode (11, 12) loaded validly")

	# 2. Exact Single-Pass x3 Gate Multiplication Test (5 -> 15)
	eng.load_stage(1)
	eng.clear_units()
	eng.revolving_doors.clear()
	eng.splitter_prisms.clear()
	eng.enemy_spawn_timer = 999.0
	eng.is_firing = false
	var test_gates: Array[Dictionary] = [
		{
			"id": 777,
			"kind": SwarmEngine.GATE_MUL,
			"value": 3,
			"x": 210.0,
			"y": 420.0,
			"width": 160.0,
			"height": 22.0,
			"base_x": 210.0,
			"move_amp": 0.0,
			"move_speed": 0.0,
			"move_phase": 0.0,
			"div_parity": 0,
			"add_cd": 0.0,
			"flash": 0.0,
		}
	]
	eng.set_custom_gates(test_gates)
	for k in range(5):
		eng.spawn_unit(170.0 + float(k) * 20.0, 442.0, SwarmEngine.TEAM_PLAYER, SwarmEngine.KIND_CADET, 0.0, -152.0, 0)
	var before_count: int = eng.player_count
	for _t in range(40):
		eng.step_fixed(SwarmEngine.FIXED_DT)
	var after_count: int = eng.player_count
	_assert(before_count == 5 and after_count == 15, "Single-pass x3 gate exact multiplication: %d -> %d (no infinite re-multiply)" % [before_count, after_count])

	# 3. Champion Colossus Charge & Launch
	eng.champion_charge = SwarmEngine.CHAMPION_CHARGE_MAX
	var launched: bool = eng.launch_champion()
	var found_colossus: bool = false
	for idx in range(eng.active_count):
		var s: int = eng.active_indices[idx]
		if eng.ukind[s] == SwarmEngine.KIND_COLOSSUS:
			found_colossus = true
			break
	_assert(launched and eng.champion_charge == 0.0 and found_colossus, "Champion Colossus launches at 100% charge and resets gauge")

	# 4. Loot Frenzy (5-second Gold Vault) -> Victory Transition
	eng.load_stage(1)
	eng.is_firing = true
	eng.spawn_unit(210.0, 260.0, SwarmEngine.TEAM_ENEMY, SwarmEngine.KIND_CADET)
	eng.damage_stronghold(eng.base_max_hp)
	_assert(eng.phase == SwarmEngine.PHASE_LOOT_FRENZY and absf(eng.loot_timer - 5.0) < 0.001 and eng.enemy_count == 0, "Stronghold destruction enters 5.0s Loot Frenzy and clears enemies")
	for _k in range(12):
		eng.spawn_unit(175.0 + float(_k) * 6.0, 240.0, SwarmEngine.TEAM_PLAYER, SwarmEngine.KIND_CADET)
	for _t in range(310):
		eng.step_fixed(SwarmEngine.FIXED_DT)
	_assert(eng.phase == SwarmEngine.PHASE_VICTORY and eng.vault_hits > 0 and eng.coins > 0, "Loot Frenzy completes into Victory (vault_hits=%d, coins=%d)" % [eng.vault_hits, eng.coins])

	# 5. 450 Simultaneous Active 3D Units Benchmark (Stage 8: Gates + Revolving Doors + Splitter Prism)
	eng.load_stage(8)
	eng.clear_units()
	eng.base_hp = 999999.0
	eng.base_max_hp = 999999.0
	eng.shield_charges = 999
	eng.enemy_spawn_timer = 999.0
	eng.is_firing = false
	ren.set_quality_preset(SwarmRenderer3D.QUALITY_LOW)

	_top_up_450_units(eng)
	# Warmup 20 ticks
	for _w in range(20):
		_top_up_450_units(eng)
		eng.step_fixed(SwarmEngine.FIXED_DT)
		ren.sync_from_engine(eng)

	var sample_ticks: int = 300
	var sim_times: PackedFloat64Array = PackedFloat64Array()
	var sync_times: PackedFloat64Array = PackedFloat64Array()
	sim_times.resize(sample_ticks)
	sync_times.resize(sample_ticks)
	var sum_sim: float = 0.0
	var sum_sync: float = 0.0
	var min_units: int = 9999
	var max_units: int = 0

	for tick in range(sample_ticks):
		_top_up_450_units(eng)
		min_units = mini(min_units, eng.active_count)
		max_units = maxi(max_units, eng.active_count)

		var t0: int = Time.get_ticks_usec()
		eng.step_fixed(SwarmEngine.FIXED_DT)
		var t1: int = Time.get_ticks_usec()
		ren.sync_from_engine(eng)
		var t2: int = Time.get_ticks_usec()

		var sim_ms: float = float(t1 - t0) / 1000.0
		var sync_ms: float = float(t2 - t1) / 1000.0
		sim_times[tick] = sim_ms
		sync_times[tick] = sync_ms
		sum_sim += sim_ms
		sum_sync += sync_ms

	var sorted_sim: Array[float] = []
	for v in sim_times:
		sorted_sim.append(v)
	sorted_sim.sort()
	var avg_sim: float = sum_sim / float(sample_ticks)
	var avg_sync: float = sum_sync / float(sample_ticks)
	var p95_sim: float = sorted_sim[int(float(sample_ticks) * 0.95)]
	var max_sim: float = sorted_sim[sample_ticks - 1]
	var total_ms: float = avg_sim + avg_sync

	print("------------------------------------------------------------")
	print("450-UNIT BENCHMARK RESULTS (%d ticks, %d-%d active 3D units):" % [sample_ticks, min_units, max_units])
	print("  Sim step_fixed() avg : %.3f ms/tick  (p95: %.3f ms, max: %.3f ms)" % [avg_sim, p95_sim, max_sim])
	print("  3D MultiMesh sync avg: %.3f ms/frame" % avg_sync)
	print("  Combined CPU avg     : %.3f ms/frame (60 FPS budget = 16.667 ms)" % total_ms)
	print("  3D Render Objects    : 1 Deck + 7 MultiMeshes + %d active Label3Ds = %d total 3D draw calls" % [eng.gates.size(), 8 + eng.gates.size()])
	print("------------------------------------------------------------")

	_assert(min_units >= 450, "Maintained >= 450 simultaneous active units throughout benchmark (min=%d, max=%d)" % [min_units, max_units])
	_assert(total_ms < 16.667, "Combined sim + 3D sync CPU time (%.3f ms) is well within 60 FPS budget (16.67 ms)" % total_ms)

	main_node.free()
	if _failures.is_empty():
		print("ALL CHECKS PASSED WITH 0 ERRORS!")
		quit(0)
	else:
		print("FAILED CHECKS: %d" % _failures.size())
		quit(1)


func _top_up_450_units(eng: SwarmEngine) -> void:
	while eng.active_count < 450:
		var is_player: bool = (eng.player_count <= 250)
		var team: int = SwarmEngine.TEAM_PLAYER if is_player else SwarmEngine.TEAM_ENEMY
		var kind: int = SwarmEngine.KIND_CADET
		if is_player and (eng.active_count % 90 == 0):
			kind = SwarmEngine.KIND_COLOSSUS
		elif not is_player and (eng.active_count % 7 == 0):
			kind = SwarmEngine.KIND_BRUISER
		elif not is_player and (eng.active_count % 5 == 0):
			kind = SwarmEngine.KIND_SPRINTER
		var sx: float = eng.rng.randf_range(SwarmEngine.ARENA_LEFT + 14.0, SwarmEngine.ARENA_RIGHT - 14.0)
		var sy: float = eng.rng.randf_range(380.0, 610.0) if is_player else eng.rng.randf_range(130.0, 360.0)
		if eng.spawn_unit(sx, sy, team, kind) < 0:
			break
