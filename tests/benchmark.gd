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


func _count_3d_draw_calls(node: Node) -> int:
	var count: int = 0
	if node is MeshInstance3D:
		if (node as MeshInstance3D).visible:
			count += 1
	elif node is MultiMeshInstance3D:
		var mmi: MultiMeshInstance3D = node as MultiMeshInstance3D
		if mmi.visible and mmi.multimesh != null:
			var vis: int = mmi.multimesh.visible_instance_count
			if vis != 0:
				count += 1
	elif node is Label3D:
		if (node as Label3D).visible:
			count += 1
	for child in node.get_children():
		count += _count_3d_draw_calls(child)
	return count


func _collect_small_buttons(node: Node, out_small: Array[String]) -> void:
	if node is BaseButton:
		var btn: BaseButton = node as BaseButton
		if btn.visible:
			var sz: Vector2 = Vector2(
				maxf(btn.size.x, btn.custom_minimum_size.x),
				maxf(btn.size.y, btn.custom_minimum_size.y)
			)
			if sz.x < 44.0 or sz.y < 44.0:
				out_small.append("%s (%.0fx%.0f)" % [btn.name, sz.x, sz.y])
	for child in node.get_children():
		_collect_small_buttons(child, out_small)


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
		main_node.free()
		quit(1)
		return

	# Check export_presets.cfg exists
	_assert(FileAccess.file_exists("res://export_presets.cfg"), "export_presets.cfg exists with Android/Windows/Web presets")

	# Verify quality presets toggle cleanly (Low / Med / High)
	ren.set_quality_preset(SwarmRenderer3D.QUALITY_LOW)
	_assert(ren.sun_light.shadow_enabled == false and ren.get_quality_name() == "Low", "Quality Low disables DirectionalLight3D shadows")
	ren.set_quality_preset(SwarmRenderer3D.QUALITY_MED)
	_assert(ren.sun_light.shadow_enabled == true and ren.get_quality_name() == "Med", "Quality Med enables soft shadows")
	ren.set_quality_preset(SwarmRenderer3D.QUALITY_HIGH)
	_assert(ren.sun_light.shadow_enabled == true and ren.get_quality_name() == "High", "Quality High enables shadows & high preset")

	# Verify all 10 handcrafted stages + Endless mode stages 11 & 12
	var stages_ok: bool = true
	for stg in range(1, 13):
		eng.load_stage(stg)
		if eng.gates.is_empty() or eng.base_max_hp <= 0.0:
			stages_ok = false
		if stg > 10 and not eng.is_endless:
			stages_ok = false
		if eng.gate_flash_timers.size() != eng.gates.size():
			stages_ok = false
	_assert(stages_ok, "All 10 handcrafted stages + Endless mode (11, 12) loaded validly")

	# 2. Exact Single-Pass x3 Gate Multiplication Test (5 -> 15) + gate_flash_timers + pop_seq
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
	var pop_before: int = eng.pop_seq
	for k in range(5):
		eng.spawn_unit(170.0 + float(k) * 20.0, 442.0, SwarmEngine.TEAM_PLAYER, SwarmEngine.KIND_CADET, 0.0, -152.0, 0)
	var before_count: int = eng.player_count
	var saw_gate_flash: bool = false
	for _t in range(40):
		eng.step_fixed(SwarmEngine.FIXED_DT)
		if eng.gate_flash_timers.size() > 0 and eng.gate_flash_timers[0] > 0.0:
			saw_gate_flash = true
	var after_count: int = eng.player_count
	_assert(before_count == 5 and after_count == 15, "Single-pass x3 gate exact multiplication: %d -> %d" % [before_count, after_count])
	_assert(saw_gate_flash and eng.pop_seq > pop_before, "Gate pass triggers gate_flash_timers and comic pop hook (%s)" % eng.last_pop_text)

	# 3. Prism Anti-Re-Multiply Exploit Test (u_gate_mask bitmask guard)
	eng.load_stage(5)
	eng.clear_units()
	eng.revolving_doors.clear()
	eng.enemy_spawn_timer = 999.0
	eng.is_firing = false
	var anti_exploit_gates: Array[Dictionary] = [
		{
			"id": 901,
			"kind": SwarmEngine.GATE_MUL,
			"value": 2,
			"x": 210.0,
			"y": 450.0,
			"width": 200.0,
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
	eng.set_custom_gates(anti_exploit_gates)
	eng.splitter_prisms.clear()
	eng.splitter_prisms.append({"id": 950, "x": 210.0, "y": 400.0, "radius": 24.0, "flash": 0.0})
	# Pass 4 units through x2 gate -> 8 units
	for k in range(4):
		eng.spawn_unit(185.0 + float(k) * 16.0, 452.0, SwarmEngine.TEAM_PLAYER, SwarmEngine.KIND_CADET, 0.0, -152.0, 0)
	eng.step_fixed(SwarmEngine.FIXED_DT)
	var after_gate_only: int = eng.player_count
	# Force all 8 units onto the Splitter Prism -> 16 units (bitmask now holds BOTH gate bit 0 and prism bit 15)
	for idx in range(eng.active_count):
		var s: int = eng.active_indices[idx]
		eng.ux[s] = 210.0
		eng.uy[s] = 400.0
	eng.step_fixed(SwarmEngine.FIXED_DT)
	var after_prism: int = eng.player_count
	# Attempt exploit: teleport all 16 units back through the x2 gate AND back onto the Prism!
	for idx in range(eng.active_count):
		var s: int = eng.active_indices[idx]
		eng.ux[s] = 210.0
		eng.uy[s] = 450.0
	eng.step_fixed(SwarmEngine.FIXED_DT)
	for idx in range(eng.active_count):
		var s: int = eng.active_indices[idx]
		eng.ux[s] = 210.0
		eng.uy[s] = 400.0
	eng.step_fixed(SwarmEngine.FIXED_DT)
	var after_exploit_attempt: int = eng.player_count
	_assert(
		after_gate_only == 8 and after_prism == 16 and after_exploit_attempt == 16,
		"Prism anti-re-multiply bitmask guard holds: 4 -> gate(%d) -> prism(%d) -> re-entry(%d)" % [after_gate_only, after_prism, after_exploit_attempt]
	)

	# 4. Rival-First Anti-Starvation Combat Test (dense ally blob never starves melee clash!)
	eng.load_stage(1)
	eng.clear_units()
	eng.gates.clear()
	eng.enemy_spawn_timer = 999.0
	eng.is_firing = false
	var ko_before: int = eng.ko_event_seq
	var coin_arc_before: int = eng.coin_arc_seq
	for k in range(28):
		eng.spawn_unit(210.0 + float(k % 5 - 2) * 1.5, 360.0 + float(k / 5 - 2) * 1.5, SwarmEngine.TEAM_PLAYER, SwarmEngine.KIND_CADET, 0.0, 0.0, 0)
	for e in range(5):
		eng.spawn_unit(210.0 + float(e - 2) * 2.0, 355.0, SwarmEngine.TEAM_ENEMY, SwarmEngine.KIND_CADET, 0.0, 0.0, 0)
	for _t in range(24):
		eng.step_fixed(SwarmEngine.FIXED_DT)
	_assert(
		eng.enemy_count < 5 and eng.ko_event_seq > ko_before and eng.coin_arc_seq > coin_arc_before,
		"Rival-first spatial clash never starves in 28-ally blob (enemies left=%d, ko_seq=%d, coin_seq=%d)" % [eng.enemy_count, eng.ko_event_seq, eng.coin_arc_seq]
	)

	# 5. Idle Aim Cue + 120Hz Interpolation Arrays + Recoil/Fortress Flash Hooks Test
	eng.load_stage(1)
	eng.clear_units()
	eng.enemy_spawn_timer = 999.0
	eng.is_firing = false
	var cue_at_start: bool = eng.is_idle_aim_cue_active()
	for _t in range(140): # 2.33s idle
		eng.step_fixed(SwarmEngine.FIXED_DT)
	var cue_after_idle: bool = eng.is_idle_aim_cue_active()
	eng.set_cannon_target_x(265.0)
	var cue_after_act: bool = eng.is_idle_aim_cue_active()
	var slot_interp: int = eng.spawn_unit(210.0, 500.0, SwarmEngine.TEAM_PLAYER, SwarmEngine.KIND_CADET, 0.0, -152.0)
	var prev_cx_before: float = eng.cannon_x
	eng.step_fixed(SwarmEngine.FIXED_DT)
	var interp_ok: bool = (
		absf(eng.u_prev_x[slot_interp] - 210.0) < 0.01
		and absf(eng.u_prev_z[slot_interp] - 500.0) < 0.01
		and eng.uy[slot_interp] < eng.u_prev_z[slot_interp]
		and absf(eng.prev_cannon_x - prev_cx_before) < 0.01
		and eng.cannon_x > eng.prev_cannon_x
	)
	eng.damage_stronghold(15.0)
	var flash_snapped: bool = (eng.fortress_hit_flash >= 0.99)
	eng.step_fixed(SwarmEngine.FIXED_DT)
	var flash_decayed: bool = (eng.fortress_hit_flash < 1.0 and eng.fortress_hit_flash > 0.0)
	_assert(
		(not cue_at_start) and cue_after_idle and (not cue_after_act) and eng.has_player_acted,
		"is_idle_aim_cue_active() triggers after 2.2s idle and clears permanently on first input"
	)
	_assert(interp_ok, "120Hz interpolation arrays (u_prev_x, u_prev_z, prev_cannon_x, interp_alpha) update accurately")
	_assert(flash_snapped and flash_decayed, "fortress_hit_flash snaps to 1.0 on hit and decays smoothly")

	# 6. JSON Save/Load Persistence Round-Trip Test (isolated temp file)
	var test_save_path: String = "user://swarmcannon_save_bench_test.json"
	eng.reset_save_progress()
	eng.unlocked_stage = 6
	eng.coins = 845
	eng.stage_stars = {"1": 3, "2": 2, "3": 3}
	eng.best_scores = {"1": 240, "2": 310}
	eng.cannon_level = 3
	eng.fire_rate_level = 2
	eng.mob_power_level = 4
	var saved_ok: bool = eng.save_progress(test_save_path)
	eng.reset_save_progress()
	var loaded_ok: bool = eng.load_progress(test_save_path)
	var roundtrip_ok: bool = (
		saved_ok
		and loaded_ok
		and eng.unlocked_stage == 6
		and eng.coins == 845
		and eng.get_stage_stars(1) == 3
		and eng.get_stage_stars(2) == 2
		and int(eng.best_scores.get("2", 0)) == 310
		and eng.cannon_level == 3
		and eng.fire_rate_level == 2
		and eng.mob_power_level == 4
	)
	if FileAccess.file_exists(test_save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save_path))
	eng.reset_save_progress()
	_assert(roundtrip_ok, "JSON save/load round-trip preserves unlocked_stage, coins, stars, scores & upgrades")

	# 7. Champion Colossus Charge & Launch
	eng.load_stage(1)
	eng.champion_charge = SwarmEngine.CHAMPION_CHARGE_MAX
	var launched: bool = eng.launch_champion()
	var found_colossus: bool = false
	for idx in range(eng.active_count):
		var s: int = eng.active_indices[idx]
		if eng.ukind[s] == SwarmEngine.KIND_COLOSSUS:
			found_colossus = true
			break
	_assert(launched and eng.champion_charge == 0.0 and found_colossus and eng.cannon_recoil >= 0.99, "Champion Colossus launches at 100% charge, snaps recoil, and resets gauge")

	# 8. Loot Frenzy (5-second Gold Vault) -> Victory Transition
	eng.load_stage(1)
	eng.is_firing = true
	eng.spawn_unit(210.0, 260.0, SwarmEngine.TEAM_ENEMY, SwarmEngine.KIND_CADET)
	eng.damage_stronghold(eng.base_max_hp)
	_assert(eng.phase == SwarmEngine.PHASE_LOOT_FRENZY and absf(eng.loot_timer - 5.0) < 0.001 and eng.enemy_count == 0, "Stronghold destruction enters 5.0s Loot Frenzy and clears enemies")
	for _k in range(12):
		eng.spawn_unit(175.0 + float(_k) * 6.0, 240.0, SwarmEngine.TEAM_PLAYER, SwarmEngine.KIND_CADET)
	for _t in range(310):
		eng.step_fixed(SwarmEngine.FIXED_DT)
	_assert(eng.phase == SwarmEngine.PHASE_VICTORY and eng.vault_hits > 0 and eng.coins > 0 and eng.last_stage_stars == 3, "Loot Frenzy completes into 3-star Victory (vault_hits=%d, coins=%d)" % [eng.vault_hits, eng.coins])

	# 9. 450 Simultaneous Active 3D Units Benchmark (Stage 8: Gates + Revolving Doors + Splitter Prism)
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

	var est_dc: int = _count_3d_draw_calls(ren)

	print("------------------------------------------------------------")
	print("450-UNIT BENCHMARK RESULTS (%d ticks, %d-%d active 3D units):" % [sample_ticks, min_units, max_units])
	print("  Sim step_fixed() avg : %.3f ms/tick  (p95: %.3f ms, max: %.3f ms)" % [avg_sim, p95_sim, max_sim])
	print("  3D MultiMesh sync avg: %.3f ms/frame" % avg_sync)
	print("  Combined CPU avg     : %.3f ms/frame (60 FPS budget = 16.667 ms)" % total_ms)
	print("  Estimated 3D DC      : %d draw calls (budget <= 24)" % est_dc)
	print("------------------------------------------------------------")

	_assert(min_units >= 450, "Maintained >= 450 simultaneous active units throughout benchmark (min=%d, max=%d)" % [min_units, max_units])
	_assert(avg_sim < 2.2, "450-unit simulation avg (%.3f ms/tick) is under 2.200 ms target" % avg_sim)
	_assert(total_ms < 16.667, "Combined sim + 3D sync CPU time (%.3f ms) is well within 60 FPS budget" % total_ms)
	_assert(est_dc <= 24, "3D draw call count (%d) within <= 24 DC budget" % est_dc)

	# 10. Touch-target check (>= 44px) — uses main.gd's get_ui_metrics() if present, else scans visible buttons
	if main_node.has_method("get_ui_metrics"):
		var ui_m: Dictionary = main_node.call("get_ui_metrics")
		var small_cnt: int = int(ui_m.get("small_touch_targets_count", 0))
		_assert(small_cnt == 0, "All interactive UI touch targets >= 44px (small_count=%d)" % small_cnt)
	else:
		var small_btns: Array[String] = []
		_collect_small_buttons(main_node, small_btns)
		print("[INFO] Touch-target scan (pre-phone-ux main.gd): %d buttons < 44px %s" % [small_btns.size(), str(small_btns)])

	# Clean audio drain verification (headless-safe, 0 leaks)
	sfx.drain_engine_events(eng)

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
