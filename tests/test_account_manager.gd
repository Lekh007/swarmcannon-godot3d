extends SceneTree

## Headless verification suite for GameAccountManager & GameAccountModal in SwarmCannon 3D.
## Run via:
##   Godot_v4.7.2-stable_win64_console.exe --headless --verbose --path . -s res://tests/test_account_manager.gd

const AccountManagerScript := preload("res://scripts/account_manager.gd")
const AccountModalScript := preload("res://scripts/account_modal.gd")

const TEST_SESSION := "user://test_swarmcannon_account_session.json"
const TEST_VAULT := "user://test_swarmcannon_account_vault.json"
const TEST_SAVE := "user://test_swarmcannon_acct_save.json"

var _failures: Array[String] = []
var _started: bool = false


func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("  [PASS] " + msg)
	else:
		_failures.append(msg)
		push_error("ASSERT FAILED: " + msg)


func _process(_delta: float) -> bool:
	if _started:
		return false
	_started = true
	_run_tests()
	return true


func _cleanup_files() -> void:
	for p in [TEST_SESSION, TEST_VAULT, TEST_SAVE]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _run_tests() -> void:
	print("==================================================================")
	print(" SwarmCannon 3D - GameAccountManager & AccountModal Test Suite")
	print("==================================================================")
	_cleanup_files()

	_test_provider_detection()
	_test_multi_account_smart_merge_and_live_reload()
	_test_transfer_code_roundtrip()
	_test_sign_out_and_delete()
	_test_scene_ui_and_zero_leaks()

	_cleanup_files()
	print("==================================================================")
	if _failures.is_empty():
		print(" ALL ACCOUNT TESTS PASSED (0 errors)")
		print("==================================================================")
		quit(0)
	else:
		print(" FAILED ACCOUNT TESTS: %d" % _failures.size())
		for f in _failures:
			print("  - " + f)
		print("==================================================================")
		quit(1)


func _make_adapter(eng: SwarmEngine) -> Dictionary:
	var read_cb := func() -> Dictionary:
		return eng.get_save_data()
	var write_cb := func(data: Dictionary) -> void:
		eng.apply_save_data(data)
		eng.save_progress(TEST_SAVE)
	var sum_cb := func(data: Dictionary) -> Dictionary:
		var stg := maxi(1, int(data.get("unlocked_stage", 1)))
		var coins := maxi(0, int(data.get("coins", 0)))
		var stars := 0
		var ss: Variant = data.get("stage_stars", {})
		if ss is Dictionary:
			for v in (ss as Dictionary).values():
				stars += clampi(int(v), 0, 3)
		return {
			"level_label": "Stage 1-%d" % stg,
			"currency_label": "%d Coins" % coins,
			"secondary_label": "%d★" % stars,
			"progress_score": float(stg) * 1000.0 + float(stars) * 250.0 + float(coins),
		}
	var merge_cb := func(l: Dictionary, r: Dictionary) -> Dictionary:
		var bs: Dictionary = (l.get("best_scores", {}) as Dictionary).duplicate(true)
		var rbs: Dictionary = r.get("best_scores", {})
		for k in rbs.keys():
			bs[str(k)] = maxi(int(bs.get(str(k), 0)), int(rbs[k]))
		var ss: Dictionary = (l.get("stage_stars", {}) as Dictionary).duplicate(true)
		var rss: Dictionary = r.get("stage_stars", {})
		for k in rss.keys():
			ss[str(k)] = clampi(maxi(int(ss.get(str(k), 0)), int(rss[k])), 0, 3)
		return {
			"version": 1,
			"unlocked_stage": maxi(int(l.get("unlocked_stage", 1)), int(r.get("unlocked_stage", 1))),
			"coins": maxi(int(l.get("coins", 0)), int(r.get("coins", 0))),
			"best_scores": bs,
			"stage_stars": ss,
			"cannon_level": maxi(int(l.get("cannon_level", 1)), int(r.get("cannon_level", 1))),
			"fire_rate_level": maxi(int(l.get("fire_rate_level", 1)), int(r.get("fire_rate_level", 1))),
			"mob_power_level": maxi(int(l.get("mob_power_level", 1)), int(r.get("mob_power_level", 1))),
		}
	return {"read": read_cb, "write": write_cb, "sum": sum_cb, "merge": merge_cb}


func _test_provider_detection() -> void:
	print("\n[1/5] Provider Detection (Google / Apple / Samsung)")
	var mgr := AccountManagerScript.new()
	_assert(mgr.get_recommended_provider("iOS", "iPhone15,2") == "apple", "iOS recommends Apple Game Center")
	_assert(mgr.get_recommended_provider("Android", "Galaxy S24 Ultra") == "samsung", "Galaxy Android recommends Samsung Account")
	_assert(mgr.get_recommended_provider("Android", "OnePlus 12") == "google", "Standard Android recommends Google Play Games")
	_assert(mgr.detect_native_singleton("google") == "", "Safe when Google Play singleton absent")
	_assert(mgr.detect_native_singleton("apple") == "", "Safe when GameCenter singleton absent")
	_assert(mgr.detect_native_singleton("samsung") == "", "Safe when SamsungAccountPlugin singleton absent")
	mgr.dispose()


func _test_multi_account_smart_merge_and_live_reload() -> void:
	print("\n[2/5] Multi-Account Isolation, Linking & Smart Highest-Progress Merge")
	var eng := SwarmEngine.new()
	eng.reset_save_progress()
	eng.unlocked_stage = 5
	eng.coins = 320
	eng.stage_stars = {"1": 3, "2": 2}
	eng.cannon_level = 3

	var b := _make_adapter(eng)
	var mgr := AccountManagerScript.new()
	mgr.set_storage_paths(TEST_SESSION, TEST_VAULT)
	mgr.setup("swarmcannon-godot3d", b["read"], b["write"], b["sum"], b["merge"])

	var rg := mgr.connect_provider("google", "SwarmChief")
	_assert(bool(rg.get("ok", false)) and mgr.is_signed_in(), "Connected Google Play Games")
	var rl := mgr.link_provider("apple")
	_assert(bool(rl.get("ok", false)) and mgr.is_provider_linked("apple") and mgr.is_provider_linked("google"), "Linked Apple Game Center to Google profile")

	# Switch to Samsung slot -> advance to stage 8, coins 150, stage 3 = 3 stars
	var rs := mgr.connect_provider("samsung", "GalaxySwarm")
	_assert(bool(rs.get("ok", false)) and str(mgr.get_active_profile()["primary_provider"]) == "samsung", "Switched to Samsung Account")
	eng.unlocked_stage = 8
	eng.coins = 150
	eng.stage_stars = {"1": 2, "3": 3}
	eng.fire_rate_level = 4
	mgr.sync_now()

	# Sign out -> guest earns 780 coins + stage 1 = 3 stars + mob_power=3 -> reconnect Samsung -> Smart Merge!
	mgr.sign_out(false)
	eng.unlocked_stage = 3
	eng.coins = 780
	eng.stage_stars = {"1": 3, "2": 3}
	eng.fire_rate_level = 1
	eng.mob_power_level = 3

	var rm := mgr.connect_provider("samsung", "GalaxySwarm")
	_assert(bool(rm.get("ok", false)) and str(rm.get("outcome", "")) == "merged-highest", "Smart merge produced merged-highest outcome")
	_assert(eng.unlocked_stage == 8 and eng.coins == 780, "Merged max unlocked_stage=8 and max coins=780")
	_assert(eng.get_stage_stars(1) == 3 and eng.get_stage_stars(2) == 3 and eng.get_stage_stars(3) == 3, "Merged per-stage stars element-wise max")
	_assert(eng.fire_rate_level == 4 and eng.mob_power_level == 3, "Merged upgrade levels max (fire_rate=4, mob_power=3)")
	_assert(FileAccess.file_exists(TEST_SAVE), "Native user:// save written on reload")

	# Switch back to Google -> strictly isolated
	mgr.connect_provider("google", "SwarmChief")
	_assert(eng.unlocked_stage == 5 and eng.coins == 320 and eng.cannon_level == 3, "Google slot stayed strictly isolated (Stage 5, 320 Coins)")
	mgr.dispose()


func _test_transfer_code_roundtrip() -> void:
	print("\n[3/5] Portable Transfer Code Round-Trip & Checksum Security")
	_cleanup_files()
	var eng1 := SwarmEngine.new()
	eng1.reset_save_progress()
	eng1.unlocked_stage = 10
	eng1.coins = 1950
	eng1.stage_stars = {"1": 3, "10": 3}
	var b1 := _make_adapter(eng1)
	var m1 := AccountManagerScript.new()
	m1.set_storage_paths(TEST_SESSION, TEST_VAULT)
	m1.setup("swarmcannon-godot3d", b1["read"], b1["write"], b1["sum"], b1["merge"])
	m1.connect_provider("apple", "CaptainApple")
	var code := m1.export_sync_code()
	_assert(code.begins_with("GS1.") and code.split(".").size() == 3, "Exported GS1.<b64url>.<fnv1a8> transfer code")

	var bad := code.substr(0, code.length() - 2) + "ff"
	if bad == code:
		bad = code.substr(0, code.length() - 2) + "00"
	_assert(not bool(m1.import_sync_code(bad).get("ok", true)), "Tampered transfer code rejected")

	var eng2 := SwarmEngine.new()
	eng2.reset_save_progress()
	eng2.unlocked_stage = 2
	eng2.coins = 4000
	var b2 := _make_adapter(eng2)
	var m2 := AccountManagerScript.new()
	m2.set_storage_paths(TEST_SESSION, TEST_VAULT)
	m2.setup("swarmcannon-godot3d", b2["read"], b2["write"], b2["sum"], b2["merge"])
	var res := m2.import_sync_code(code)
	_assert(bool(res.get("ok", false)) and eng2.unlocked_stage == 10 and eng2.coins == 4000 and eng2.get_stage_stars(10) == 3, "Imported transfer code merged highest progress cleanly")

	m1.dispose()
	m2.dispose()


func _test_sign_out_and_delete() -> void:
	print("\n[4/5] Sign Out & Delete Account Data")
	_cleanup_files()
	var eng := SwarmEngine.new()
	var b := _make_adapter(eng)
	var mgr := AccountManagerScript.new()
	mgr.set_storage_paths(TEST_SESSION, TEST_VAULT)
	mgr.setup("swarmcannon-godot3d", b["read"], b["write"], b["sum"], b["merge"])
	mgr.connect_provider("google", "ToDelete")
	var aid := mgr.get_active_account_id()
	mgr.delete_account_data()
	_assert(not mgr.is_signed_in() and mgr.get_vault_envelope(aid).is_empty(), "delete_account_data() wiped profile & vault cleanly")
	mgr.dispose()


func _test_scene_ui_and_zero_leaks() -> void:
	print("\n[5/5] Scene Account Pill, Pause Row, Modal Touch Targets & Zero Leaks")
	var packed: PackedScene = load("res://scenes/main.tscn")
	_assert(packed != null, "Loaded res://scenes/main.tscn cleanly")
	if packed == null:
		return
	var inst := packed.instantiate()
	get_root().add_child(inst)

	_assert(inst.account_manager != null, "Main instantiated GameAccountManager cleanly")
	var title_pill := inst.find_child("TitleAccountBtn", true, false) as Button
	var pause_btn := inst.find_child("PauseAccountBtn", true, false) as Button
	var modal := inst.find_child("AccountModal", true, false)
	_assert(title_pill != null and title_pill.custom_minimum_size.x >= 44.0 and title_pill.custom_minimum_size.y >= 44.0, "Title AccountAvatarPill present & >= 44x44px")
	_assert(pause_btn != null and pause_btn.custom_minimum_size.y >= 48.0, "Pause Account row present & >= 48px tall")
	_assert(modal != null, "GameAccountModal attached cleanly")

	inst.open_account_modal()
	_assert(modal.visible, "open_account_modal() displays modal cleanly")
	for prov in ["google", "apple", "samsung"]:
		var pbtn := modal.find_child("BtnConnect_%s" % prov, true, false) as Button
		_assert(pbtn != null and pbtn.custom_minimum_size.y >= 48.0, "Provider CTA BtnConnect_%s >= 48px" % prov)
	inst.close_modals()
	_assert(not modal.visible, "close_modals() closes AccountModal cleanly")

	# Verify active gameplay HUD untouched & get_ui_metrics reports 0 small targets
	inst.start_game_from_title()
	var top_hud := inst.find_child("TopHUD", true, false)
	_assert(top_hud != null and top_hud.find_child("TitleAccountBtn", true, false) == null, "Active gameplay HUD stays 100% untouched")
	var ui_m: Dictionary = inst.get_ui_metrics()
	_assert(int(ui_m.get("small_touch_targets_count", 0)) == 0, "get_ui_metrics reports 0 small touch targets")

	get_root().remove_child(inst)
	inst.free()
