extends Node3D

var engine: SwarmEngine
var renderer: SwarmRenderer3D
var audio_synth: AudioSynth

var _accumulator: float = 0.0
var _hud_timer: float = 0.0
var _smooth_frame_ms: float = 16.67
var _pointer_dragging: bool = false
var _pointer_id: int = -1

# HUD references
var _hud_layer: CanvasLayer
var _lbl_bench: Label
var _lbl_stage: Label
var _lbl_base: Label
var _lbl_coins: Label
var _lbl_frenzy: Label
var _btn_quality: Button
var _btn_mute: Button
var _btn_restart: Button
var _btn_champion: Button
var _overlay_panel: PanelContainer
var _lbl_overlay_title: Label
var _lbl_overlay_sub: Label
var _btn_overlay_action: Button
var _btn_overlay_retry: Button
var _last_phase: int = -1


func _ready() -> void:
	engine = SwarmEngine.new()

	renderer = SwarmRenderer3D.new()
	renderer.name = "SwarmRenderer3D"
	add_child(renderer)

	audio_synth = AudioSynth.new()
	audio_synth.name = "AudioSynth"
	add_child(audio_synth)

	_build_hud()
	renderer.sync_from_engine(engine)
	_refresh_hud(true)


func _make_pill_style(bg: Color, border: Color, radius: int = 8) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "BenchmarkHUD"
	add_child(_hud_layer)

	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(root)

	# Top Margin Stack
	var top_margin: MarginContainer = MarginContainer.new()
	top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_margin.offset_bottom = 148
	top_margin.add_theme_constant_override("margin_left", 8)
	top_margin.add_theme_constant_override("margin_right", 8)
	top_margin.add_theme_constant_override("margin_top", 8)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top_margin)

	var top_vbox: VBoxContainer = VBoxContainer.new()
	top_vbox.add_theme_constant_override("separation", 5)
	top_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_child(top_vbox)

	# Row 1: Live Benchmark Telemetry Strip
	var bench_panel: PanelContainer = PanelContainer.new()
	bench_panel.add_theme_stylebox_override("panel", _make_pill_style(Color(0.03, 0.06, 0.12, 0.84), Color(0.22, 0.74, 0.97, 0.55), 8))
	bench_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_vbox.add_child(bench_panel)

	_lbl_bench = Label.new()
	_lbl_bench.text = "FPS: 60 | 16.6ms | DC: 10 | Units: 0"
	_lbl_bench.add_theme_font_size_override("font_size", 12)
	_lbl_bench.add_theme_color_override("font_color", Color(0.56, 0.92, 1.0))
	_lbl_bench.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bench_panel.add_child(_lbl_bench)

	# Row 2: Stage + Base HP + Coins
	var info_hbox: HBoxContainer = HBoxContainer.new()
	info_hbox.add_theme_constant_override("separation", 5)
	info_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_vbox.add_child(info_hbox)

	var stage_panel: PanelContainer = PanelContainer.new()
	stage_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_panel.add_theme_stylebox_override("panel", _make_pill_style(Color(0.05, 0.09, 0.18, 0.82), Color(0.35, 0.52, 0.80, 0.45), 8))
	info_hbox.add_child(stage_panel)

	var stage_vbox: VBoxContainer = VBoxContainer.new()
	stage_vbox.add_theme_constant_override("separation", 1)
	stage_panel.add_child(stage_vbox)

	_lbl_stage = Label.new()
	_lbl_stage.add_theme_font_size_override("font_size", 13)
	_lbl_stage.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	stage_vbox.add_child(_lbl_stage)

	_lbl_base = Label.new()
	_lbl_base.add_theme_font_size_override("font_size", 11)
	_lbl_base.add_theme_color_override("font_color", Color(1.0, 0.58, 0.62))
	stage_vbox.add_child(_lbl_base)

	var coin_panel: PanelContainer = PanelContainer.new()
	coin_panel.add_theme_stylebox_override("panel", _make_pill_style(Color(0.12, 0.09, 0.03, 0.84), Color(0.98, 0.78, 0.22, 0.55), 8))
	info_hbox.add_child(coin_panel)

	_lbl_coins = Label.new()
	_lbl_coins.add_theme_font_size_override("font_size", 13)
	_lbl_coins.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	_lbl_coins.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	coin_panel.add_child(_lbl_coins)

	# Row 3: Compact Controls (Quality Toggle, Mute, Restart)
	var ctrl_hbox: HBoxContainer = HBoxContainer.new()
	ctrl_hbox.add_theme_constant_override("separation", 6)
	ctrl_hbox.alignment = BoxContainer.ALIGNMENT_END
	top_vbox.add_child(ctrl_hbox)

	_btn_quality = Button.new()
	_btn_quality.text = "GFX: Med"
	_btn_quality.add_theme_font_size_override("font_size", 11)
	_btn_quality.focus_mode = Control.FOCUS_NONE
	_btn_quality.pressed.connect(_on_quality_pressed)
	ctrl_hbox.add_child(_btn_quality)

	_btn_mute = Button.new()
	_btn_mute.text = "SFX: On"
	_btn_mute.add_theme_font_size_override("font_size", 11)
	_btn_mute.focus_mode = Control.FOCUS_NONE
	_btn_mute.pressed.connect(_on_mute_pressed)
	ctrl_hbox.add_child(_btn_mute)

	_btn_restart = Button.new()
	_btn_restart.text = "Restart"
	_btn_restart.add_theme_font_size_override("font_size", 11)
	_btn_restart.focus_mode = Control.FOCUS_NONE
	_btn_restart.pressed.connect(_on_restart_pressed)
	ctrl_hbox.add_child(_btn_restart)

	# Loot Frenzy Banner
	_lbl_frenzy = Label.new()
	_lbl_frenzy.text = "GOLD VAULT LOOT FRENZY! 5.0s"
	_lbl_frenzy.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_frenzy.add_theme_font_size_override("font_size", 16)
	_lbl_frenzy.add_theme_color_override("font_color", Color(1.0, 0.88, 0.24))
	_lbl_frenzy.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.0))
	_lbl_frenzy.add_theme_constant_override("outline_size", 4)
	_lbl_frenzy.visible = false
	top_vbox.add_child(_lbl_frenzy)

	# Bottom Champion Bar & Controls Hint
	var bot_margin: MarginContainer = MarginContainer.new()
	bot_margin.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_margin.offset_top = -76
	bot_margin.add_theme_constant_override("margin_left", 14)
	bot_margin.add_theme_constant_override("margin_right", 14)
	bot_margin.add_theme_constant_override("margin_bottom", 8)
	bot_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bot_margin)

	var bot_vbox: VBoxContainer = VBoxContainer.new()
	bot_vbox.add_theme_constant_override("separation", 4)
	bot_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_margin.add_child(bot_vbox)

	_btn_champion = Button.new()
	_btn_champion.text = "COLOSSUS CHARGE: 0%"
	_btn_champion.custom_minimum_size = Vector2(0, 38)
	_btn_champion.add_theme_font_size_override("font_size", 14)
	_btn_champion.focus_mode = Control.FOCUS_NONE
	_btn_champion.pressed.connect(_on_champion_pressed)
	bot_vbox.add_child(_btn_champion)

	var lbl_hint: Label = Label.new()
	lbl_hint.text = "Drag/Click or A/D + Space to Fire  |  E: Colossus  |  Q: GFX  |  R: Restart"
	lbl_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_hint.add_theme_font_size_override("font_size", 10)
	lbl_hint.add_theme_color_override("font_color", Color(0.70, 0.80, 0.94, 0.78))
	bot_vbox.add_child(lbl_hint)

	# Victory / Defeat Modal Overlay
	_overlay_panel = PanelContainer.new()
	_overlay_panel.set_anchors_preset(Control.PRESET_CENTER)
	_overlay_panel.offset_left = -158
	_overlay_panel.offset_right = 158
	_overlay_panel.offset_top = -105
	_overlay_panel.offset_bottom = 105
	_overlay_panel.add_theme_stylebox_override("panel", _make_pill_style(Color(0.05, 0.09, 0.17, 0.94), Color(0.28, 0.76, 1.0, 0.8), 14))
	_overlay_panel.visible = false
	root.add_child(_overlay_panel)

	var ov_margin: MarginContainer = MarginContainer.new()
	ov_margin.add_theme_constant_override("margin_left", 16)
	ov_margin.add_theme_constant_override("margin_right", 16)
	ov_margin.add_theme_constant_override("margin_top", 14)
	ov_margin.add_theme_constant_override("margin_bottom", 14)
	_overlay_panel.add_child(ov_margin)

	var ov_vbox: VBoxContainer = VBoxContainer.new()
	ov_vbox.add_theme_constant_override("separation", 10)
	ov_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	ov_margin.add_child(ov_vbox)

	_lbl_overlay_title = Label.new()
	_lbl_overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_overlay_title.add_theme_font_size_override("font_size", 22)
	ov_vbox.add_child(_lbl_overlay_title)

	_lbl_overlay_sub = Label.new()
	_lbl_overlay_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_overlay_sub.add_theme_font_size_override("font_size", 13)
	_lbl_overlay_sub.add_theme_color_override("font_color", Color(0.84, 0.90, 0.98))
	ov_vbox.add_child(_lbl_overlay_sub)

	var ov_btns: HBoxContainer = HBoxContainer.new()
	ov_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	ov_btns.add_theme_constant_override("separation", 10)
	ov_vbox.add_child(ov_btns)

	_btn_overlay_action = Button.new()
	_btn_overlay_action.text = "Next Stage"
	_btn_overlay_action.custom_minimum_size = Vector2(124, 38)
	_btn_overlay_action.focus_mode = Control.FOCUS_NONE
	_btn_overlay_action.pressed.connect(_on_next_stage_pressed)
	ov_btns.add_child(_btn_overlay_action)

	_btn_overlay_retry = Button.new()
	_btn_overlay_retry.text = "Replay"
	_btn_overlay_retry.custom_minimum_size = Vector2(96, 38)
	_btn_overlay_retry.focus_mode = Control.FOCUS_NONE
	_btn_overlay_retry.pressed.connect(_on_restart_pressed)
	ov_btns.add_child(_btn_overlay_retry)


func _screen_x_to_world_x(screen_x: float) -> float:
	var vp_w: float = maxf(1.0, get_viewport().get_visible_rect().size.x)
	var frac: float = clampf(screen_x / vp_w, 0.0, 1.0)
	return lerpf(SwarmEngine.CANNON_MIN_X, SwarmEngine.CANNON_MAX_X, frac)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_pointer_dragging = mb.pressed
			if mb.pressed:
				engine.set_cannon_target_x(_screen_x_to_world_x(mb.position.x))
	elif event is InputEventMouseMotion:
		if _pointer_dragging:
			var mm: InputEventMouseMotion = event as InputEventMouseMotion
			engine.set_cannon_target_x(_screen_x_to_world_x(mm.position.x))
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			_pointer_dragging = true
			_pointer_id = st.index
			engine.set_cannon_target_x(_screen_x_to_world_x(st.position.x))
		elif st.index == _pointer_id:
			_pointer_dragging = false
			_pointer_id = -1
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.index == _pointer_id or _pointer_id == -1:
			_pointer_dragging = true
			engine.set_cannon_target_x(_screen_x_to_world_x(sd.position.x))
	elif event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_E:
				_on_champion_pressed()
			elif ke.keycode == KEY_R:
				_on_restart_pressed()
			elif ke.keycode == KEY_Q:
				_on_quality_pressed()
			elif ke.keycode == KEY_M:
				_on_mute_pressed()
			elif (ke.keycode == KEY_ENTER or ke.keycode == KEY_N) and engine.phase == SwarmEngine.PHASE_VICTORY:
				_on_next_stage_pressed()


func _process(delta: float) -> void:
	var clamped_dt: float = minf(delta, 0.1)
	_smooth_frame_ms = lerpf(_smooth_frame_ms, delta * 1000.0, 0.15)

	# Keyboard continuous steering & firing
	var steer_dir: float = 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		steer_dir -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		steer_dir += 1.0
	if steer_dir != 0.0:
		engine.steer_cannon(steer_dir * 310.0 * clamped_dt)

	engine.is_firing = _pointer_dragging or Input.is_key_pressed(KEY_SPACE)

	# Fixed 60Hz deterministic simulation accumulator
	_accumulator += clamped_dt
	var steps: int = 0
	while _accumulator >= SwarmEngine.FIXED_DT and steps < 4:
		engine.step_fixed(SwarmEngine.FIXED_DT)
		_accumulator -= SwarmEngine.FIXED_DT
		steps += 1

	audio_synth.drain_engine_events(engine)
	renderer.sync_from_engine(engine)

	_hud_timer += delta
	if _hud_timer >= 0.10 or engine.phase != _last_phase:
		_hud_timer = 0.0
		_refresh_hud(false)


func _refresh_hud(force: bool) -> void:
	var fps: int = int(Engine.get_frames_per_second())
	var dc: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	_lbl_bench.text = "FPS:%d | %.1fms | DC:%d | Units:%d (%d/%d)" % [
		fps,
		_smooth_frame_ms,
		dc,
		engine.active_count,
		engine.player_count,
		engine.enemy_count,
	]

	var stage_tag: String = "ENDLESS %d" % (engine.stage_number - 10) if engine.is_endless else "STAGE %d/10" % engine.stage_number
	_lbl_stage.text = "%s — %s" % [stage_tag, engine.stage_name]

	if engine.phase == SwarmEngine.PHASE_LOOT_FRENZY:
		_lbl_base.text = "VAULT HITS: %d  |  SHIELD: %d/%d" % [engine.vault_hits, engine.shield_charges, SwarmEngine.MAX_SHIELD_CHARGES]
		_lbl_frenzy.visible = true
		_lbl_frenzy.text = "GOLD VAULT LOOT FRENZY!  %.1fs" % engine.loot_timer
	else:
		_lbl_base.text = "BASE HP: %d/%d  |  SHIELD: %d/%d" % [int(ceilf(engine.base_hp)), int(engine.base_max_hp), engine.shield_charges, SwarmEngine.MAX_SHIELD_CHARGES]
		_lbl_frenzy.visible = false

	_lbl_coins.text = "COINS\n%d" % engine.coins

	var ch_pct: int = int(roundf(engine.champion_charge))
	if ch_pct >= 100:
		_btn_champion.text = "LAUNCH COLOSSUS TITAN! [E]"
		_btn_champion.disabled = false
		_btn_champion.modulate = Color(1.0, 0.90, 0.35)
	else:
		_btn_champion.text = "COLOSSUS CHARGE: %d%%" % ch_pct
		_btn_champion.disabled = true
		_btn_champion.modulate = Color(0.75, 0.85, 0.98)

	if force or engine.phase != _last_phase:
		_last_phase = engine.phase
		if engine.phase == SwarmEngine.PHASE_VICTORY:
			_overlay_panel.visible = true
			_lbl_overlay_title.text = "STAGE CLEARED!"
			_lbl_overlay_title.add_theme_color_override("font_color", Color(0.32, 0.94, 0.64))
			_lbl_overlay_sub.text = "Vault Hits: %d   |   Stage Coins: +%d\nTotal Coins: %d" % [engine.vault_hits, engine.stage_coins, engine.coins]
			_btn_overlay_action.visible = true
			_btn_overlay_action.text = "Endless Mode" if engine.stage_number == 10 else "Next Stage"
		elif engine.phase == SwarmEngine.PHASE_DEFEAT:
			_overlay_panel.visible = true
			_lbl_overlay_title.text = "SHIELD BREACHED"
			_lbl_overlay_title.add_theme_color_override("font_color", Color(1.0, 0.38, 0.44))
			_lbl_overlay_sub.text = "Enemy stronghold had %d HP left.\nAim for ×3 gates & deploy Colossus!" % int(ceilf(engine.base_hp))
			_btn_overlay_action.visible = false
		else:
			_overlay_panel.visible = false


func _on_quality_pressed() -> void:
	renderer.cycle_quality_preset()
	_btn_quality.text = "GFX: %s" % renderer.get_quality_name()


func _on_mute_pressed() -> void:
	var is_muted: bool = audio_synth.toggle_mute()
	_btn_mute.text = "SFX: Off" if is_muted else "SFX: On"


func _on_restart_pressed() -> void:
	engine.load_stage(engine.stage_number)
	_refresh_hud(true)


func _on_next_stage_pressed() -> void:
	engine.load_stage(engine.stage_number + 1)
	_refresh_hud(true)


func _on_champion_pressed() -> void:
	engine.launch_champion()
