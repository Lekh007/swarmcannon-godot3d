extends Node3D

## Main controller for SwarmCannon 3D (Godot 4.7.2).
## Phone-first (480x854 / 420x747 keep_width) zero-text crowd-cannon arcade shell:
## - 1-Tap Zero-Text Royal Title Overlay over live animated 3D Sunlit Viaduct Bridge
## - Stage Select modal (1..10 cards with vector star badges, all >= 44x44px)
## - Single-row transparent floating Top HUD (48px tall, DisplayServer safe-area aware)
## - Compact bottom Colossus energy pill (54px tall -> >= 84% live 3D bridge arena!)
## - Crisp 2D Canvas Overlay strictly ON TOP of HUD (behind modals, mouse-transparent):
##   parabolic spinning gold coins + arrival sparkles, fanned dark-ink comic pops,
##   and pure-icon animated white+gold gloved ghost drag hand with dashed golden arc.

const AccountManagerScript := preload("res://scripts/account_manager.gd")
const AccountModalScript := preload("res://scripts/account_modal.gd")
const AppUpdateCheckerScript := preload("res://scripts/app_update_checker.gd")

const TOP_HUD_HEIGHT := 48.0
const BOT_HUD_HEIGHT := 56.0
const HUD_TOP_MARGIN := 4.0
const HUD_BOT_MARGIN := 6.0
const HUD_MARGIN_X := 6.0

const STATE_TITLE := 0
const STATE_PLAYING := 1
const STATE_RESULT := 2

var engine: SwarmEngine
var renderer: SwarmRenderer3D
var audio_synth: AudioSynth
var account_manager: AccountManagerScript
var update_checker: AppUpdateCheckerScript

# Simulation & state
var _state: int = STATE_TITLE
var _selected_stage: int = 1
var _unlocked_stage: int = 1
var _stage_stars: Dictionary = {} # stage_num -> int (1..3)
var _accumulator: float = 0.0
var _hud_timer: float = 0.0
var _smooth_frame_ms: float = 16.67
var _ui_anim_time: float = 0.0
var _last_phase: int = -1

# Input state
var _pointer_dragging: bool = false
var _pointer_id: int = -1
var _script_firing: bool = false

# Idle cue & feedback tracking
var _local_has_acted: bool = false
var _local_idle_sec: float = 0.0
var _last_coin_arc_seq: int = 0
var _last_pop_seq: int = 0
var _last_coins_seen: int = 0
var _last_shield_seen: int = SwarmEngine.MAX_SHIELD_CHARGES
var _gate_prev_flash: Array[float] = []
var _gate_pop_cd: Array[float] = []
var _coins_pill_pop: float = 0.0
var _show_perf_pill: bool = false
var _vault_shower_accum: float = 0.0

# Safe-area insets (viewport units)
var _safe_top: float = 0.0
var _safe_bottom: float = 0.0
var _safe_left: float = 0.0
var _safe_right: float = 0.0

# Core UI hierarchy
var _hud_layer: CanvasLayer
var _ui_root: Control
var _overlay_2d: SwarmOverlay2D

# Title Overlay
var _title_root: Control
var _title_top_bar: Control
var _btn_play: Button
var _btn_title_stages: Button
var _btn_title_account: AccountModalScript.AccountAvatarPill
var _btn_title_sound: Button
var _title_sound_icon: VectorIcon
var _btn_title_settings: Button
var _title_update_banner: AppUpdateCheckerScript.UpdateBanner

# Active Gameplay Top HUD (single-row <= 52px)
var _top_panel: MarginContainer
var _stage_pill: PanelContainer
var _lbl_stage: Label
var _hp_pill: PanelContainer
var _hp_icon: VectorIcon
var _hp_bar: ProgressBar
var _hp_fill_style: StyleBoxFlat
var _lbl_hp: Label
var _shield_badge: HBoxContainer
var _shield_icon: VectorIcon
var _lbl_shield: Label
var _coins_pill: PanelContainer
var _lbl_coins: Label
var _btn_sound: Button
var _sound_icon: VectorIcon
var _btn_pause: Button

# Opt-in Perf Telemetry Pill (STRICTLY OFF by default)
var _perf_pill: PanelContainer
var _lbl_bench: Label

# Active Gameplay Bottom Colossus Pill (<= 62px from bottom)
var _bot_panel: CenterContainer
var _btn_colossus: Button
var _colossus_fill: ColossusFillBar
var _colossus_icon: VectorIcon
var _lbl_colossus: Label

# Modals (Stage Select, Pause/Settings, Victory/Defeat Result)
var _modal_backdrop: ColorRect

var _stage_modal: PanelContainer
var _stage_buttons: Array[Dictionary] = []
var _btn_stage_endless: Button

var _pause_modal: PanelContainer
var _lbl_pause_title: Label
var _btn_pause_resume: Button
var _btn_pause_account: Button
var _btn_pause_stages: Button
var _btn_pause_quality: Button
var _btn_pause_sound: Button
var _btn_pause_perf: Button
var _btn_pause_updates: Button
var _btn_pause_restart: Button
var _btn_pause_title: Button

var _account_modal: AccountModalScript

var _result_modal: PanelContainer
var _result_star_icons: Array[VectorIcon] = []
var _result_stars_row: HBoxContainer
var _lbl_result_title: Label
var _lbl_result_stage: Label
var _result_reward_pill: PanelContainer
var _lbl_result_reward: Label
var _btn_result_next: Button
var _btn_result_retry: Button
var _btn_result_stages: Button


# =============================================================================
# CRISP PURE-VECTOR ICON CONTROL (Zero font/emoji tofu risk on any OS)
# =============================================================================
class VectorIcon extends Control:
	var icon_id: String = "coin"
	var icon_color: Color = Color(1.0, 0.86, 0.26)
	var accent_color: Color = Color(1.0, 0.98, 0.84)

	func setup(id: String, col: Color, acc: Color = Color(1.0, 0.98, 0.84), min_sz: Vector2 = Vector2(22, 22)) -> void:
		icon_id = id
		icon_color = col
		accent_color = acc
		custom_minimum_size = min_sz
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		queue_redraw()

	func _draw() -> void:
		var s := size
		var c := s * 0.5
		var r := minf(s.x, s.y) * 0.45
		var col := icon_color
		var acc := accent_color
		var ink := Color(0.04, 0.07, 0.14, 0.94)

		match icon_id:
			"title_crest":
				# Royal shield + golden crown + cannon barrel emblem
				var sh := PackedVector2Array([
					c + Vector2(0.0, -r * 0.82),
					c + Vector2(r * 0.76, -r * 0.52),
					c + Vector2(r * 0.68, r * 0.28),
					c + Vector2(0.0, r * 0.92),
					c + Vector2(-r * 0.68, r * 0.28),
					c + Vector2(-r * 0.76, -r * 0.52),
				])
				draw_colored_polygon(sh, Color(0.08, 0.24, 0.54, 0.94))
				_draw_closed_poly(sh, col, 3.0)
				# Inner royal chevron
				var inner := PackedVector2Array([
					c + Vector2(0.0, -r * 0.45),
					c + Vector2(r * 0.44, -r * 0.22),
					c + Vector2(r * 0.36, r * 0.18),
					c + Vector2(0.0, r * 0.54),
					c + Vector2(-r * 0.36, r * 0.18),
					c + Vector2(-r * 0.44, -r * 0.22),
				])
				draw_colored_polygon(inner, Color(0.18, 0.62, 1.0, 0.92))
				# Golden crown perched cleanly on top
				var cr := PackedVector2Array([
					c + Vector2(-r * 0.54, -r * 0.54),
					c + Vector2(-r * 0.64, -r * 1.02),
					c + Vector2(-r * 0.22, -r * 0.74),
					c + Vector2(0.0, -r * 1.12),
					c + Vector2(r * 0.22, -r * 0.74),
					c + Vector2(r * 0.64, -r * 1.02),
					c + Vector2(r * 0.54, -r * 0.54),
				])
				draw_colored_polygon(cr, col)
				_draw_closed_poly(cr, ink, 2.0)
				# Center golden star medallion
				var st := _star_pts(c + Vector2(0.0, r * 0.04), r * 0.32, r * 0.14, 5)
				draw_colored_polygon(st, acc)
				_draw_closed_poly(st, ink, 1.2)
			"play":
				var tri := PackedVector2Array([
					c + Vector2(-r * 0.44, -r * 0.66),
					c + Vector2(r * 0.74, 0.0),
					c + Vector2(-r * 0.44, r * 0.66),
				])
				draw_colored_polygon(tri, col)
				_draw_closed_poly(tri, ink, 1.8)
			"stages":
				# 2x2 royal map tiles + banner dots
				var bw := r * 0.68
				var gap := r * 0.14
				var positions := [
					Vector2(-bw - gap * 0.5, -bw - gap * 0.5),
					Vector2(gap * 0.5, -bw - gap * 0.5),
					Vector2(-bw - gap * 0.5, gap * 0.5),
					Vector2(gap * 0.5, gap * 0.5),
				]
				for idx in 4:
					var rect := Rect2(c + positions[idx], Vector2(bw, bw))
					var c_tile := acc if idx == 0 else col
					draw_rect(rect, c_tile, true)
					draw_rect(rect, ink, false, 1.4)
			"sound_on":
				var body := PackedVector2Array([
					c + Vector2(-r * 0.74, -r * 0.28),
					c + Vector2(-r * 0.28, -r * 0.28),
					c + Vector2(r * 0.16, -r * 0.66),
					c + Vector2(r * 0.16, r * 0.66),
					c + Vector2(-r * 0.28, r * 0.28),
					c + Vector2(-r * 0.74, r * 0.28),
				])
				draw_colored_polygon(body, col)
				draw_arc(c + Vector2(r * 0.18, 0.0), r * 0.38, -0.78, 0.78, 10, col, 2.2, true)
				draw_arc(c + Vector2(r * 0.18, 0.0), r * 0.68, -0.82, 0.82, 12, Color(col.r, col.g, col.b, 0.80), 2.1, true)
			"sound_off":
				var dim := Color(col.r, col.g, col.b, 0.52)
				var body2 := PackedVector2Array([
					c + Vector2(-r * 0.74, -r * 0.28),
					c + Vector2(-r * 0.28, -r * 0.28),
					c + Vector2(r * 0.16, -r * 0.66),
					c + Vector2(r * 0.16, r * 0.66),
					c + Vector2(-r * 0.28, r * 0.28),
					c + Vector2(-r * 0.74, r * 0.28),
				])
				draw_colored_polygon(body2, dim)
				draw_line(c + Vector2(-r * 0.68, -r * 0.68), c + Vector2(r * 0.74, r * 0.68), Color(1.0, 0.34, 0.40), 2.8, true)
			"settings":
				draw_arc(c, r * 0.52, 0.0, TAU, 20, col, 3.0, true)
				for k in 8:
					var ang := float(k) * TAU / 8.0
					draw_line(
						c + Vector2(cos(ang), sin(ang)) * (r * 0.58),
						c + Vector2(cos(ang), sin(ang)) * (r * 0.94),
						col, 3.0, true
					)
				draw_circle(c, r * 0.22, ink)
				draw_arc(c, r * 0.22, 0.0, TAU, 14, col, 1.4, true)
			"pause":
				var bar_w := r * 0.42
				var bar_h := r * 1.24
				draw_rect(Rect2(c + Vector2(-r * 0.58, -bar_h * 0.5), Vector2(bar_w, bar_h)), col, true)
				draw_rect(Rect2(c + Vector2(r * 0.16, -bar_h * 0.5), Vector2(bar_w, bar_h)), col, true)
			"close":
				draw_line(c + Vector2(-r * 0.58, -r * 0.58), c + Vector2(r * 0.58, r * 0.58), col, 2.8, true)
				draw_line(c + Vector2(r * 0.58, -r * 0.58), c + Vector2(-r * 0.58, r * 0.58), col, 2.8, true)
			"coin":
				draw_circle(c, r * 0.94, Color(0.76, 0.46, 0.03, 1.0))
				draw_circle(c, r * 0.80, col)
				draw_arc(c, r * 0.56, 0.0, TAU, 16, Color(0.84, 0.56, 0.04, 0.85), 1.4, true)
				draw_circle(c + Vector2(-r * 0.26, -r * 0.26), r * 0.22, acc)
				draw_arc(c, r * 0.94, 0.0, TAU, 18, ink, 1.4, true)
			"shield":
				var pts := PackedVector2Array([
					c + Vector2(0.0, -r * 0.90),
					c + Vector2(r * 0.78, -r * 0.56),
					c + Vector2(r * 0.66, r * 0.24),
					c + Vector2(0.0, r * 0.94),
					c + Vector2(-r * 0.66, r * 0.24),
					c + Vector2(-r * 0.78, -r * 0.56),
				])
				draw_colored_polygon(pts, col)
				_draw_closed_poly(pts, ink, 1.6)
				draw_line(c + Vector2(0.0, -r * 0.58), c + Vector2(0.0, r * 0.54), acc, 1.6, true)
			"fortress":
				# Compact 3-merlon castle tower silhouette
				var tower := PackedVector2Array([
					c + Vector2(-r * 0.76, r * 0.76),
					c + Vector2(-r * 0.76, -r * 0.72),
					c + Vector2(-r * 0.36, -r * 0.72),
					c + Vector2(-r * 0.36, -r * 0.36),
					c + Vector2(-r * 0.16, -r * 0.36),
					c + Vector2(-r * 0.16, -r * 0.72),
					c + Vector2(r * 0.16, -r * 0.72),
					c + Vector2(r * 0.16, -r * 0.36),
					c + Vector2(r * 0.36, -r * 0.36),
					c + Vector2(r * 0.36, -r * 0.72),
					c + Vector2(r * 0.76, -r * 0.72),
					c + Vector2(r * 0.76, r * 0.76),
				])
				draw_colored_polygon(tower, col)
				_draw_closed_poly(tower, ink, 1.4)
				draw_rect(Rect2(c + Vector2(-r * 0.22, r * 0.10), Vector2(r * 0.44, r * 0.64)), ink, true)
			"vault":
				# Gleaming treasure crown / vault icon for Loot Frenzy
				var vpts := PackedVector2Array([
					c + Vector2(-r * 0.80, r * 0.62),
					c + Vector2(-r * 0.88, -r * 0.42),
					c + Vector2(-r * 0.32, r * 0.04),
					c + Vector2(0.0, -r * 0.74),
					c + Vector2(r * 0.32, r * 0.04),
					c + Vector2(r * 0.88, -r * 0.42),
					c + Vector2(r * 0.80, r * 0.62),
				])
				draw_colored_polygon(vpts, col)
				_draw_closed_poly(vpts, ink, 1.6)
				draw_circle(c + Vector2(0.0, -r * 0.68), r * 0.15, acc)
			"colossus":
				# Royal lightning-crown titan emblem
				var bolt := PackedVector2Array([
					c + Vector2(r * 0.16, -r * 0.94),
					c + Vector2(-r * 0.56, r * 0.06),
					c + Vector2(r * 0.02, r * 0.06),
					c + Vector2(-r * 0.18, r * 0.94),
					c + Vector2(r * 0.58, -r * 0.10),
					c + Vector2(0.0, -r * 0.10),
				])
				draw_colored_polygon(bolt, col)
				_draw_closed_poly(bolt, ink, 1.8)
				draw_circle(c + Vector2(0.0, -r * 0.04), r * 0.16, acc)
			"star":
				var st := _star_pts(c, r * 0.94, r * 0.42, 5)
				draw_colored_polygon(st, col)
				_draw_closed_poly(st, ink, 1.6)
			"star_empty":
				var st2 := _star_pts(c, r * 0.90, r * 0.40, 5)
				draw_colored_polygon(st2, Color(0.16, 0.22, 0.34, 0.72))
				_draw_closed_poly(st2, Color(0.42, 0.54, 0.72, 0.75), 1.5)
			"lock":
				draw_arc(c + Vector2(0.0, -r * 0.24), r * 0.38, PI, TAU, 14, col, 2.4, true)
				var body_r := Rect2(c + Vector2(-r * 0.56, -r * 0.18), Vector2(r * 1.12, r * 0.88))
				draw_rect(body_r, col, true)
				draw_rect(body_r, ink, false, 1.5)
				draw_circle(c + Vector2(0.0, r * 0.22), r * 0.15, ink)

	func _draw_closed_poly(pts: PackedVector2Array, col: Color, width: float) -> void:
		var loop := PackedVector2Array(pts)
		loop.append(pts[0])
		draw_polyline(loop, col, width, true)

	func _star_pts(center: Vector2, outer_r: float, inner_r: float, points: int) -> PackedVector2Array:
		var out := PackedVector2Array()
		for i in range(points * 2):
			var ang := -PI * 0.5 + float(i) * PI / float(points)
			var rr := outer_r if (i % 2 == 0) else inner_r
			out.append(center + Vector2(cos(ang), sin(ang)) * rr)
		return out


# =============================================================================
# CUSTOM COLOSSUS ENERGY FILL + PULSING READY RING (Zero text clutter!)
# =============================================================================
class ColossusFillBar extends Control:
	var fill_ratio: float = 0.0
	var is_ready: bool = false
	var anim_time: float = 0.0
	var _fill_sb: StyleBoxFlat
	var _hi_sb: StyleBoxFlat
	var _ring_sb: StyleBoxFlat

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fill_sb = StyleBoxFlat.new()
		_fill_sb.set_corner_radius_all(13)
		_hi_sb = StyleBoxFlat.new()
		_hi_sb.corner_radius_top_left = 12
		_hi_sb.corner_radius_top_right = 12
		_hi_sb.corner_radius_bottom_left = 4
		_hi_sb.corner_radius_bottom_right = 4
		_ring_sb = StyleBoxFlat.new()
		_ring_sb.bg_color = Color(0, 0, 0, 0)
		_ring_sb.set_border_width_all(3)
		_ring_sb.set_corner_radius_all(15)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 4.0 or h <= 4.0:
			return
		var pad := 3.0
		var inner_w := maxf(0.0, (w - pad * 2.0) * clampf(fill_ratio, 0.0, 1.0))
		var inner_h := maxf(0.0, h - pad * 2.0)

		if inner_w > 6.0:
			_fill_sb.bg_color = Color(0.98, 0.72, 0.10, 0.96) if is_ready else Color(0.18, 0.56, 0.92, 0.88)
			draw_style_box(_fill_sb, Rect2(pad, pad, inner_w, inner_h))
			_hi_sb.bg_color = Color(1.0, 0.94, 0.58, 0.40) if is_ready else Color(0.62, 0.90, 1.0, 0.28)
			draw_style_box(_hi_sb, Rect2(pad + 2.0, pad + 1.0, maxf(2.0, inner_w - 4.0), inner_h * 0.40))

		if is_ready:
			var pulse := 0.5 + 0.5 * sin(anim_time * 7.5)
			_ring_sb.border_color = Color(1.0, 0.94, 0.44, 0.48 + 0.48 * pulse)
			draw_style_box(_ring_sb, Rect2(1.0, 1.0, w - 2.0, h - 2.0))
			var sweep_x := fmod(anim_time * 165.0, w + 80.0) - 40.0
			var shine_x0 := clampf(sweep_x, pad + 6.0, w - pad - 6.0)
			var shine_x1 := clampf(sweep_x + 26.0, pad + 6.0, w - pad - 6.0)
			if shine_x1 > shine_x0 + 2.0:
				draw_rect(Rect2(shine_x0, pad + 2.0, shine_x1 - shine_x0, inner_h - 4.0), Color(1.0, 1.0, 0.88, 0.26), true)


# =============================================================================
# 2D OVERLAY CANVAS (Strictly ON TOP of Top & Bottom HUD, behind Modals!)
# Renders parabolic spinning gold coins + sparkles, fanned comic pops,
# and pure-icon animated white+gold gloved ghost drag hand + golden arc!
# =============================================================================
class SwarmOverlay2D extends Control:
	const COIN_POOL_SIZE := 48
	const SPARK_POOL_SIZE := 44
	const POP_POOL_SIZE := 24

	var active_playing: bool = false
	var arena_top_y: float = 54.0
	var arena_bot_y: float = 656.0
	var coins_target_pos: Vector2 = Vector2(218.0, 28.0)
	var idle_cue_active: bool = false
	var idle_cue_alpha: float = 0.0
	var idle_cue_time: float = 0.0

	# Pre-allocated Parabolic Spinning Gold Coins
	var _c_active := PackedByteArray()
	var _c_t := PackedFloat32Array()
	var _c_dur := PackedFloat32Array()
	var _c_p0: Array[Vector2] = []
	var _c_p1: Array[Vector2] = []
	var _c_size := PackedFloat32Array()
	var _c_phase := PackedFloat32Array()
	var _c_cursor: int = 0
	var active_coin_count: int = 0

	# Pre-allocated Arrival Sparkles at Coins Pill
	var _sp_active := PackedByteArray()
	var _sp_age := PackedFloat32Array()
	var _sp_life := PackedFloat32Array()
	var _sp_pos: Array[Vector2] = []
	var _sp_vel: Array[Vector2] = []
	var _sp_cursor: int = 0

	# Pre-allocated Fanned Bold Dark-Ink Comic Pops
	var _pop_active := PackedByteArray()
	var _pop_text: Array[String] = []
	var _pop_pos: Array[Vector2] = []
	var _pop_vel: Array[Vector2] = []
	var _pop_age := PackedFloat32Array()
	var _pop_life := PackedFloat32Array()
	var _pop_color: Array[Color] = []
	var _pop_size := PackedInt32Array()
	var _pop_cursor: int = 0
	var _fan_side: int = 1
	var _rng := RandomNumberGenerator.new()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rng.seed = 0x5A2C014
		_c_active.resize(COIN_POOL_SIZE)
		_c_t.resize(COIN_POOL_SIZE)
		_c_dur.resize(COIN_POOL_SIZE)
		_c_size.resize(COIN_POOL_SIZE)
		_c_phase.resize(COIN_POOL_SIZE)
		for i in COIN_POOL_SIZE:
			_c_active[i] = 0
			_c_t[i] = 0.0
			_c_dur[i] = 0.55
			_c_p0.append(Vector2.ZERO)
			_c_p1.append(Vector2.ZERO)
			_c_size[i] = 7.0
			_c_phase[i] = float(i) * 0.9

		_sp_active.resize(SPARK_POOL_SIZE)
		_sp_age.resize(SPARK_POOL_SIZE)
		_sp_life.resize(SPARK_POOL_SIZE)
		for i in SPARK_POOL_SIZE:
			_sp_active[i] = 0
			_sp_age[i] = 0.0
			_sp_life[i] = 0.34
			_sp_pos.append(Vector2.ZERO)
			_sp_vel.append(Vector2.ZERO)

		_pop_active.resize(POP_POOL_SIZE)
		_pop_age.resize(POP_POOL_SIZE)
		_pop_life.resize(POP_POOL_SIZE)
		_pop_size.resize(POP_POOL_SIZE)
		for i in POP_POOL_SIZE:
			_pop_active[i] = 0
			_pop_text.append("")
			_pop_pos.append(Vector2.ZERO)
			_pop_vel.append(Vector2.ZERO)
			_pop_age[i] = 0.0
			_pop_life[i] = 0.65
			_pop_color.append(Color.WHITE)
			_pop_size[i] = 17

	func clear_all() -> void:
		for i in COIN_POOL_SIZE:
			_c_active[i] = 0
		for i in SPARK_POOL_SIZE:
			_sp_active[i] = 0
		for i in POP_POOL_SIZE:
			_pop_active[i] = 0
		active_coin_count = 0
		idle_cue_alpha = 0.0
		queue_redraw()

	func spawn_gold_coins(screen_pos: Vector2, count: int) -> void:
		var clamped_p0 := Vector2(
			clampf(screen_pos.x, 18.0, maxf(26.0, size.x - 18.0)),
			clampf(screen_pos.y, arena_top_y + 12.0, arena_bot_y - 12.0)
		)
		for k in count:
			var slot := _c_cursor
			_c_cursor = (_c_cursor + 1) % COIN_POOL_SIZE
			_c_active[slot] = 1
			_c_t[slot] = 0.0
			_c_dur[slot] = _rng.randf_range(0.46, 0.68) + float(k) * 0.04
			var jitter := Vector2(_rng.randf_range(-16.0, 16.0), _rng.randf_range(-10.0, 10.0))
			var p0 := clamped_p0 + jitter
			_c_p0[slot] = p0
			var mid := (p0 + coins_target_pos) * 0.5
			var side := -1.0 if ((k + slot) % 2 == 0) else 1.0
			var bend := side * _rng.randf_range(42.0, 94.0)
			_c_p1[slot] = Vector2(
				clampf(mid.x + bend, 18.0, maxf(30.0, size.x - 18.0)),
				maxf(14.0, mid.y - _rng.randf_range(26.0, 68.0))
			)
			_c_size[slot] = _rng.randf_range(6.4, 8.0)
			_c_phase[slot] = _rng.randf_range(0.0, TAU)

	func spawn_arrival_sparkles(pos: Vector2, count: int = 5) -> void:
		for _k in count:
			var slot := _sp_cursor
			_sp_cursor = (_sp_cursor + 1) % SPARK_POOL_SIZE
			_sp_active[slot] = 1
			_sp_age[slot] = 0.0
			_sp_life[slot] = _rng.randf_range(0.22, 0.38)
			_sp_pos[slot] = pos + Vector2(_rng.randf_range(-14.0, 14.0), _rng.randf_range(-6.0, 6.0))
			var ang := _rng.randf_range(0.0, TAU)
			var spd := _rng.randf_range(40.0, 92.0)
			_sp_vel[slot] = Vector2(cos(ang), sin(ang)) * spd

	func spawn_comic_pop(screen_pos: Vector2, text: String, col: Color, font_sz: int, life: float) -> void:
		var min_x := 44.0
		var max_x := maxf(52.0, size.x - 44.0)
		var min_y := arena_top_y + 24.0
		var max_y := arena_bot_y - 18.0
		var pos := Vector2(
			clampf(screen_pos.x, min_x, max_x),
			clampf(screen_pos.y, min_y, max_y)
		)
		# Multi-pass rectangular anti-clump fanning
		for _attempt in 5:
			var collided := false
			for i in POP_POOL_SIZE:
				if _pop_active[i] == 1 and _pop_age[i] < 0.48:
					if absf(pos.x - _pop_pos[i].x) < 62.0 and absf(pos.y - _pop_pos[i].y) < 28.0:
						collided = true
						_fan_side = -_fan_side
						var next_x := pos.x + float(_fan_side) * 34.0
						if next_x < min_x or next_x > max_x:
							pos.y = maxf(min_y, pos.y - 26.0)
						else:
							pos.x = next_x
							pos.y = maxf(min_y, pos.y - 12.0)
						break
			if not collided:
				break

		var slot := _pop_cursor
		_pop_cursor = (_pop_cursor + 1) % POP_POOL_SIZE
		_pop_active[slot] = 1
		_pop_text[slot] = text
		_pop_pos[slot] = pos
		_fan_side = -_fan_side
		_pop_vel[slot] = Vector2(float(_fan_side) * _rng.randf_range(12.0, 24.0), -_rng.randf_range(38.0, 54.0))
		_pop_age[slot] = 0.0
		_pop_life[slot] = life
		_pop_color[slot] = col
		_pop_size[slot] = font_sz

	func step_overlay(delta: float) -> int:
		var arrived := 0
		active_coin_count = 0
		for i in COIN_POOL_SIZE:
			if _c_active[i] == 0:
				continue
			_c_t[i] += delta / maxf(0.16, _c_dur[i])
			if _c_t[i] >= 1.0:
				_c_active[i] = 0
				arrived += 1
				spawn_arrival_sparkles(coins_target_pos, 5)
			else:
				active_coin_count += 1

		for i in SPARK_POOL_SIZE:
			if _sp_active[i] == 0:
				continue
			_sp_age[i] += delta
			if _sp_age[i] >= _sp_life[i]:
				_sp_active[i] = 0
			else:
				_sp_pos[i] += _sp_vel[i] * delta
				_sp_vel[i] *= maxf(0.0, 1.0 - delta * 4.6)

		for i in POP_POOL_SIZE:
			if _pop_active[i] == 0:
				continue
			_pop_age[i] += delta
			if _pop_age[i] >= _pop_life[i]:
				_pop_active[i] = 0
			else:
				_pop_pos[i] += _pop_vel[i] * delta
				_pop_pos[i].y = clampf(_pop_pos[i].y, arena_top_y + 22.0, arena_bot_y - 14.0)
				_pop_vel[i].y *= maxf(0.0, 1.0 - delta * 1.5)

		idle_cue_time += delta
		if idle_cue_active:
			idle_cue_alpha = minf(1.0, idle_cue_alpha + delta * 3.8)
		else:
			idle_cue_alpha = 0.0

		queue_redraw()
		return arrived

	func _bezier2(p0: Vector2, p1: Vector2, p2: Vector2, t: float) -> Vector2:
		var u := 1.0 - t
		return p0 * (u * u) + p1 * (2.0 * u * t) + p2 * (t * t)

	func _draw() -> void:
		if not active_playing:
			return
		_draw_spinning_coins()
		_draw_arrival_sparkles()
		_draw_comic_pops()
		if idle_cue_alpha > 0.01:
			_draw_ghost_drag_hand(idle_cue_time, idle_cue_alpha)

	func _draw_spinning_coins() -> void:
		for i in COIN_POOL_SIZE:
			if _c_active[i] == 0:
				continue
			var t := clampf(_c_t[i], 0.0, 1.0)
			var p0 := _c_p0[i]
			var p1 := _c_p1[i]
			var p2 := coins_target_pos
			var head := _bezier2(p0, p1, p2, t)

			# Gleaming golden comet trail
			var prev_pt := head
			for s_idx in range(1, 5):
				var tt := maxf(0.0, t - float(s_idx) * 0.046)
				var pt := _bezier2(p0, p1, p2, tt)
				var fade := 1.0 - float(s_idx) / 5.0
				draw_line(prev_pt, pt, Color(1.0, 0.84, 0.18, fade * 0.78), _c_size[i] * (0.76 * fade + 0.16), true)
				prev_pt = pt

			# Spinning 3D coin illusion (horizontal width oscillates smoothly!)
			var rad := _c_size[i] * (0.86 + 0.24 * sin(t * PI))
			var spin_w := maxf(0.28, absf(cos(t * 15.0 + _c_phase[i])))
			draw_circle(head, rad * 1.65, Color(1.0, 0.82, 0.14, 0.26))
			draw_set_transform(head, 0.0, Vector2(spin_w, 1.0))
			draw_circle(Vector2.ZERO, rad, Color(0.84, 0.52, 0.04, 1.0))
			draw_circle(Vector2.ZERO, rad * 0.82, Color(1.0, 0.88, 0.24, 1.0))
			draw_arc(Vector2.ZERO, rad, 0.0, TAU, 14, Color(0.22, 0.12, 0.02, 0.92), 1.4, true)
			draw_circle(Vector2(-rad * 0.25, -rad * 0.26), rad * 0.26, Color(1.0, 1.0, 0.90, 0.95))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_arrival_sparkles() -> void:
		for i in SPARK_POOL_SIZE:
			if _sp_active[i] == 0:
				continue
			var t := _sp_age[i] / maxf(0.05, _sp_life[i])
			var a := clampf(1.0 - t, 0.0, 1.0)
			var r := lerpf(3.6, 0.9, t)
			var p := _sp_pos[i]
			draw_circle(p, r * 1.65, Color(1.0, 0.86, 0.22, a * 0.46))
			draw_circle(p, r, Color(1.0, 0.98, 0.84, a))

	func _draw_comic_pops() -> void:
		var font := ThemeDB.fallback_font
		if font == null:
			return
		for i in POP_POOL_SIZE:
			if _pop_active[i] == 0:
				continue
			var t := clampf(_pop_age[i] / maxf(0.05, _pop_life[i]), 0.0, 1.0)
			var alpha := clampf(1.0 - pow(maxf(0.0, (t - 0.50) / 0.50), 1.6), 0.0, 1.0)
			var pop_scale := 1.0
			if t < 0.16:
				pop_scale = lerpf(0.62, 1.26, t / 0.16)
			elif t < 0.30:
				pop_scale = lerpf(1.26, 1.0, (t - 0.16) / 0.14)
			var fsz := maxi(11, int(round(float(_pop_size[i]) * pop_scale)))
			var txt := _pop_text[i]
			var txt_sz := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
			var draw_pos := Vector2(_pop_pos[i].x - txt_sz.x * 0.5, _pop_pos[i].y)
			var outline_col := Color(0.03, 0.05, 0.11, alpha * 0.96)
			var fg_col := Color(_pop_color[i].r, _pop_color[i].g, _pop_color[i].b, alpha)
			draw_string_outline(font, draw_pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 5, outline_col)
			draw_string(font, draw_pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, fg_col)

	func _draw_ghost_drag_hand(t: float, alpha: float) -> void:
		# Pure-icon horizontal sweep across the lower bridge with a dashed golden arc (0 words!)
		var cx := size.x * 0.5
		var base_y := clampf(lerpf(arena_top_y, arena_bot_y, 0.78), arena_top_y + 120.0, arena_bot_y - 36.0)
		var half_span := minf(size.x * 0.28, 122.0)
		var arc_dip := 16.0

		# Dashed golden drag arc + glowing endpoint arrowheads
		var segs := 14
		var gold_arc := Color(1.0, 0.88, 0.30, 0.92 * alpha)
		var ink_arc := Color(0.05, 0.07, 0.14, 0.72 * alpha)
		for k in segs:
			if k % 2 == 1:
				continue
			var u0 := float(k) / float(segs)
			var u1 := float(k + 1) / float(segs)
			var x0 := lerpf(cx - half_span, cx + half_span, u0)
			var x1 := lerpf(cx - half_span, cx + half_span, u1)
			var y0 := base_y - sin(u0 * PI) * arc_dip
			var y1 := base_y - sin(u1 * PI) * arc_dip
			draw_line(Vector2(x0, y0), Vector2(x1, y1), ink_arc, 6.2, true)
			draw_line(Vector2(x0, y0), Vector2(x1, y1), gold_arc, 3.4, true)

		# Left & right directional golden chevrons at arc endpoints
		var left_pt := Vector2(cx - half_span - 6.0, base_y + 2.0)
		var right_pt := Vector2(cx + half_span + 6.0, base_y + 2.0)
		var l_chev := PackedVector2Array([
			left_pt + Vector2(10.0, -8.0),
			left_pt,
			left_pt + Vector2(10.0, 8.0),
		])
		var r_chev := PackedVector2Array([
			right_pt + Vector2(-10.0, -8.0),
			right_pt,
			right_pt + Vector2(-10.0, 8.0),
		])
		draw_polyline(l_chev, ink_arc, 6.0, true)
		draw_polyline(l_chev, gold_arc, 3.2, true)
		draw_polyline(r_chev, ink_arc, 6.0, true)
		draw_polyline(r_chev, gold_arc, 3.2, true)

		# Smooth sinusoidal left-right sweep position along the golden arc
		var sweep_u := 0.5 + 0.5 * sin(t * 2.15)
		var hx := lerpf(cx - half_span * 0.86, cx + half_span * 0.86, sweep_u)
		var hy := base_y - sin(sweep_u * PI) * arc_dip
		var anchor := Vector2(hx, hy)

		# Subtle pulsing touch contact rings right under fingertip
		for ring_i in 2:
			var ph := fmod(t * 1.1 + float(ring_i) * 0.5, 1.0)
			var rad := lerpf(9.0, 32.0, ph)
			var ra := (1.0 - ph) * 0.78 * alpha
			var rcol := Color(1.0, 0.90, 0.34, ra) if ring_i == 0 else Color(0.32, 0.92, 1.0, ra * 0.85)
			draw_arc(anchor, rad, 0.0, TAU, 24, rcol, 2.8, true)
		draw_circle(anchor, 8.0, Color(1.0, 0.92, 0.42, 0.45 * alpha))

		# Pure-icon white+gold cartoon gloved hand pointing up-left onto the drag arc
		var tip := anchor + Vector2(0.0, 4.0)
		var white := Color(1.0, 1.0, 1.0, alpha)
		var shade := Color(0.84, 0.90, 0.98, alpha)
		var gold := Color(1.0, 0.84, 0.22, alpha)
		var ink := Color(0.04, 0.06, 0.14, alpha)
		var hs := 1.08

		var hand_pts := PackedVector2Array([
			tip + Vector2(0.0, 0.0) * hs,       # index fingertip
			tip + Vector2(6.0, 5.0) * hs,       # index right side
			tip + Vector2(6.5, 20.0) * hs,      # index base
			tip + Vector2(13.0, 21.0) * hs,     # middle knuckle
			tip + Vector2(14.5, 13.0) * hs,
			tip + Vector2(19.5, 14.0) * hs,     # ring knuckle
			tip + Vector2(20.5, 25.0) * hs,
			tip + Vector2(24.5, 26.0) * hs,     # pinky
			tip + Vector2(23.5, 39.0) * hs,     # right palm edge
			tip + Vector2(16.0, 47.0) * hs,     # wrist right
			tip + Vector2(-4.0, 47.0) * hs,     # wrist left
			tip + Vector2(-10.0, 35.0) * hs,    # thumb base
			tip + Vector2(-16.0, 26.0) * hs,    # thumb tip
			tip + Vector2(-11.5, 21.5) * hs,    # thumb inner
			tip + Vector2(-5.5, 25.0) * hs,     # index left base
			tip + Vector2(-5.5, 5.0) * hs,      # index left side
		])
		var shadow_pts := PackedVector2Array()
		for pt in hand_pts:
			shadow_pts.append(pt + Vector2(3.0, 4.0))
		draw_colored_polygon(shadow_pts, Color(0.0, 0.02, 0.06, 0.44 * alpha))

		draw_colored_polygon(hand_pts, white)
		var palm_sh := PackedVector2Array([
			tip + Vector2(6.0, 22.0) * hs,
			tip + Vector2(20.0, 25.0) * hs,
			tip + Vector2(17.5, 42.0) * hs,
			tip + Vector2(4.0, 42.0) * hs,
		])
		draw_colored_polygon(palm_sh, shade)

		var outline := PackedVector2Array(hand_pts)
		outline.append(hand_pts[0])
		draw_polyline(outline, ink, 2.8, true)

		# Crisp golden cuff band at wrist
		var cuff := PackedVector2Array([
			tip + Vector2(-6.5, 45.5) * hs,
			tip + Vector2(18.5, 45.5) * hs,
			tip + Vector2(17.5, 53.5) * hs,
			tip + Vector2(-5.5, 53.5) * hs,
		])
		draw_colored_polygon(cuff, gold)
		var cuff_out := PackedVector2Array(cuff)
		cuff_out.append(cuff[0])
		draw_polyline(cuff_out, ink, 2.5, true)
		draw_circle(tip + Vector2(12.0, 49.5) * hs, 2.4, Color(1.0, 0.98, 0.85, alpha))


# =============================================================================
# LIFECYCLE
# =============================================================================
func _ready() -> void:
	Engine.max_fps = 0

	engine = SwarmEngine.new()
	_load_engine_save()

	account_manager = AccountManagerScript.new()
	account_manager.setup(
		"swarmcannon-godot3d",
		Callable(self, "_account_read_local"),
		Callable(self, "_account_write_local"),
		Callable(self, "_account_summarize"),
		Callable(self, "_account_merge"),
		Callable(self, "_account_sanitize")
	)
	account_manager.attach_http_host(self)

	update_checker = AppUpdateCheckerScript.new()
	update_checker.name = "AppUpdateChecker"
	update_checker.setup(AppUpdateCheckerScript.APP_VERSION, AppUpdateCheckerScript.PACKAGE_ID)
	add_child(update_checker)
	update_checker.status_changed.connect(_on_update_status_changed)

	renderer = get_node_or_null("SwarmRenderer3D") as SwarmRenderer3D
	if renderer == null:
		renderer = SwarmRenderer3D.new()
		renderer.name = "SwarmRenderer3D"
		add_child(renderer)

	audio_synth = get_node_or_null("AudioSynth") as AudioSynth
	if audio_synth == null:
		audio_synth = AudioSynth.new()
		audio_synth.name = "AudioSynth"
		add_child(audio_synth)

	_build_hud()
	_apply_safe_area_insets()
	var vp := get_viewport()
	if vp != null:
		vp.size_changed.connect(_apply_safe_area_insets)

	_enter_title_state()
	renderer.sync_from_engine(engine)
	_refresh_hud(true)
	update_checker.check_for_updates(false)


func _exit_tree() -> void:
	_save_engine_progress()
	if account_manager != null:
		if account_manager.is_signed_in():
			account_manager.sync_now()
		account_manager.dispose()
		account_manager = null
	if update_checker != null:
		if update_checker.status_changed.is_connected(_on_update_status_changed):
			update_checker.status_changed.disconnect(_on_update_status_changed)
		update_checker.dispose()
		update_checker = null
	_stage_buttons.clear()
	_result_star_icons.clear()
	_gate_prev_flash.clear()
	_gate_pop_cd.clear()
	engine = null


func _notification(what: int) -> void:
	if engine == null:
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_engine_progress()
		if account_manager != null and account_manager.is_signed_in():
			account_manager.sync_now()


# =============================================================================
# PUBLIC HELPER API FOR AUTOMATED QA & MOVIE MAKER
# =============================================================================
func start_game_from_title() -> void:
	close_modals()
	_start_stage(_selected_stage)


func set_cannon_normalized_x(nx: float) -> void:
	if engine == null:
		return
	var frac := clampf(nx, 0.0, 1.0)
	var wx := lerpf(SwarmEngine.CANNON_MIN_X, SwarmEngine.CANNON_MAX_X, frac)
	engine.set_cannon_target_x(wx)
	if _state == STATE_PLAYING:
		_mark_player_acted()


func set_firing(active: bool) -> void:
	_script_firing = active
	if engine != null:
		engine.is_firing = active
	if active and _state == STATE_PLAYING:
		_mark_player_acted()


func trigger_colossus() -> bool:
	return _on_colossus_pressed()


func open_stage_select() -> void:
	_close_all_modals_only()
	_refresh_stage_select_cards()
	_stage_modal.visible = true
	_modal_backdrop.visible = true
	_pointer_dragging = false


func open_pause_menu() -> void:
	_close_all_modals_only()
	_refresh_pause_modal()
	_pause_modal.visible = true
	_modal_backdrop.visible = true
	_pointer_dragging = false


func open_account_modal() -> void:
	if _account_modal == null:
		return
	_close_all_modals_only()
	_account_modal.open_modal()
	_modal_backdrop.visible = true
	_pointer_dragging = false


func close_modals() -> void:
	_close_all_modals_only()
	if _state == STATE_RESULT:
		_result_modal.visible = true
		_modal_backdrop.visible = true


func get_button_screen_center(kind: String) -> Vector2:
	var k := kind.to_lower().strip_edges()
	match k:
		"play":
			return _rect_center(_btn_play)
		"colossus", "champion":
			return _rect_center(_btn_colossus)
		"sound", "mute":
			return _rect_center(_btn_title_sound if _state == STATE_TITLE else _btn_sound)
		"pause", "menu", "settings":
			return _rect_center(_btn_title_settings if _state == STATE_TITLE else _btn_pause)
		"account":
			return _rect_center(_btn_title_account if _state == STATE_TITLE else _btn_pause_account)
		"stages", "stage_select":
			return _rect_center(_btn_title_stages if _state == STATE_TITLE else _btn_pause_stages)
		"next", "next_stage":
			return _rect_center(_btn_result_next)
		"retry", "replay":
			return _rect_center(_btn_result_retry)
		"resume":
			return _rect_center(_btn_pause_resume)
		"coins":
			return _get_coins_pill_center()
		"endless":
			return _rect_center(_btn_stage_endless)
	if k.begins_with("stage_"):
		var s_idx := int(k.substr(6)) - 1
		if s_idx >= 0 and s_idx < _stage_buttons.size():
			return _rect_center(_stage_buttons[s_idx]["btn"])
	var vp := get_viewport()
	var sz := vp.get_visible_rect().size if vp != null else Vector2(420.0, 747.0)
	return sz * 0.5


func get_ui_metrics() -> Dictionary:
	var vp := get_viewport()
	var vp_sz := vp.get_visible_rect().size if vp != null else Vector2(420.0, 747.0)
	var top_h := (_top_panel.position.y + _top_panel.size.y) if (_top_panel != null and _top_panel.visible) else 0.0
	var bot_h := (vp_sz.y - _bot_panel.position.y) if (_bot_panel != null and _bot_panel.visible) else 0.0
	var live_h := maxf(0.0, vp_sz.y - top_h - bot_h)
	var live_pct := (live_h / maxf(1.0, vp_sz.y)) * 100.0

	var small_targets: Array[String] = []
	var max_overflow := 0.0
	var active_words := 0
	if _ui_root != null:
		var stats := {"small": small_targets, "overflow": 0.0, "words": 0}
		_audit_control_tree(_ui_root, vp_sz.x, stats)
		max_overflow = float(stats["overflow"])
		active_words = int(stats["words"])

	var dc := 0
	if renderer != null:
		if renderer.has_method("get_active_3d_draw_calls"):
			dc = int(renderer.call("get_active_3d_draw_calls"))
		if dc <= 0:
			dc = _count_3d_draw_calls(renderer)
	if dc <= 0:
		dc = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

	var state_str := "title" if _state == STATE_TITLE else ("result" if _state == STATE_RESULT else "playing")
	return {
		"state": state_str,
		"viewport_size": vp_sz,
		"top_hud_height": _top_panel.size.y if _top_panel != null else TOP_HUD_HEIGHT,
		"bot_hud_height": _bot_panel.size.y if _bot_panel != null else BOT_HUD_HEIGHT,
		"live_arena_height": live_h,
		"live_arena_pct": snappedf(live_pct, 0.01),
		"active_word_count": active_words,
		"small_touch_targets_count": small_targets.size(),
		"small_touch_targets": small_targets,
		"horizontal_overflow_px": snappedf(max_overflow, 0.1),
		"perf_hud_visible": _perf_pill != null and _perf_pill.visible,
		"idle_cue_active": _is_idle_aim_cue_active(),
		"coins_pill_center": _get_coins_pill_center(),
		"draw_calls": dc,
		"max_fps_setting": Engine.max_fps,
		"active_coin_orbs": _overlay_2d.active_coin_count if _overlay_2d != null else 0,
	}


func _audit_control_tree(node: Node, vp_w: float, stats: Dictionary, in_scroll: bool = false) -> void:
	var child_in_scroll := in_scroll
	if node is Control:
		var ctrl := node as Control
		if not ctrl.visible:
			return
		var rect := ctrl.get_global_rect()
		if not in_scroll and rect.size.x > 0.0:
			var ov_r := maxf(0.0, (rect.position.x + rect.size.x) - vp_w - 0.5)
			var ov_l := maxf(0.0, -rect.position.x - 0.5)
			stats["overflow"] = maxf(float(stats["overflow"]), maxf(ov_r, ov_l))
		if ctrl is ScrollContainer:
			child_in_scroll = true
		if ctrl is BaseButton:
			if rect.size.x < 43.5 or rect.size.y < 43.5:
				var arr: Array = stats["small"]
				arr.append("%s (%.0fx%.0f)" % [ctrl.name, rect.size.x, rect.size.y])
			if ctrl is Button:
				var btxt := (ctrl as Button).text.strip_edges()
				if not btxt.is_empty():
					for tok in btxt.split(" ", false):
						if _is_prose_word(tok):
							stats["words"] = int(stats["words"]) + 1
		if ctrl is Label:
			var txt := (ctrl as Label).text.strip_edges()
			if not txt.is_empty():
				for tok in txt.split(" ", false):
					if _is_prose_word(tok):
						stats["words"] = int(stats["words"]) + 1
	for ch in node.get_children():
		_audit_control_tree(ch, vp_w, stats, child_in_scroll)


func _is_prose_word(tok: String) -> bool:
	var letters := 0
	for i in tok.length():
		var c := tok.unicode_at(i)
		if (c >= 65 and c <= 90) or (c >= 97 and c <= 122):
			letters += 1
	return letters >= 3


func _rect_center(ctrl: Control) -> Vector2:
	if ctrl == null:
		return Vector2(210.0, 374.0)
	var r := ctrl.get_global_rect()
	return r.position + r.size * 0.5


func _count_3d_draw_calls(node: Node) -> int:
	var cnt := 0
	if node is MeshInstance3D:
		if (node as MeshInstance3D).visible:
			cnt += 1
	elif node is MultiMeshInstance3D:
		var mmi := node as MultiMeshInstance3D
		if mmi.visible and mmi.multimesh != null and mmi.multimesh.visible_instance_count != 0:
			cnt += 1
	elif node is Label3D:
		if (node as Label3D).visible:
			cnt += 1
	for ch in node.get_children():
		cnt += _count_3d_draw_calls(ch)
	return cnt


# =============================================================================
# DISPLAY SAFE-AREA INSETS (Android cutout / gesture bar)
# =============================================================================
func _apply_safe_area_insets() -> void:
	_safe_top = 0.0
	_safe_bottom = 0.0
	_safe_left = 0.0
	_safe_right = 0.0

	if DisplayServer.get_name() != "headless":
		var win_size := DisplayServer.window_get_size()
		var safe_rect := DisplayServer.get_display_safe_area()
		var vp := get_viewport()
		if vp != null and win_size.x > 0 and win_size.y > 0 and safe_rect.size.x > 0 and safe_rect.size.y > 0:
			var vp_size := vp.get_visible_rect().size
			var sx := vp_size.x / float(win_size.x)
			var sy := vp_size.y / float(win_size.y)
			if safe_rect.size.x <= win_size.x and safe_rect.size.y <= win_size.y:
				_safe_left = maxf(0.0, float(safe_rect.position.x) * sx)
				_safe_top = maxf(0.0, float(safe_rect.position.y) * sy)
				_safe_right = maxf(0.0, float(win_size.x - (safe_rect.position.x + safe_rect.size.x)) * sx)
				_safe_bottom = maxf(0.0, float(win_size.y - (safe_rect.position.y + safe_rect.size.y)) * sy)

	if _title_top_bar != null:
		_title_top_bar.offset_left = 10.0 + _safe_left
		_title_top_bar.offset_right = -10.0 - _safe_right
		_title_top_bar.offset_top = 10.0 + _safe_top
		_title_top_bar.offset_bottom = 60.0 + _safe_top

	if _top_panel != null:
		_top_panel.offset_left = HUD_MARGIN_X + _safe_left
		_top_panel.offset_right = -HUD_MARGIN_X - _safe_right
		_top_panel.offset_top = HUD_TOP_MARGIN + _safe_top
		_top_panel.offset_bottom = HUD_TOP_MARGIN + _safe_top + TOP_HUD_HEIGHT

	if _perf_pill != null:
		_perf_pill.offset_left = 10.0 + _safe_left
		_perf_pill.offset_right = -10.0 - _safe_right
		_perf_pill.offset_top = HUD_TOP_MARGIN + _safe_top + TOP_HUD_HEIGHT + 4.0
		_perf_pill.offset_bottom = HUD_TOP_MARGIN + _safe_top + TOP_HUD_HEIGHT + 26.0

	if _bot_panel != null:
		_bot_panel.offset_left = HUD_MARGIN_X + _safe_left
		_bot_panel.offset_right = -HUD_MARGIN_X - _safe_right
		_bot_panel.offset_bottom = -HUD_BOT_MARGIN - _safe_bottom
		_bot_panel.offset_top = -HUD_BOT_MARGIN - _safe_bottom - BOT_HUD_HEIGHT

	if _overlay_2d != null:
		var vp2 := get_viewport()
		var vh := vp2.get_visible_rect().size.y if vp2 != null else 747.0
		_overlay_2d.arena_top_y = HUD_TOP_MARGIN + _safe_top + TOP_HUD_HEIGHT + 2.0
		_overlay_2d.arena_bot_y = vh - HUD_BOT_MARGIN - _safe_bottom - BOT_HUD_HEIGHT - 2.0


# =============================================================================
# HUD CONSTRUCTION
# =============================================================================
func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "ArcadeHUD"
	add_child(_hud_layer)

	_ui_root = Control.new()
	_ui_root.name = "UIRoot"
	_ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(_ui_root)

	# 1. Full-bleed 1-Tap Zero-Text Title Overlay
	_build_title_overlay(_ui_root)

	# 2. Single-Row Transparent Floating Top HUD (<= 52px)
	_build_top_hud(_ui_root)

	# 3. Opt-in Perf Telemetry Pill (STRICTLY OFF by default)
	_perf_pill = PanelContainer.new()
	_perf_pill.name = "PerfPill"
	_perf_pill.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_perf_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_perf_pill.add_theme_stylebox_override("panel", _make_panel_style(Color(0.02, 0.04, 0.09, 0.78), Color(0.24, 0.72, 0.94, 0.40), 7, 6, 2))
	_perf_pill.visible = false
	_ui_root.add_child(_perf_pill)

	_lbl_bench = _make_label("FPS 120 | 8.3ms | DC 16 | Units 0", 10, Color(0.76, 0.92, 1.0))
	_lbl_bench.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_perf_pill.add_child(_lbl_bench)

	# 4. Compact Bottom Colossus Energy Pill (<= 62px from bottom -> >= 84% Live 3D World!)
	_build_bottom_colossus(_ui_root)

	# 5. Crisp 2D Overlay strictly ON TOP of Top & Bottom HUD (right BEFORE Modal Backdrop!)
	_overlay_2d = SwarmOverlay2D.new()
	_overlay_2d.name = "SwarmOverlay2D"
	_overlay_2d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_2d.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui_root.add_child(_overlay_2d)

	# 6. Modal Backdrop + Stage Select / Pause / 3-Star Result Modals
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.name = "ModalBackdrop"
	_modal_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.color = Color(0.02, 0.04, 0.10, 0.68)
	_modal_backdrop.visible = false
	_ui_root.add_child(_modal_backdrop)

	_build_stage_select_modal(_ui_root)
	_build_pause_modal(_ui_root)
	_build_result_modal(_ui_root)
	_build_account_modal(_ui_root)


func _build_title_overlay(parent: Control) -> void:
	_title_root = Control.new()
	_title_root.name = "TitleOverlay"
	_title_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(_title_root)

	# Top corner >= 44x44px circular icon-only pills: Stages (left) | Sound + Settings (right)
	_title_top_bar = Control.new()
	_title_top_bar.name = "TitleTopBar"
	_title_top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_title_top_bar.offset_left = 10
	_title_top_bar.offset_right = -10
	_title_top_bar.offset_top = 10
	_title_top_bar.offset_bottom = 60
	_title_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_root.add_child(_title_top_bar)

	var top_row := HBoxContainer.new()
	top_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	top_row.add_theme_constant_override("separation", 8)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_top_bar.add_child(top_row)

	_btn_title_stages = _make_icon_pill_button("TitleStagesBtn", Color(0.08, 0.16, 0.34, 0.88), Color(1.0, 0.84, 0.28, 0.86), Vector2(46, 46), 23)
	var st_ic := VectorIcon.new()
	st_ic.setup("stages", Color(0.76, 0.92, 1.0), Color(1.0, 0.86, 0.28), Vector2(22, 22))
	_center_icon_in_button(_btn_title_stages, st_ic)
	_btn_title_stages.pressed.connect(open_stage_select)
	top_row.add_child(_btn_title_stages)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(spacer)

	_btn_title_account = AccountModalScript.AccountAvatarPill.new()
	_btn_title_account.setup_pill("TitleAccountBtn", Vector2(46, 46))
	_btn_title_account.pressed.connect(open_account_modal)
	_btn_title_account.refresh_from_manager(account_manager)
	top_row.add_child(_btn_title_account)

	_btn_title_sound = _make_icon_pill_button("TitleSoundBtn", Color(0.08, 0.16, 0.34, 0.88), Color(0.46, 0.82, 1.0, 0.82), Vector2(46, 46), 23)
	_title_sound_icon = VectorIcon.new()
	_title_sound_icon.setup("sound_on", Color(0.86, 0.96, 1.0), Color(1.0, 0.86, 0.28), Vector2(22, 22))
	_center_icon_in_button(_btn_title_sound, _title_sound_icon)
	_btn_title_sound.pressed.connect(_on_mute_pressed)
	top_row.add_child(_btn_title_sound)

	_btn_title_settings = _make_icon_pill_button("TitleSettingsBtn", Color(0.08, 0.16, 0.34, 0.88), Color(0.46, 0.82, 1.0, 0.82), Vector2(46, 46), 23)
	var cfg_ic := VectorIcon.new()
	cfg_ic.setup("settings", Color(0.86, 0.96, 1.0), Color(1.0, 0.86, 0.28), Vector2(22, 22))
	_center_icon_in_button(_btn_title_settings, cfg_ic)
	_btn_title_settings.pressed.connect(open_pause_menu)
	top_row.add_child(_btn_title_settings)

	# Upper-center bold royal emblem: SWARM CANNON (ZERO prose paragraphs!)
	var emblem_wrap := CenterContainer.new()
	emblem_wrap.set_anchors_preset(Control.PRESET_TOP_WIDE)
	emblem_wrap.anchor_top = 0.05
	emblem_wrap.anchor_bottom = 0.30
	emblem_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_root.add_child(emblem_wrap)

	var emblem_box := VBoxContainer.new()
	emblem_box.alignment = BoxContainer.ALIGNMENT_CENTER
	emblem_box.add_theme_constant_override("separation", 2)
	emblem_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emblem_wrap.add_child(emblem_box)

	var crest_center := CenterContainer.new()
	crest_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var crest := VectorIcon.new()
	crest.setup("title_crest", Color(1.0, 0.84, 0.22), Color(1.0, 0.98, 0.82), Vector2(62, 62))
	crest_center.add_child(crest)
	emblem_box.add_child(crest_center)

	var lbl_swarm := _make_label("SWARM", 38, Color(0.96, 0.99, 1.0))
	lbl_swarm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_swarm.add_theme_color_override("font_outline_color", Color(0.04, 0.10, 0.24, 0.98))
	lbl_swarm.add_theme_constant_override("outline_size", 8)
	lbl_swarm.add_theme_constant_override("shadow_offset_y", 3)
	lbl_swarm.add_theme_color_override("font_shadow_color", Color(0.02, 0.05, 0.12, 0.65))
	emblem_box.add_child(lbl_swarm)

	var lbl_cannon := _make_label("CANNON", 44, Color(1.0, 0.84, 0.24))
	lbl_cannon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_cannon.add_theme_color_override("font_outline_color", Color(0.16, 0.07, 0.01, 0.98))
	lbl_cannon.add_theme_constant_override("outline_size", 9)
	lbl_cannon.add_theme_constant_override("shadow_offset_y", 4)
	lbl_cannon.add_theme_color_override("font_shadow_color", Color(0.04, 0.02, 0.01, 0.72))
	emblem_box.add_child(lbl_cannon)

	# Bottom-center ONE big glowing golden tactile PLAY button (>= 60px tall, >= 236px wide!)
	_title_update_banner = AppUpdateCheckerScript.UpdateBanner.new()
	_title_update_banner.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_title_update_banner.offset_left = 10
	_title_update_banner.offset_right = -10
	_title_update_banner.offset_top = -246
	_title_update_banner.offset_bottom = -182
	_title_update_banner.update_now_pressed.connect(_on_update_now_pressed)
	_title_update_banner.later_pressed.connect(_on_update_later_pressed)
	_title_root.add_child(_title_update_banner)
	if update_checker != null:
		_title_update_banner.sync_from_checker(update_checker)

	var play_wrap := CenterContainer.new()
	play_wrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	play_wrap.anchor_top = 0.76
	play_wrap.anchor_bottom = 0.91
	play_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_root.add_child(play_wrap)

	_btn_play = Button.new()
	_btn_play.name = "PlayBtn"
	_btn_play.text = ""
	_btn_play.custom_minimum_size = Vector2(246, 64)
	_btn_play.focus_mode = Control.FOCUS_NONE
	var play_norm := _make_panel_style(Color(0.94, 0.66, 0.06, 0.98), Color(1.0, 0.95, 0.58, 1.0), 20, 14, 8, 3)
	play_norm.shadow_color = Color(0.10, 0.05, 0.0, 0.55)
	play_norm.shadow_size = 8
	play_norm.shadow_offset = Vector2(0, 4)
	var play_hov := _make_panel_style(Color(1.0, 0.74, 0.14, 1.0), Color(1.0, 0.98, 0.76, 1.0), 20, 14, 8, 3)
	play_hov.shadow_color = Color(0.10, 0.05, 0.0, 0.55)
	play_hov.shadow_size = 8
	play_hov.shadow_offset = Vector2(0, 4)
	var play_prs := _make_panel_style(Color(0.80, 0.54, 0.04, 0.98), Color(1.0, 0.90, 0.48, 1.0), 20, 14, 8, 3)
	_btn_play.add_theme_stylebox_override("normal", play_norm)
	_btn_play.add_theme_stylebox_override("hover", play_hov)
	_btn_play.add_theme_stylebox_override("pressed", play_prs)
	_btn_play.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_btn_play.pressed.connect(start_game_from_title)
	play_wrap.add_child(_btn_play)

	var play_row := HBoxContainer.new()
	play_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	play_row.alignment = BoxContainer.ALIGNMENT_CENTER
	play_row.add_theme_constant_override("separation", 10)
	play_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_btn_play.add_child(play_row)

	var play_ic := VectorIcon.new()
	play_ic.setup("play", Color(1.0, 0.99, 0.92), Color(1.0, 0.96, 0.72), Vector2(26, 26))
	play_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	play_row.add_child(play_ic)

	var lbl_play := _make_label("PLAY", 26, Color(1.0, 0.99, 0.94))
	lbl_play.add_theme_color_override("font_outline_color", Color(0.24, 0.11, 0.01, 0.98))
	lbl_play.add_theme_constant_override("outline_size", 6)
	play_row.add_child(lbl_play)


func _build_top_hud(parent: Control) -> void:
	_top_panel = MarginContainer.new()
	_top_panel.name = "TopHUD"
	_top_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top_panel.offset_left = HUD_MARGIN_X
	_top_panel.offset_right = -HUD_MARGIN_X
	_top_panel.offset_top = HUD_TOP_MARGIN
	_top_panel.offset_bottom = HUD_TOP_MARGIN + TOP_HUD_HEIGHT
	_top_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(_top_panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_panel.add_child(row)

	# 1. Compact Stage Pill ("1-1")
	_stage_pill = PanelContainer.new()
	_stage_pill.name = "StagePill"
	_stage_pill.custom_minimum_size = Vector2(46, 36)
	_stage_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_stage_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_pill.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.13, 0.26, 0.88), Color(0.42, 0.78, 1.0, 0.78), 11, 6, 2))
	row.add_child(_stage_pill)

	_lbl_stage = _make_label("1-1", 14, Color(0.96, 0.99, 1.0))
	_lbl_stage.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_stage.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_stage.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.14, 0.96))
	_lbl_stage.add_theme_constant_override("outline_size", 3)
	_stage_pill.add_child(_lbl_stage)

	# 2. Glowing Crimson/Amber Enemy Fortress HP Bar (+ numeric HP + tiny Shield icon badge)
	_hp_pill = PanelContainer.new()
	_hp_pill.name = "FortressHPPill"
	_hp_pill.custom_minimum_size = Vector2(118, 36)
	_hp_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hp_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_pill.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.05, 0.09, 0.88), Color(0.96, 0.36, 0.42, 0.80), 11, 5, 3))
	row.add_child(_hp_pill)

	var hp_row := HBoxContainer.new()
	hp_row.add_theme_constant_override("separation", 4)
	hp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_pill.add_child(hp_row)

	_hp_icon = VectorIcon.new()
	_hp_icon.setup("fortress", Color(1.0, 0.44, 0.48), Color(1.0, 0.86, 0.30), Vector2(18, 18))
	_hp_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hp_row.add_child(_hp_icon)

	var hp_stack := Control.new()
	hp_stack.custom_minimum_size = Vector2(58, 22)
	hp_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_stack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hp_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_row.add_child(hp_stack)

	_hp_bar = ProgressBar.new()
	_hp_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hp_bar.min_value = 0.0
	_hp_bar.max_value = 100.0
	_hp_bar.value = 100.0
	_hp_bar.show_percentage = false
	_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_bar.add_theme_stylebox_override("background", _make_panel_style(Color(0.08, 0.03, 0.06, 0.92), Color(0.32, 0.12, 0.16, 0.60), 7, 0, 0))
	_hp_fill_style = _make_panel_style(Color(0.95, 0.24, 0.34, 0.98), Color(1.0, 0.62, 0.56, 0.85), 7, 0, 0)
	_hp_bar.add_theme_stylebox_override("fill", _hp_fill_style)
	hp_stack.add_child(_hp_bar)

	_lbl_hp = _make_label("180", 13, Color(1.0, 0.98, 0.98))
	_lbl_hp.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lbl_hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_hp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_hp.add_theme_color_override("font_outline_color", Color(0.10, 0.02, 0.04, 0.98))
	_lbl_hp.add_theme_constant_override("outline_size", 3)
	hp_stack.add_child(_lbl_hp)

	# Compact Shield Icon Badge inside/next to HP bar (0 words!)
	_shield_badge = HBoxContainer.new()
	_shield_badge.add_theme_constant_override("separation", 2)
	_shield_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_shield_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_row.add_child(_shield_badge)

	_shield_icon = VectorIcon.new()
	_shield_icon.setup("shield", Color(0.24, 0.88, 1.0), Color(0.88, 0.98, 1.0), Vector2(15, 15))
	_shield_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_shield_badge.add_child(_shield_icon)

	_lbl_shield = _make_label("3", 12, Color(0.68, 0.94, 1.0))
	_lbl_shield.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_shield.add_theme_color_override("font_outline_color", Color(0.03, 0.08, 0.14, 0.96))
	_lbl_shield.add_theme_constant_override("outline_size", 3)
	_shield_badge.add_child(_lbl_shield)

	# 3. Bright Golden Coins Pill (aligned near x ~ 52%, y ~ 28px to catch arcing gold coins!)
	_coins_pill = PanelContainer.new()
	_coins_pill.name = "CoinsPill"
	_coins_pill.custom_minimum_size = Vector2(78, 36)
	_coins_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_coins_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coins_pill.add_theme_stylebox_override("panel", _make_panel_style(Color(0.18, 0.12, 0.03, 0.90), Color(1.0, 0.84, 0.24, 0.88), 11, 6, 2))
	row.add_child(_coins_pill)

	var coins_row := HBoxContainer.new()
	coins_row.alignment = BoxContainer.ALIGNMENT_CENTER
	coins_row.add_theme_constant_override("separation", 4)
	coins_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coins_pill.add_child(coins_row)

	var coin_ic := VectorIcon.new()
	coin_ic.setup("coin", Color(1.0, 0.86, 0.22), Color(1.0, 0.99, 0.86), Vector2(18, 18))
	coin_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coins_row.add_child(coin_ic)

	_lbl_coins = _make_label("0", 15, Color(1.0, 0.90, 0.34))
	_lbl_coins.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_coins.add_theme_color_override("font_outline_color", Color(0.16, 0.08, 0.01, 0.98))
	_lbl_coins.add_theme_constant_override("outline_size", 3)
	coins_row.add_child(_lbl_coins)

	# Flexible spacer pushes ONLY 2 >= 44x44px pure-vector pills cleanly to the right
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)

	# 4. Sound Toggle Pill (44x44px pure vector)
	_btn_sound = _make_icon_pill_button("SoundBtn", Color(0.06, 0.13, 0.26, 0.88), Color(0.42, 0.78, 1.0, 0.76), Vector2(44, 44), 12)
	_sound_icon = VectorIcon.new()
	_sound_icon.setup("sound_on", Color(0.86, 0.96, 1.0), Color(1.0, 0.86, 0.28), Vector2(21, 21))
	_center_icon_in_button(_btn_sound, _sound_icon)
	_btn_sound.pressed.connect(_on_mute_pressed)
	row.add_child(_btn_sound)

	# 5. Pause / Menu Pill (44x44px pure vector)
	_btn_pause = _make_icon_pill_button("PauseBtn", Color(0.06, 0.13, 0.26, 0.88), Color(0.42, 0.78, 1.0, 0.76), Vector2(44, 44), 12)
	var pause_ic := VectorIcon.new()
	pause_ic.setup("pause", Color(0.92, 0.97, 1.0), Color(1.0, 0.86, 0.28), Vector2(20, 20))
	_center_icon_in_button(_btn_pause, pause_ic)
	_btn_pause.pressed.connect(open_pause_menu)
	row.add_child(_btn_pause)


func _build_bottom_colossus(parent: Control) -> void:
	_bot_panel = CenterContainer.new()
	_bot_panel.name = "BottomColossusDock"
	_bot_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bot_panel.offset_left = HUD_MARGIN_X
	_bot_panel.offset_right = -HUD_MARGIN_X
	_bot_panel.offset_top = -HUD_BOT_MARGIN - BOT_HUD_HEIGHT
	_bot_panel.offset_bottom = -HUD_BOT_MARGIN
	_bot_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(_bot_panel)

	_btn_colossus = Button.new()
	_btn_colossus.name = "ColossusBtn"
	_btn_colossus.text = ""
	_btn_colossus.custom_minimum_size = Vector2(220, 54)
	_btn_colossus.focus_mode = Control.FOCUS_NONE
	_btn_colossus.clip_children = CanvasItem.CLIP_CHILDREN_DISABLED
	_style_colossus_button(false)
	_btn_colossus.pressed.connect(_on_colossus_pressed)
	_bot_panel.add_child(_btn_colossus)

	_colossus_fill = ColossusFillBar.new()
	_colossus_fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	_btn_colossus.add_child(_colossus_fill)

	var content_row := HBoxContainer.new()
	content_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	content_row.alignment = BoxContainer.ALIGNMENT_CENTER
	content_row.add_theme_constant_override("separation", 8)
	content_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_btn_colossus.add_child(content_row)

	_colossus_icon = VectorIcon.new()
	_colossus_icon.setup("colossus", Color(1.0, 0.88, 0.28), Color(1.0, 0.99, 0.88), Vector2(25, 25))
	_colossus_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	content_row.add_child(_colossus_icon)

	_lbl_colossus = _make_label("0%", 18, Color(0.96, 0.98, 1.0))
	_lbl_colossus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_colossus.add_theme_color_override("font_outline_color", Color(0.05, 0.07, 0.14, 0.98))
	_lbl_colossus.add_theme_constant_override("outline_size", 5)
	content_row.add_child(_lbl_colossus)


func _style_colossus_button(ready: bool) -> void:
	if ready:
		var norm := _make_panel_style(Color(0.32, 0.20, 0.02, 0.94), Color(1.0, 0.90, 0.36, 1.0), 16, 4, 4, 3)
		norm.shadow_color = Color(1.0, 0.78, 0.14, 0.45)
		norm.shadow_size = 8
		var hov := _make_panel_style(Color(0.40, 0.26, 0.04, 0.98), Color(1.0, 0.96, 0.62, 1.0), 16, 4, 4, 3)
		var prs := _make_panel_style(Color(0.24, 0.14, 0.01, 0.98), Color(1.0, 0.86, 0.32, 1.0), 16, 4, 4, 3)
		_btn_colossus.add_theme_stylebox_override("normal", norm)
		_btn_colossus.add_theme_stylebox_override("hover", hov)
		_btn_colossus.add_theme_stylebox_override("pressed", prs)
		_btn_colossus.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	else:
		var norm := _make_panel_style(Color(0.06, 0.12, 0.24, 0.86), Color(0.36, 0.72, 0.96, 0.72), 16, 4, 4, 2)
		var hov := _make_panel_style(Color(0.08, 0.16, 0.30, 0.90), Color(0.46, 0.80, 1.0, 0.82), 16, 4, 4, 2)
		_btn_colossus.add_theme_stylebox_override("normal", norm)
		_btn_colossus.add_theme_stylebox_override("hover", hov)
		_btn_colossus.add_theme_stylebox_override("pressed", norm)
		_btn_colossus.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _build_stage_select_modal(parent: Control) -> void:
	_stage_modal = PanelContainer.new()
	_stage_modal.name = "StageSelectModal"
	_stage_modal.set_anchors_preset(Control.PRESET_CENTER)
	_stage_modal.offset_left = -182
	_stage_modal.offset_right = 182
	_stage_modal.offset_top = -206
	_stage_modal.offset_bottom = 206
	_stage_modal.add_theme_stylebox_override("panel", _make_panel_style(Color(0.04, 0.08, 0.18, 0.97), Color(1.0, 0.84, 0.26, 0.86), 16, 14, 12, 2))
	_stage_modal.visible = false
	parent.add_child(_stage_modal)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_stage_modal.add_child(vbox)

	var hdr := HBoxContainer.new()
	vbox.add_child(hdr)

	var title := _make_label("STAGES", 20, Color(1.0, 0.90, 0.36))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.02, 0.96))
	title.add_theme_constant_override("outline_size", 4)
	hdr.add_child(title)

	var btn_close := _make_icon_pill_button("CloseStagesBtn", Color(0.14, 0.20, 0.34, 0.96), Color(0.56, 0.80, 1.0, 0.78), Vector2(44, 44), 10)
	var x_ic := VectorIcon.new()
	x_ic.setup("close", Color(0.96, 0.98, 1.0), Color.WHITE, Vector2(18, 18))
	_center_icon_in_button(btn_close, x_ic)
	btn_close.pressed.connect(close_modals)
	hdr.add_child(btn_close)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(grid)

	_stage_buttons.clear()
	for s_num in range(1, 11):
		var btn := Button.new()
		btn.name = "StageCard_%d" % s_num
		btn.text = ""
		btn.custom_minimum_size = Vector2(158, 54)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		btn.pressed.connect(_on_stage_card_pressed.bind(s_num))
		grid.add_child(btn)

		var row := HBoxContainer.new()
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(row)

		var lbl_num := _make_label("1-%d" % s_num, 16, Color(0.96, 0.99, 1.0))
		lbl_num.add_theme_color_override("font_outline_color", Color(0.04, 0.08, 0.16, 0.96))
		lbl_num.add_theme_constant_override("outline_size", 3)
		row.add_child(lbl_num)

		var stars_row := HBoxContainer.new()
		stars_row.add_theme_constant_override("separation", 3)
		stars_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		stars_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(stars_row)

		var star_icons: Array[VectorIcon] = []
		for _st in 3:
			var sic := VectorIcon.new()
			sic.setup("star_empty", Color(1.0, 0.86, 0.24), Color.WHITE, Vector2(16, 16))
			stars_row.add_child(sic)
			star_icons.append(sic)

		var lock_ic := VectorIcon.new()
		lock_ic.setup("lock", Color(0.60, 0.68, 0.80), Color.WHITE, Vector2(18, 18))
		lock_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lock_ic.visible = false
		row.add_child(lock_ic)

		_stage_buttons.append({
			"stage": s_num,
			"btn": btn,
			"lbl": lbl_num,
			"stars_row": stars_row,
			"stars": star_icons,
			"lock": lock_ic,
		})

	_btn_stage_endless = _make_touch_button("ENDLESS", Color(0.44, 0.22, 0.68), Vector2(0, 46), 15, 12)
	_btn_stage_endless.name = "EndlessStageBtn"
	_btn_stage_endless.visible = false
	_btn_stage_endless.pressed.connect(_on_stage_card_pressed.bind(11))
	vbox.add_child(_btn_stage_endless)


func _build_pause_modal(parent: Control) -> void:
	_pause_modal = PanelContainer.new()
	_pause_modal.name = "PauseModal"
	_pause_modal.set_anchors_preset(Control.PRESET_CENTER)
	_pause_modal.offset_left = -168
	_pause_modal.offset_right = 168
	_pause_modal.offset_top = -286
	_pause_modal.offset_bottom = 286
	_pause_modal.add_theme_stylebox_override("panel", _make_panel_style(Color(0.04, 0.08, 0.18, 0.97), Color(0.36, 0.82, 1.0, 0.84), 16, 14, 12, 2))
	_pause_modal.visible = false
	parent.add_child(_pause_modal)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_pause_modal.add_child(vbox)

	var hdr := HBoxContainer.new()
	vbox.add_child(hdr)

	_lbl_pause_title = _make_label("PAUSED", 20, Color(0.92, 0.98, 1.0))
	_lbl_pause_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_pause_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hdr.add_child(_lbl_pause_title)

	var btn_close := _make_icon_pill_button("ClosePauseBtn", Color(0.14, 0.20, 0.34, 0.96), Color(0.56, 0.80, 1.0, 0.78), Vector2(44, 44), 10)
	var x_ic := VectorIcon.new()
	x_ic.setup("close", Color(0.96, 0.98, 1.0), Color.WHITE, Vector2(18, 18))
	_center_icon_in_button(btn_close, x_ic)
	btn_close.pressed.connect(close_modals)
	hdr.add_child(btn_close)

	_btn_pause_resume = _make_touch_button("RESUME", Color(0.10, 0.56, 0.42), Vector2(44, 48), 15, 11)
	_btn_pause_resume.name = "ResumeBtn"
	_btn_pause_resume.pressed.connect(close_modals)
	vbox.add_child(_btn_pause_resume)

	_btn_pause_account = _make_touch_button("ACCOUNT: Guest · Local Save", Color(0.12, 0.30, 0.56), Vector2(44, 48), 13, 11)
	_btn_pause_account.name = "PauseAccountBtn"
	_btn_pause_account.pressed.connect(open_account_modal)
	vbox.add_child(_btn_pause_account)

	_btn_pause_stages = _make_touch_button("STAGES", Color(0.14, 0.34, 0.64), Vector2(0, 46), 14, 11)
	_btn_pause_stages.name = "PauseStagesBtn"
	_btn_pause_stages.pressed.connect(open_stage_select)
	vbox.add_child(_btn_pause_stages)

	_btn_pause_quality = _make_touch_button("GFX: MED", Color(0.14, 0.24, 0.44), Vector2(0, 46), 14, 11)
	_btn_pause_quality.name = "QualityBtn"
	_btn_pause_quality.pressed.connect(_on_quality_pressed)
	vbox.add_child(_btn_pause_quality)

	_btn_pause_sound = _make_touch_button("SOUND: ON", Color(0.12, 0.34, 0.34), Vector2(0, 46), 14, 11)
	_btn_pause_sound.name = "PauseSoundBtn"
	_btn_pause_sound.pressed.connect(_on_mute_pressed)
	vbox.add_child(_btn_pause_sound)

	_btn_pause_perf = _make_touch_button("PERF HUD: OFF", Color(0.16, 0.20, 0.34), Vector2(0, 46), 14, 11)
	_btn_pause_perf.name = "PerfToggleBtn"
	_btn_pause_perf.pressed.connect(_on_perf_toggle_pressed)
	vbox.add_child(_btn_pause_perf)

	_btn_pause_updates = _make_touch_button("CHECK FOR UPDATES · v%s" % AppUpdateCheckerScript.APP_VERSION, Color(0.10, 0.26, 0.46), Vector2(44, 46), 12, 11)
	_btn_pause_updates.name = "CheckUpdatesBtn"
	_btn_pause_updates.pressed.connect(_on_check_updates_pressed)
	vbox.add_child(_btn_pause_updates)

	_btn_pause_restart = _make_touch_button("RESTART", Color(0.56, 0.34, 0.08), Vector2(0, 46), 14, 11)
	_btn_pause_restart.name = "PauseRestartBtn"
	_btn_pause_restart.pressed.connect(_on_restart_pressed)
	vbox.add_child(_btn_pause_restart)

	_btn_pause_title = _make_touch_button("TITLE", Color(0.46, 0.16, 0.24), Vector2(0, 46), 14, 11)
	_btn_pause_title.name = "PauseTitleBtn"
	_btn_pause_title.pressed.connect(_enter_title_state)
	vbox.add_child(_btn_pause_title)


func _build_result_modal(parent: Control) -> void:
	_result_modal = PanelContainer.new()
	_result_modal.name = "ResultModal"
	_result_modal.set_anchors_preset(Control.PRESET_CENTER)
	_result_modal.offset_left = -168
	_result_modal.offset_right = 168
	_result_modal.offset_top = -156
	_result_modal.offset_bottom = 156
	_result_modal.add_theme_stylebox_override("panel", _make_panel_style(Color(0.04, 0.08, 0.18, 0.97), Color(1.0, 0.84, 0.26, 0.90), 18, 16, 14, 2))
	_result_modal.visible = false
	parent.add_child(_result_modal)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 10)
	_result_modal.add_child(vbox)

	# 3-Star Vector Row (shown on Victory)
	_result_stars_row = HBoxContainer.new()
	_result_stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_result_stars_row.add_theme_constant_override("separation", 12)
	vbox.add_child(_result_stars_row)

	_result_star_icons.clear()
	for idx in 3:
		var sic := VectorIcon.new()
		var sz := Vector2(46, 46) if idx == 1 else Vector2(38, 38)
		sic.setup("star", Color(1.0, 0.86, 0.22), Color(1.0, 0.99, 0.86), sz)
		sic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_result_stars_row.add_child(sic)
		_result_star_icons.append(sic)

	_lbl_result_title = _make_label("VICTORY!", 26, Color(1.0, 0.90, 0.34))
	_lbl_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_result_title.add_theme_color_override("font_outline_color", Color(0.10, 0.06, 0.01, 0.98))
	_lbl_result_title.add_theme_constant_override("outline_size", 5)
	vbox.add_child(_lbl_result_title)

	_lbl_result_stage = _make_label("1-1", 15, Color(0.78, 0.90, 1.0))
	_lbl_result_stage.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_lbl_result_stage)

	# Compact Reward Coin Pill
	var reward_wrap := CenterContainer.new()
	vbox.add_child(reward_wrap)

	_result_reward_pill = PanelContainer.new()
	_result_reward_pill.custom_minimum_size = Vector2(138, 40)
	_result_reward_pill.add_theme_stylebox_override("panel", _make_panel_style(Color(0.20, 0.14, 0.03, 0.94), Color(1.0, 0.84, 0.24, 0.86), 12, 10, 4))
	reward_wrap.add_child(_result_reward_pill)

	var rew_row := HBoxContainer.new()
	rew_row.alignment = BoxContainer.ALIGNMENT_CENTER
	rew_row.add_theme_constant_override("separation", 6)
	_result_reward_pill.add_child(rew_row)

	var rew_coin := VectorIcon.new()
	rew_coin.setup("coin", Color(1.0, 0.86, 0.22), Color(1.0, 0.99, 0.86), Vector2(22, 22))
	rew_coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rew_row.add_child(rew_coin)

	_lbl_result_reward = _make_label("+100", 18, Color(1.0, 0.92, 0.38))
	_lbl_result_reward.add_theme_color_override("font_outline_color", Color(0.16, 0.08, 0.01, 0.96))
	_lbl_result_reward.add_theme_constant_override("outline_size", 3)
	rew_row.add_child(_lbl_result_reward)

	# Action buttons (>= 52px tall!)
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 10)
	vbox.add_child(btn_row)

	_btn_result_stages = _make_icon_pill_button("ResultStagesBtn", Color(0.14, 0.24, 0.44, 0.96), Color(0.54, 0.82, 1.0, 0.80), Vector2(54, 54), 14)
	var st_ic := VectorIcon.new()
	st_ic.setup("stages", Color(0.84, 0.94, 1.0), Color(1.0, 0.86, 0.28), Vector2(22, 22))
	_center_icon_in_button(_btn_result_stages, st_ic)
	_btn_result_stages.pressed.connect(open_stage_select)
	btn_row.add_child(_btn_result_stages)

	_btn_result_retry = _make_touch_button("RETRY", Color(0.18, 0.40, 0.72), Vector2(104, 54), 16, 14)
	_btn_result_retry.name = "ResultRetryBtn"
	_btn_result_retry.pressed.connect(_on_restart_pressed)
	btn_row.add_child(_btn_result_retry)

	_btn_result_next = _make_touch_button("NEXT", Color(0.10, 0.62, 0.40), Vector2(118, 54), 17, 14)
	_btn_result_next.name = "ResultNextBtn"
	_btn_result_next.pressed.connect(_on_next_stage_pressed)
	btn_row.add_child(_btn_result_next)


func _build_account_modal(parent: Control) -> void:
	_account_modal = AccountModalScript.new()
	parent.add_child(_account_modal)
	_account_modal.setup_modal(account_manager)
	_account_modal.closed.connect(close_modals)
	_account_modal.account_changed.connect(_on_account_changed)


# =============================================================================
# STATE TRANSITIONS & PERSISTENCE COMPATIBILITY
# =============================================================================
func _enter_title_state() -> void:
	_state = STATE_TITLE
	_pointer_dragging = false
	_script_firing = false
	_close_all_modals_only()
	_title_root.visible = true
	_top_panel.visible = false
	_bot_panel.visible = false
	_perf_pill.visible = false
	if _overlay_2d != null:
		_overlay_2d.active_playing = false
		_overlay_2d.clear_all()
	if engine != null:
		engine.load_stage(_selected_stage)
		engine.is_firing = false
	_last_phase = engine.phase if engine != null else -1
	_sync_engine_trackers()
	_refresh_sound_icons()
	if _btn_title_account != null and account_manager != null:
		_btn_title_account.refresh_from_manager(account_manager)


func _start_stage(stage_num: int) -> void:
	_selected_stage = maxi(1, stage_num)
	_state = STATE_PLAYING
	_pointer_dragging = false
	_script_firing = false
	_local_has_acted = false
	_local_idle_sec = 0.0
	_vault_shower_accum = 0.0
	_accumulator = 0.0

	_close_all_modals_only()
	_title_root.visible = false
	_top_panel.visible = true
	_bot_panel.visible = true
	_perf_pill.visible = _show_perf_pill

	if engine != null:
		engine.load_stage(_selected_stage)
		engine.is_firing = false
		_try_set_engine_prop("has_player_acted", false)
		_try_set_engine_prop("idle_sec", 0.0)
	_last_phase = engine.phase if engine != null else -1
	_sync_engine_trackers()
	if _overlay_2d != null:
		_overlay_2d.clear_all()
		_overlay_2d.active_playing = true
	_apply_safe_area_insets()
	_refresh_hud(true)


func _is_any_modal_open() -> bool:
	return (
		(_stage_modal != null and _stage_modal.visible)
		or (_pause_modal != null and _pause_modal.visible)
		or (_result_modal != null and _result_modal.visible)
		or (_account_modal != null and _account_modal.visible)
	)


func _close_all_modals_only() -> void:
	if _stage_modal != null:
		_stage_modal.visible = false
	if _pause_modal != null:
		_pause_modal.visible = false
	if _result_modal != null:
		_result_modal.visible = false
	if _account_modal != null:
		_account_modal.visible = false
	if _modal_backdrop != null:
		_modal_backdrop.visible = false


func _load_engine_save() -> void:
	if engine == null:
		return
	if engine.has_method("load_progress"):
		engine.call("load_progress")
	elif engine.has_method("load_persistent"):
		engine.call("load_persistent")
	var u_v: Variant = engine.get("unlocked_stage")
	if u_v != null:
		_unlocked_stage = maxi(1, int(u_v))
	var stars_v: Variant = engine.get("stage_stars")
	if stars_v is Dictionary:
		for k in (stars_v as Dictionary).keys():
			_stage_stars[int(k)] = int(stars_v[k])
	elif stars_v is Array:
		var arr: Array = stars_v
		for idx in arr.size():
			var sv := int(arr[idx])
			if sv > 0:
				_stage_stars[idx + 1] = sv


func _save_engine_progress() -> void:
	if engine == null:
		return
	_try_set_engine_prop("unlocked_stage", _unlocked_stage)
	var stars_v: Variant = engine.get("stage_stars")
	if stars_v is Dictionary:
		var d: Dictionary = stars_v
		for k in _stage_stars.keys():
			var sk := str(k)
			d[sk] = maxi(int(d.get(sk, 0)), int(_stage_stars[k]))
	if engine.has_method("save_progress"):
		engine.call("save_progress")
	elif engine.has_method("save_persistent"):
		engine.call("save_persistent")


func _try_set_engine_prop(prop: String, val: Variant) -> void:
	if engine == null:
		return
	if engine.get(prop) != null:
		engine.set(prop, val)


func _sync_engine_trackers() -> void:
	if engine == null:
		return
	var c_seq: Variant = engine.get("coin_arc_seq")
	_last_coin_arc_seq = int(c_seq) if c_seq != null else 0
	var p_seq: Variant = engine.get("pop_seq")
	_last_pop_seq = int(p_seq) if p_seq != null else 0
	_last_coins_seen = engine.coins
	_last_shield_seen = engine.shield_charges
	_gate_prev_flash.clear()
	_gate_pop_cd.clear()
	for _i in engine.gates.size():
		_gate_prev_flash.append(0.0)
		_gate_pop_cd.append(0.0)


func _mark_player_acted() -> void:
	if _local_has_acted:
		return
	_local_has_acted = true
	if engine != null:
		if engine.has_method("mark_player_acted"):
			engine.call("mark_player_acted")
		else:
			_try_set_engine_prop("has_player_acted", true)


func _is_idle_aim_cue_active() -> bool:
	if _state != STATE_PLAYING or engine == null or _is_any_modal_open():
		return false
	if engine.phase != SwarmEngine.PHASE_PLAYING:
		return false
	if _local_has_acted:
		return false
	if engine.has_method("is_idle_aim_cue_active"):
		return bool(engine.call("is_idle_aim_cue_active"))
	return _local_idle_sec >= 2.2


func _get_coins_pill_center() -> Vector2:
	if _coins_pill != null and _coins_pill.is_visible_in_tree() and _coins_pill.size.x > 10.0:
		var r := _coins_pill.get_global_rect()
		# Aim arcing coins & arrival sparkles onto the gold coin icon on the left side of the pill
		# so the numeric coin digits stay 100% crisp and legible during peak bursts!
		return Vector2(r.position.x + minf(22.0, r.size.x * 0.30), r.position.y + r.size.y * 0.5)
	var vp := get_viewport()
	var vw := vp.get_visible_rect().size.x if vp != null else 420.0
	return Vector2(vw * 0.52, 28.0 + _safe_top)


# =============================================================================
# INPUT HANDLING
# =============================================================================
func _screen_x_to_world_x(screen_x: float) -> float:
	var vp_w: float = maxf(1.0, get_viewport().get_visible_rect().size.x)
	var frac: float = clampf(screen_x / vp_w, 0.0, 1.0)
	return lerpf(SwarmEngine.CANNON_MIN_X, SwarmEngine.CANNON_MAX_X, frac)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_ESCAPE:
				if _is_any_modal_open() and _state != STATE_RESULT:
					close_modals()
				elif _state == STATE_PLAYING:
					open_pause_menu()
				return
			elif ke.keycode == KEY_M:
				_on_mute_pressed()
				return
			elif ke.keycode == KEY_Q:
				_on_quality_pressed()
				return
			if _state == STATE_TITLE and (ke.keycode == KEY_ENTER or ke.keycode == KEY_SPACE):
				if not _is_any_modal_open():
					start_game_from_title()
				return
			if _state == STATE_RESULT:
				if (ke.keycode == KEY_ENTER or ke.keycode == KEY_N) and engine.phase == SwarmEngine.PHASE_VICTORY:
					_on_next_stage_pressed()
				elif ke.keycode == KEY_R:
					_on_restart_pressed()
				return
			if _state == STATE_PLAYING and not _is_any_modal_open():
				if ke.keycode == KEY_E:
					_on_colossus_pressed()
				elif ke.keycode == KEY_R:
					_on_restart_pressed()
		return

	if _state != STATE_PLAYING or _is_any_modal_open():
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_pointer_dragging = mb.pressed
			if mb.pressed:
				engine.set_cannon_target_x(_screen_x_to_world_x(mb.position.x))
				_mark_player_acted()
	elif event is InputEventMouseMotion:
		if _pointer_dragging:
			var mm: InputEventMouseMotion = event as InputEventMouseMotion
			engine.set_cannon_target_x(_screen_x_to_world_x(mm.position.x))
			_mark_player_acted()
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			_pointer_dragging = true
			_pointer_id = st.index
			engine.set_cannon_target_x(_screen_x_to_world_x(st.position.x))
			_mark_player_acted()
		elif st.index == _pointer_id:
			_pointer_dragging = false
			_pointer_id = -1
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.index == _pointer_id or _pointer_id == -1:
			_pointer_dragging = true
			engine.set_cannon_target_x(_screen_x_to_world_x(sd.position.x))
			_mark_player_acted()


# =============================================================================
# MAIN LOOP
# =============================================================================
func _process(delta: float) -> void:
	var clamped_dt: float = minf(delta, 0.1)
	_ui_anim_time += clamped_dt
	_smooth_frame_ms = lerpf(_smooth_frame_ms, delta * 1000.0, 0.15)

	# Gentle pulse on Title PLAY CTA
	if _state == STATE_TITLE and _btn_play != null and _btn_play.visible:
		_btn_play.pivot_offset = _btn_play.size * 0.5
		var s := 1.0 + 0.025 * sin(_ui_anim_time * 3.8)
		_btn_play.scale = Vector2(s, s)

	# Title screen: keep 3D sunlit viaduct, river, swaying gates & brass cannon vividly alive!
	if _state == STATE_TITLE:
		if engine != null:
			engine.elapsed_time += clamped_dt
			engine.cannon_target_x = SwarmEngine.WORLD_WIDTH * 0.5 + sin(_ui_anim_time * 0.72) * 76.0
			engine.cannon_x = lerpf(engine.cannon_x, engine.cannon_target_x, minf(1.0, clamped_dt * 6.0))
			_try_set_engine_prop("prev_cannon_x", engine.cannon_x)
			_try_set_engine_prop("interp_alpha", 1.0)
			if engine.has_method("_update_stage_mechanisms"):
				engine.call("_update_stage_mechanisms", clamped_dt)
			renderer.sync_from_engine(engine)
		return

	var is_paused := _is_any_modal_open() and (_state == STATE_PLAYING)

	if _state == STATE_PLAYING and not is_paused:
		# Keyboard continuous steering & firing
		var steer_dir: float = 0.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			steer_dir -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			steer_dir += 1.0
		if steer_dir != 0.0:
			engine.steer_cannon(steer_dir * 310.0 * clamped_dt)
			_mark_player_acted()

		var kb_fire := Input.is_key_pressed(KEY_SPACE)
		if kb_fire:
			_mark_player_acted()
		engine.is_firing = _pointer_dragging or _script_firing or kb_fire

		if not _local_has_acted and engine.phase == SwarmEngine.PHASE_PLAYING:
			_local_idle_sec += clamped_dt

		# Fixed 60Hz deterministic simulation accumulator
		_accumulator += clamped_dt
		var steps: int = 0
		while _accumulator >= SwarmEngine.FIXED_DT and steps < 4:
			engine.step_fixed(SwarmEngine.FIXED_DT)
			_accumulator -= SwarmEngine.FIXED_DT
			steps += 1
		_try_set_engine_prop("interp_alpha", clampf(_accumulator / SwarmEngine.FIXED_DT, 0.0, 1.0))

		# Harvest visual 2D pops & arcing gold coins BEFORE audio_synth resets sfx counters!
		_harvest_engine_feedback(clamped_dt)
		audio_synth.drain_engine_events(engine)
		renderer.sync_from_engine(engine)
	elif renderer != null and engine != null:
		renderer.sync_from_engine(engine)

	# Step 2D overlay (coins, sparkles, fanned comic pops, gloved ghost drag hand)
	if _overlay_2d != null:
		_overlay_2d.active_playing = (_state == STATE_PLAYING)
		_overlay_2d.coins_target_pos = _get_coins_pill_center()
		_overlay_2d.idle_cue_active = _is_idle_aim_cue_active()
		var arrived := _overlay_2d.step_overlay(clamped_dt)
		if arrived > 0:
			_coins_pill_pop = 1.0

	# Coins pill arrival bounce
	if _coins_pill != null:
		_coins_pill.pivot_offset = _coins_pill.size * 0.5
		if _coins_pill_pop > 0.01:
			_coins_pill_pop = maxf(0.0, _coins_pill_pop - clamped_dt * 5.2)
			var sc := 1.0 + 0.16 * sin(_coins_pill_pop * PI)
			_coins_pill.scale = Vector2(sc, sc)
		else:
			_coins_pill.scale = Vector2.ONE

	# Animate Colossus fill & pulsing glow smoothly every frame
	if _colossus_fill != null and engine != null:
		var ch_ratio := clampf(engine.champion_charge / SwarmEngine.CHAMPION_CHARGE_MAX, 0.0, 1.0)
		_colossus_fill.fill_ratio = ch_ratio
		_colossus_fill.is_ready = (ch_ratio >= 0.999)
		_colossus_fill.anim_time = _ui_anim_time
		_colossus_fill.queue_redraw()
		if _btn_colossus != null:
			_btn_colossus.pivot_offset = _btn_colossus.size * 0.5
			if ch_ratio >= 0.999:
				var p_sc := 1.0 + 0.03 * sin(_ui_anim_time * 6.5)
				_btn_colossus.scale = Vector2(p_sc, p_sc)
			else:
				_btn_colossus.scale = Vector2.ONE

	_hud_timer += delta
	if _hud_timer >= 0.08 or (engine != null and engine.phase != _last_phase):
		_hud_timer = 0.0
		_refresh_hud(false)


# =============================================================================
# 2D OVERLAY FEEDBACK HARVESTING (Parabolic Coins + Fanned Comic Pops)
# =============================================================================
func _project_engine_pos(ex: float, ey: float, wy: float = 1.35) -> Vector2:
	var vp := get_viewport()
	var vp_sz := vp.get_visible_rect().size if vp != null else Vector2(420.0, 747.0)
	if renderer == null or renderer.camera == null or DisplayServer.get_name() == "headless":
		return Vector2(
			clampf((ex / SwarmEngine.WORLD_WIDTH) * vp_sz.x, 24.0, vp_sz.x - 24.0),
			clampf((ey / SwarmEngine.WORLD_HEIGHT) * vp_sz.y, 70.0, vp_sz.y - 80.0)
		)
	var wx: float
	var wz: float
	# Automatically support both logical arena coords (0..420, 0..720) and 3D world coords
	if ex >= 15.0 or ey >= 25.0:
		wx = SwarmRenderer3D.to_3d_x(ex)
		wz = SwarmRenderer3D.to_3d_z(ey)
	else:
		wx = ex
		wz = ey
	var wp := Vector3(wx, wy, wz)
	if renderer.camera.is_position_behind(wp):
		return Vector2(vp_sz.x * 0.5, vp_sz.y * 0.35)
	return renderer.camera.unproject_position(wp)


func _harvest_engine_feedback(dt: float) -> void:
	if engine == null or _overlay_2d == null:
		return

	var spawned_coins_this_frame := false

	# 1. Engine explicit coin_arc_seq hook (from sg-engine)
	var c_seq_v: Variant = engine.get("coin_arc_seq")
	if c_seq_v != null:
		var c_seq := int(c_seq_v)
		if c_seq != _last_coin_arc_seq:
			_last_coin_arc_seq = c_seq
			var cx_v: Variant = engine.get("last_coin_x")
			var cz_v: Variant = engine.get("last_coin_z")
			var amt_v: Variant = engine.get("last_coin_amount")
			var cx := float(cx_v) if cx_v != null else SwarmEngine.WORLD_WIDTH * 0.5
			var cz := float(cz_v) if cz_v != null else SwarmEngine.BASE_Y + 40.0
			var amt := int(amt_v) if amt_v != null else 2
			var sp := _project_engine_pos(cx, cz, 1.35)
			var cnt := clampi(2 + int(amt / 4), 2, 6)
			_overlay_2d.spawn_gold_coins(sp, cnt)
			spawned_coins_this_frame = true

	# 2. Fallback coin arc launcher from coins delta / vault hits / fortress hits
	var coins_delta := engine.coins - _last_coins_seen
	if coins_delta > 0:
		_last_coins_seen = engine.coins
		if not spawned_coins_this_frame:
			var origin_y := SwarmEngine.VAULT_Y if engine.phase == SwarmEngine.PHASE_LOOT_FRENZY else (SwarmEngine.BASE_Y + 120.0)
			var origin_x := SwarmEngine.WORLD_WIDTH * 0.5 + randf_range(-55.0, 55.0)
			var sp2 := _project_engine_pos(origin_x, origin_y, 1.4)
			var cnt2 := clampi(1 + int(coins_delta / 3), 2, 5)
			_overlay_2d.spawn_gold_coins(sp2, cnt2)
			spawned_coins_this_frame = true
	else:
		_last_coins_seen = engine.coins

	# Vault frenzy celebratory fountain shower
	if engine.phase == SwarmEngine.PHASE_LOOT_FRENZY:
		_vault_shower_accum += dt
		if _vault_shower_accum >= 0.24:
			_vault_shower_accum = 0.0
			var vsp := _project_engine_pos(SwarmEngine.WORLD_WIDTH * 0.5 + randf_range(-48.0, 48.0), SwarmEngine.VAULT_Y, 1.8)
			_overlay_2d.spawn_gold_coins(vsp, 3)

	# 3. Engine pop_events fixed-size ring buffer (indexed by pop_seq % ring_size; NEVER clear!)
	var harvested_engine_pop := false
	var p_seq_v: Variant = engine.get("pop_seq")
	if p_seq_v != null:
		var p_seq := int(p_seq_v)
		if p_seq > _last_pop_seq:
			var pop_arr_v: Variant = engine.get("pop_events")
			if pop_arr_v is Array and not (pop_arr_v as Array).is_empty():
				var ring: Array = pop_arr_v
				var rsz: int = ring.size()
				var start_seq: int = maxi(_last_pop_seq + 1, p_seq - rsz + 1)
				for sq in range(start_seq, p_seq + 1):
					var ev: Variant = ring[sq % rsz]
					if ev is Dictionary:
						var d: Dictionary = ev
						if int(d.get("seq", 0)) == sq:
							var ptxt := str(d.get("text", ""))
							if not ptxt.is_empty():
								var px := float(d.get("x", SwarmEngine.WORLD_WIDTH * 0.5))
								var pz := float(d.get("z", 340.0))
								_spawn_styled_pop(px, pz, ptxt, d.get("kind", 0))
								harvested_engine_pop = true
			else:
				var ptxt2 := str(engine.get("last_pop_text"))
				if not ptxt2.is_empty():
					var px2 := float(engine.get("last_pop_x"))
					var pz2 := float(engine.get("last_pop_z"))
					_spawn_styled_pop(px2, pz2, ptxt2, engine.get("last_pop_kind"))
					harvested_engine_pop = true
			_last_pop_seq = p_seq

	# 4. Crisp Gate Multiply/Add/Div Comic Pops (rate-limited per gate so zero spam!)
	if _gate_prev_flash.size() != engine.gates.size():
		_gate_prev_flash.resize(engine.gates.size())
		_gate_pop_cd.resize(engine.gates.size())
		for i in engine.gates.size():
			_gate_prev_flash[i] = 0.0
			_gate_pop_cd[i] = 0.0

	for g_idx in engine.gates.size():
		_gate_pop_cd[g_idx] = maxf(0.0, _gate_pop_cd[g_idx] - dt)
		var g: Dictionary = engine.gates[g_idx]
		var fl := float(g.get("flash", 0.0))
		if not harvested_engine_pop and fl > 0.72 and _gate_prev_flash[g_idx] <= 0.72 and _gate_pop_cd[g_idx] <= 0.0:
			_gate_pop_cd[g_idx] = 0.55
			var gk := int(g.get("kind", SwarmEngine.GATE_MUL))
			var gv := int(g.get("value", 2))
			var gx := float(g.get("x", SwarmEngine.WORLD_WIDTH * 0.5))
			var gy := float(g.get("y", 360.0))
			if gk == SwarmEngine.GATE_MUL:
				_spawn_styled_pop(gx, gy, "×%d!" % gv, "mul")
			elif gk == SwarmEngine.GATE_ADD:
				_spawn_styled_pop(gx, gy, "+%d" % gv, "add")
			else:
				_spawn_styled_pop(gx, gy, "÷%d" % gv, "bad")
		_gate_prev_flash[g_idx] = fl

	# 5. Shield breach warning pop
	if engine.shield_charges < _last_shield_seen:
		var sp_sh := _project_engine_pos(engine.cannon_x, SwarmEngine.SHIELD_LINE_Y - 24.0, 1.5)
		_overlay_2d.spawn_comic_pop(sp_sh, "-1", Color(1.0, 0.34, 0.42), 20, 0.75)
	_last_shield_seen = engine.shield_charges


func _spawn_styled_pop(px: float, pz: float, txt: String, kind_val: Variant) -> void:
	if _overlay_2d == null:
		return
	var sp := _project_engine_pos(px, pz, 1.8)
	var col := Color(0.32, 0.96, 1.0)
	var fsz := 18
	var life := 0.68
	if kind_val is int:
		match int(kind_val):
			0: # POP_GATE_MUL
				col = Color(0.30, 0.95, 1.0)
				fsz = 19
			1: # POP_GATE_ADD
				col = Color(0.34, 0.98, 0.64)
				fsz = 18
			2: # POP_GATE_DIV
				col = Color(1.0, 0.36, 0.44)
				fsz = 18
			3: # POP_COLOSSUS
				col = Color(1.0, 0.90, 0.26)
				fsz = 23
				life = 0.95
			4: # POP_COIN
				col = Color(1.0, 0.88, 0.24)
				fsz = 17
			5: # POP_FORTRESS
				col = Color(1.0, 0.62, 0.26)
				fsz = 17
			6: # POP_PRISM
				col = Color(0.56, 0.96, 1.0)
				fsz = 18
	else:
		var k := str(kind_val).to_lower()
		if k.contains("colossus") or txt.contains("COLOSSUS"):
			col = Color(1.0, 0.90, 0.26)
			fsz = 23
			life = 0.95
		elif k.contains("add") or txt.begins_with("+"):
			col = Color(0.34, 0.98, 0.64)
			fsz = 18
		elif k.contains("bad") or k.contains("div") or txt.begins_with("-") or txt.begins_with("÷"):
			col = Color(1.0, 0.36, 0.44)
			fsz = 18
		elif k.contains("coin") or k.contains("gold") or txt.contains("$"):
			col = Color(1.0, 0.88, 0.24)
			fsz = 17
	_overlay_2d.spawn_comic_pop(sp, txt, col, fsz, life)


# =============================================================================
# HUD REFRESH
# =============================================================================
func _refresh_hud(force: bool) -> void:
	if engine == null:
		return

	# Opt-in perf pill (strictly hidden unless user enabled it in Pause modal!)
	if _perf_pill != null:
		_perf_pill.visible = _show_perf_pill and (_state == STATE_PLAYING)
		if _perf_pill.visible:
			var fps: int = int(Engine.get_frames_per_second())
			var dc: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			_lbl_bench.text = "FPS %d | %.1fms | DC %d | %d (%d/%d)" % [
				fps, _smooth_frame_ms, dc, engine.active_count, engine.player_count, engine.enemy_count
			]

	if _state == STATE_TITLE:
		return

	# Stage Pill: numeric compact tag ("1-1" or "E1") -> 0 prose words!
	if engine.is_endless:
		_lbl_stage.text = "E%d" % (engine.stage_number - 10)
	else:
		_lbl_stage.text = "1-%d" % engine.stage_number

	# Enemy Fortress HP Bar OR Loot Frenzy Gold Vault Timer Bar
	if engine.phase == SwarmEngine.PHASE_LOOT_FRENZY:
		var frac := clampf(engine.loot_timer / SwarmEngine.LOOT_FRENZY_DURATION, 0.0, 1.0)
		_hp_bar.value = frac * 100.0
		_hp_fill_style.bg_color = Color(1.0, 0.82, 0.16, 0.98)
		_hp_fill_style.border_color = Color(1.0, 0.98, 0.70, 0.95)
		_hp_icon.setup("vault", Color(1.0, 0.88, 0.24), Color(1.0, 0.99, 0.88), Vector2(18, 18))
		_lbl_hp.text = "%.1fs" % maxf(0.0, engine.loot_timer)
		_shield_badge.visible = false
	else:
		var hp_ratio := clampf(engine.base_hp / maxf(1.0, engine.base_max_hp), 0.0, 1.0)
		_hp_bar.value = hp_ratio * 100.0
		if hp_ratio < 0.35:
			_hp_fill_style.bg_color = Color(1.0, 0.56, 0.14, 0.98)
			_hp_fill_style.border_color = Color(1.0, 0.86, 0.44, 0.90)
		else:
			_hp_fill_style.bg_color = Color(0.95, 0.24, 0.34, 0.98)
			_hp_fill_style.border_color = Color(1.0, 0.62, 0.56, 0.85)
		_hp_icon.setup("fortress", Color(1.0, 0.44, 0.48), Color(1.0, 0.86, 0.30), Vector2(18, 18))
		_lbl_hp.text = "%d" % int(ceilf(engine.base_hp))
		_shield_badge.visible = (engine.shield_charges > 0)
		_lbl_shield.text = "%d" % engine.shield_charges
		if engine.shield_flash > 0.12:
			_shield_icon.setup("shield", Color(1.0, 0.34, 0.42), Color(1.0, 0.92, 0.92), Vector2(15, 15))
		else:
			_shield_icon.setup("shield", Color(0.24, 0.88, 1.0), Color(0.88, 0.98, 1.0), Vector2(15, 15))

	# Coins Pill
	_lbl_coins.text = "%d" % engine.coins

	# Bottom Colossus Charge Pill (<= 1 word!)
	var ch_pct: int = int(floorf(clampf(engine.champion_charge, 0.0, 100.0)))
	var ready := engine.champion_charge >= SwarmEngine.CHAMPION_CHARGE_MAX
	_style_colossus_button(ready)
	if ready:
		_lbl_colossus.text = "COLOSSUS"
		_lbl_colossus.add_theme_color_override("font_color", Color(1.0, 0.98, 0.84))
		_colossus_icon.setup("colossus", Color(1.0, 0.92, 0.32), Color(1.0, 1.0, 0.92), Vector2(26, 26))
	else:
		_lbl_colossus.text = "%d%%" % ch_pct
		_lbl_colossus.add_theme_color_override("font_color", Color(0.88, 0.95, 1.0))
		_colossus_icon.setup("colossus", Color(0.56, 0.86, 1.0), Color(0.94, 0.98, 1.0), Vector2(24, 24))

	# Phase transitions -> 3-Star Victory / Defeat Card
	if force or engine.phase != _last_phase:
		_last_phase = engine.phase
		if engine.phase == SwarmEngine.PHASE_VICTORY:
			_on_stage_victory()
		elif engine.phase == SwarmEngine.PHASE_DEFEAT:
			_on_stage_defeat()


func _on_stage_victory() -> void:
	_state = STATE_RESULT
	_pointer_dragging = false
	_script_firing = false
	if _overlay_2d != null:
		_overlay_2d.active_playing = false

	var stars := clampi(engine.shield_charges, 1, 3)
	var prev_stars := int(_stage_stars.get(engine.stage_number, 0))
	if stars > prev_stars:
		_stage_stars[engine.stage_number] = stars
	if engine.stage_number + 1 > _unlocked_stage:
		_unlocked_stage = mini(11, engine.stage_number + 1)
	_save_engine_progress()
	if account_manager != null and account_manager.is_signed_in():
		account_manager.sync_now()

	_result_stars_row.visible = true
	for i in 3:
		var earned := i < stars
		var sz := Vector2(46, 46) if i == 1 else Vector2(38, 38)
		if earned:
			_result_star_icons[i].setup("star", Color(1.0, 0.86, 0.22), Color(1.0, 0.99, 0.86), sz)
		else:
			_result_star_icons[i].setup("star_empty", Color(0.45, 0.55, 0.72), Color.WHITE, sz)

	_lbl_result_title.text = "VICTORY!"
	_lbl_result_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.34))
	_lbl_result_stage.text = "E%d" % (engine.stage_number - 10) if engine.is_endless else "1-%d" % engine.stage_number
	_result_reward_pill.visible = true
	_lbl_result_reward.text = "+%d" % engine.stage_coins

	_btn_result_next.visible = true
	_btn_result_next.text = "ENDLESS" if engine.stage_number == 10 else "NEXT"
	_result_modal.visible = true
	_modal_backdrop.visible = true


func _on_stage_defeat() -> void:
	_state = STATE_RESULT
	_pointer_dragging = false
	_script_firing = false
	if _overlay_2d != null:
		_overlay_2d.active_playing = false

	_result_stars_row.visible = false
	_lbl_result_title.text = "DEFEAT"
	_lbl_result_title.add_theme_color_override("font_color", Color(1.0, 0.40, 0.46))
	_lbl_result_stage.text = "E%d" % (engine.stage_number - 10) if engine.is_endless else "1-%d" % engine.stage_number
	_result_reward_pill.visible = (engine.stage_coins > 0)
	_lbl_result_reward.text = "+%d" % engine.stage_coins
	_btn_result_next.visible = false
	_save_engine_progress()
	if account_manager != null and account_manager.is_signed_in():
		account_manager.sync_now()

	_result_modal.visible = true
	_modal_backdrop.visible = true


func _refresh_stage_select_cards() -> void:
	var max_unlocked := maxi(_unlocked_stage, engine.stage_number if engine != null else 1)
	for entry in _stage_buttons:
		var s_num: int = int(entry["stage"])
		var btn: Button = entry["btn"]
		var stars_row: HBoxContainer = entry["stars_row"]
		var star_icons: Array = entry["stars"]
		var lock_ic: VectorIcon = entry["lock"]

		var unlocked := (s_num <= max_unlocked)
		var earned := int(_stage_stars.get(s_num, 0))
		var is_cur := (engine != null and engine.stage_number == s_num)

		btn.disabled = not unlocked
		stars_row.visible = unlocked
		lock_ic.visible = not unlocked

		if unlocked:
			var bg := Color(0.14, 0.34, 0.64, 0.96) if is_cur else Color(0.08, 0.16, 0.32, 0.94)
			var bdr := Color(1.0, 0.86, 0.28, 0.95) if is_cur else Color(0.42, 0.78, 1.0, 0.74)
			btn.add_theme_stylebox_override("normal", _make_panel_style(bg, bdr, 12, 8, 4, 2))
			btn.add_theme_stylebox_override("hover", _make_panel_style(bg.lightened(0.14), bdr.lightened(0.20), 12, 8, 4, 2))
			btn.add_theme_stylebox_override("pressed", _make_panel_style(bg.darkened(0.16), bdr, 12, 8, 4, 2))
			for idx in 3:
				var sic: VectorIcon = star_icons[idx]
				if idx < earned:
					sic.setup("star", Color(1.0, 0.86, 0.24), Color(1.0, 0.99, 0.86), Vector2(16, 16))
				else:
					sic.setup("star_empty", Color(0.42, 0.54, 0.72), Color.WHITE, Vector2(16, 16))
		else:
			btn.add_theme_stylebox_override("disabled", _make_panel_style(Color(0.06, 0.09, 0.16, 0.78), Color(0.22, 0.30, 0.44, 0.45), 12, 8, 4, 1))

	_btn_stage_endless.visible = (max_unlocked > 10)


func _refresh_pause_modal() -> void:
	var in_play := (_state == STATE_PLAYING)
	_lbl_pause_title.text = "PAUSED" if in_play else "SETTINGS"
	_btn_pause_resume.visible = in_play
	_btn_pause_restart.visible = in_play
	_btn_pause_title.visible = in_play
	if _btn_pause_account != null and account_manager != null:
		_btn_pause_account.text = "ACCOUNT: %s" % account_manager.get_compact_status_text()
	_btn_pause_quality.text = "GFX: %s" % renderer.get_quality_name().to_upper()
	_btn_pause_sound.text = "SOUND: OFF" if audio_synth.muted else "SOUND: ON"
	_btn_pause_perf.text = "PERF HUD: ON" if _show_perf_pill else "PERF HUD: OFF"
	if _btn_pause_updates != null and update_checker != null:
		_btn_pause_updates.text = update_checker.get_settings_button_text()
	if _title_update_banner != null and update_checker != null:
		_title_update_banner.sync_from_checker(update_checker)


func _refresh_sound_icons() -> void:
	var muted := audio_synth != null and audio_synth.muted
	var icon_name := "sound_off" if muted else "sound_on"
	var icon_col := Color(0.76, 0.82, 0.92) if muted else Color(0.88, 0.97, 1.0)
	if _sound_icon != null:
		_sound_icon.setup(icon_name, icon_col, Color(1.0, 0.86, 0.28), Vector2(21, 21))
	if _title_sound_icon != null:
		_title_sound_icon.setup(icon_name, icon_col, Color(1.0, 0.86, 0.28), Vector2(22, 22))


# =============================================================================
# SIGNAL HANDLERS
# =============================================================================
func _on_stage_card_pressed(stage_num: int) -> void:
	_start_stage(stage_num)


func _on_quality_pressed() -> void:
	renderer.cycle_quality_preset()
	_refresh_pause_modal()


func _on_mute_pressed() -> void:
	audio_synth.toggle_mute()
	_refresh_sound_icons()
	_refresh_pause_modal()


func _on_perf_toggle_pressed() -> void:
	_show_perf_pill = not _show_perf_pill
	_refresh_pause_modal()
	_refresh_hud(false)


func _on_restart_pressed() -> void:
	_start_stage(engine.stage_number if engine != null else _selected_stage)


func _on_next_stage_pressed() -> void:
	var next_s := (engine.stage_number + 1) if engine != null else (_selected_stage + 1)
	_start_stage(next_s)


func _on_colossus_pressed() -> bool:
	if engine == null or _state != STATE_PLAYING or _is_any_modal_open():
		return false
	var prev_pop_seq_v: Variant = engine.get("pop_seq")
	var prev_pop_seq := int(prev_pop_seq_v) if prev_pop_seq_v != null else -1
	var launched := engine.launch_champion()
	if launched:
		_mark_player_acted()
		var after_pop_seq_v: Variant = engine.get("pop_seq")
		var after_pop_seq := int(after_pop_seq_v) if after_pop_seq_v != null else -1
		if after_pop_seq == prev_pop_seq:
			_spawn_styled_pop(engine.cannon_x, SwarmEngine.CANNON_Y - 56.0, "COLOSSUS!", "colossus")
		_refresh_hud(false)
	return launched


func _on_account_changed() -> void:
	if _btn_title_account != null and account_manager != null:
		_btn_title_account.refresh_from_manager(account_manager)
	_refresh_stage_select_cards()
	_refresh_pause_modal()
	_refresh_hud(false)


# =============================================================================
# GAME ACCOUNT SAVE ADAPTER (Preserves user://swarmcannon_save.json + Live Reload)
# =============================================================================
func _account_read_local() -> Dictionary:
	if engine == null:
		return {}
	var data := engine.get_save_data()
	data["unlocked_stage"] = maxi(int(data.get("unlocked_stage", 1)), _unlocked_stage)
	var stars: Dictionary = data.get("stage_stars", {})
	for k in _stage_stars.keys():
		var sk := str(k)
		stars[sk] = maxi(int(stars.get(sk, 0)), int(_stage_stars[k]))
	data["stage_stars"] = stars
	return data


func _account_write_local(data: Dictionary) -> void:
	if engine == null:
		return
	var clean := _account_sanitize(data)
	engine.apply_save_data(clean)
	_unlocked_stage = maxi(1, engine.unlocked_stage)
	_stage_stars.clear()
	for k in engine.stage_stars.keys():
		_stage_stars[int(k)] = clampi(int(engine.stage_stars[k]), 0, 3)
	engine.save_progress()
	_refresh_stage_select_cards()
	_refresh_hud(false)


func _account_sanitize(raw: Dictionary) -> Dictionary:
	var bs_out := {}
	var raw_bs: Variant = raw.get("best_scores", {})
	if raw_bs is Dictionary:
		for k in (raw_bs as Dictionary).keys():
			bs_out[str(k)] = maxi(0, int((raw_bs as Dictionary)[k]))
	var ss_out := {}
	var raw_ss: Variant = raw.get("stage_stars", {})
	if raw_ss is Dictionary:
		for k in (raw_ss as Dictionary).keys():
			ss_out[str(k)] = clampi(int((raw_ss as Dictionary)[k]), 0, 3)
	return {
		"version": 1,
		"unlocked_stage": maxi(1, int(raw.get("unlocked_stage", 1))),
		"coins": maxi(0, int(raw.get("coins", 0))),
		"best_scores": bs_out,
		"stage_stars": ss_out,
		"cannon_level": maxi(1, int(raw.get("cannon_level", 1))),
		"fire_rate_level": maxi(1, int(raw.get("fire_rate_level", 1))),
		"mob_power_level": maxi(1, int(raw.get("mob_power_level", 1))),
	}


func _account_summarize(data: Dictionary) -> Dictionary:
	var stg := maxi(1, int(data.get("unlocked_stage", 1)))
	var coins := maxi(0, int(data.get("coins", 0)))
	var total_stars := 0
	var ss: Variant = data.get("stage_stars", {})
	if ss is Dictionary:
		for v in (ss as Dictionary).values():
			total_stars += clampi(int(v), 0, 3)
	var upg := maxi(1, int(data.get("cannon_level", 1))) + maxi(1, int(data.get("fire_rate_level", 1))) + maxi(1, int(data.get("mob_power_level", 1)))
	var score := float(stg) * 1000.0 + float(total_stars) * 250.0 + float(upg) * 150.0 + float(coins)
	var stg_lbl := "E%d" % (stg - 10) if stg > 10 else "1-%d" % stg
	return {
		"level_label": "Stage %s · %d★" % [stg_lbl, total_stars],
		"currency_label": "%d Coins" % coins,
		"secondary_label": "",
		"progress_score": score,
	}


func _account_merge(local_save: Dictionary, remote_save: Dictionary) -> Dictionary:
	var l := _account_sanitize(local_save)
	var r := _account_sanitize(remote_save)
	var merged_bs: Dictionary = (l["best_scores"] as Dictionary).duplicate(true)
	for k in (r["best_scores"] as Dictionary).keys():
		merged_bs[k] = maxi(int(merged_bs.get(k, 0)), int(r["best_scores"][k]))
	var merged_ss: Dictionary = (l["stage_stars"] as Dictionary).duplicate(true)
	for k in (r["stage_stars"] as Dictionary).keys():
		merged_ss[k] = clampi(maxi(int(merged_ss.get(k, 0)), int(r["stage_stars"][k])), 0, 3)
	return {
		"version": 1,
		"unlocked_stage": maxi(int(l["unlocked_stage"]), int(r["unlocked_stage"])),
		"coins": maxi(int(l["coins"]), int(r["coins"])),
		"best_scores": merged_bs,
		"stage_stars": merged_ss,
		"cannon_level": maxi(int(l["cannon_level"]), int(r["cannon_level"])),
		"fire_rate_level": maxi(int(l["fire_rate_level"]), int(r["fire_rate_level"])),
		"mob_power_level": maxi(int(l["mob_power_level"]), int(r["mob_power_level"])),
	}


# =============================================================================
# STYLE & BUTTON HELPERS
# =============================================================================
func _center_icon_in_button(btn: Button, icon: VectorIcon) -> void:
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(icon)
	btn.add_child(cc)


func _make_icon_pill_button(btn_name: String, bg_col: Color, border_col: Color, min_sz: Vector2 = Vector2(44, 44), radius: int = 12) -> Button:
	var btn := Button.new()
	btn.name = btn_name
	btn.text = ""
	btn.custom_minimum_size = min_sz
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_stylebox_override("normal", _make_panel_style(bg_col, border_col, radius, 4, 4, 2))
	btn.add_theme_stylebox_override("hover", _make_panel_style(bg_col.lightened(0.14), border_col.lightened(0.24), radius, 4, 4, 2))
	btn.add_theme_stylebox_override("pressed", _make_panel_style(bg_col.darkened(0.16), border_col.lightened(0.32), radius, 4, 4, 2))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return btn


func _make_label(text: String, font_size: int, col: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	return lbl


func _make_touch_button(text: String, bg_col: Color, min_sz: Vector2 = Vector2(44, 46), font_sz: int = 14, radius: int = 11) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = min_sz
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", Color(0.97, 0.99, 1.0))
	btn.add_theme_stylebox_override("normal", _make_panel_style(bg_col, bg_col.lightened(0.38), radius, 8, 4, 2))
	btn.add_theme_stylebox_override("hover", _make_panel_style(bg_col.lightened(0.14), bg_col.lightened(0.46), radius, 8, 4, 2))
	btn.add_theme_stylebox_override("pressed", _make_panel_style(bg_col.darkened(0.18), bg_col.lightened(0.50), radius, 8, 4, 2))
	btn.add_theme_stylebox_override("disabled", _make_panel_style(Color(0.08, 0.11, 0.18, 0.76), Color(0.18, 0.24, 0.34, 0.42), radius, 8, 4, 1))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return btn


func _make_panel_style(bg: Color, border: Color, radius: int = 10, pad_x: int = 7, pad_y: int = 4, border_w: int = 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


func _on_update_status_changed(_snapshot: Dictionary) -> void:
	if _btn_pause_updates != null and update_checker != null:
		_btn_pause_updates.text = update_checker.get_settings_button_text()
	if _title_update_banner != null and update_checker != null:
		_title_update_banner.sync_from_checker(update_checker)


func _on_check_updates_pressed() -> void:
	if update_checker == null:
		return
	if update_checker.has_pending_update():
		update_checker.open_store_url()
	else:
		update_checker.check_for_updates(true)


func _on_update_now_pressed() -> void:
	if update_checker != null:
		update_checker.open_store_url()


func _on_update_later_pressed() -> void:
	if update_checker != null:
		update_checker.snooze_version()
