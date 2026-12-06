class_name AudioSynth
extends Node

const MIX_RATE: float = 22050.0
const MAX_VOICES: int = 16

const WAVE_SINE: int = 0
const WAVE_TRI: int = 1
const WAVE_NOISE_THUMP: int = 2
const WAVE_BRASS: int = 3

# Bright C-major pentatonic scale for ascending gate-multiplication chimes
var PENTATONIC_HZ: PackedFloat32Array = PackedFloat32Array([
	523.25, # C5
	587.33, # D5
	659.25, # E5
	783.99, # G5
	880.00, # A5
	1046.50, # C6
	1174.66, # D6
	1318.51, # E6
	1567.98, # G6
])

var muted: bool = false
var _is_headless: bool = false
var _player: AudioStreamPlayer = null
var _playback: AudioStreamGeneratorPlayback = null

# Pre-allocated voice pool (zero allocations per frame)
var _v_time: PackedFloat32Array = PackedFloat32Array()
var _v_delay: PackedFloat32Array = PackedFloat32Array()
var _v_dur: PackedFloat32Array = PackedFloat32Array()
var _v_f0: PackedFloat32Array = PackedFloat32Array()
var _v_f1: PackedFloat32Array = PackedFloat32Array()
var _v_gain: PackedFloat32Array = PackedFloat32Array()
var _v_phase: PackedFloat32Array = PackedFloat32Array()
var _v_wave: PackedInt32Array = PackedInt32Array()

var _cursor: int = 0
var _coin_combo: int = 0
var _coin_combo_timer: float = 0.0
var _gate_combo: int = 0
var _gate_combo_timer: float = 0.0
var _cannon_step: int = 0
var _noise_state: int = 2463534242


func _ready() -> void:
	_v_time.resize(MAX_VOICES)
	_v_delay.resize(MAX_VOICES)
	_v_dur.resize(MAX_VOICES)
	_v_f0.resize(MAX_VOICES)
	_v_f1.resize(MAX_VOICES)
	_v_gain.resize(MAX_VOICES)
	_v_phase.resize(MAX_VOICES)
	_v_wave.resize(MAX_VOICES)
	_v_dur.fill(0.0)
	_v_delay.fill(0.0)

	_is_headless = (DisplayServer.get_name() == "headless")
	if _is_headless:
		return

	var gen: AudioStreamGenerator = AudioStreamGenerator.new()
	gen.mix_rate = MIX_RATE
	gen.buffer_length = 0.08

	_player = AudioStreamPlayer.new()
	_player.name = "ProceduralSFX"
	_player.stream = gen
	_player.volume_db = -3.0
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback


func _exit_tree() -> void:
	_playback = null
	if _player != null:
		if _player.playing:
			_player.stop()
		_player.stream = null
		_player = null


func toggle_mute() -> bool:
	muted = not muted
	return muted


func set_muted(value: bool) -> void:
	muted = value


func is_muted() -> bool:
	return muted


func _spawn_voice(f0: float, f1: float, dur: float, gain: float, wave: int, delay_sec: float = 0.0) -> void:
	if muted or _is_headless:
		return
	var idx: int = _cursor
	_cursor = (_cursor + 1) % MAX_VOICES
	_v_time[idx] = 0.0
	_v_delay[idx] = delay_sec
	_v_dur[idx] = dur
	_v_f0[idx] = f0
	_v_f1[idx] = f1
	_v_gain[idx] = gain
	_v_phase[idx] = 0.0
	_v_wave[idx] = wave


func play_cannon() -> void:
	# Crisp rhythmic brass cannon pop with subtle 4-step cadence lift
	var step_mul: float = 1.0 + float(_cannon_step % 4) * 0.035
	_cannon_step += 1
	_spawn_voice(192.0 * step_mul, 62.0, 0.068, 0.28, WAVE_NOISE_THUMP)
	_spawn_voice(340.0 * step_mul, 145.0, 0.042, 0.12, WAVE_TRI)


func play_gate_good() -> void:
	# Ascending pentatonic multiplication chime as mobs surge through x2/x3/+10 gates
	var n_idx: int = mini(_gate_combo, PENTATONIC_HZ.size() - 1)
	var base_hz: float = PENTATONIC_HZ[n_idx]
	_gate_combo = mini(_gate_combo + 1, PENTATONIC_HZ.size() - 1)
	_gate_combo_timer = 0.55
	_spawn_voice(base_hz, base_hz * 1.25, 0.11, 0.22, WAVE_TRI)
	_spawn_voice(base_hz * 1.5, base_hz * 2.0, 0.13, 0.14, WAVE_SINE, 0.025)


func play_gate_bad() -> void:
	_gate_combo = 0
	_spawn_voice(250.0, 102.0, 0.15, 0.24, WAVE_TRI)
	_spawn_voice(165.0, 82.0, 0.14, 0.16, WAVE_NOISE_THUMP)


func play_clash() -> void:
	_spawn_voice(215.0, 92.0, 0.045, 0.12, WAVE_NOISE_THUMP)


func play_champion() -> void:
	# Heroic Colossus brass horn fanfare (G3 -> C4 -> G4 royal fifth call)
	_spawn_voice(196.00, 196.00, 0.16, 0.26, WAVE_BRASS, 0.0)
	_spawn_voice(261.63, 261.63, 0.22, 0.30, WAVE_BRASS, 0.07)
	_spawn_voice(392.00, 396.00, 0.40, 0.28, WAVE_BRASS, 0.15)
	_spawn_voice(130.81, 130.81, 0.36, 0.22, WAVE_TRI, 0.15)


func play_base_hit() -> void:
	# Punchy stone fortress smash thud
	_spawn_voice(128.0, 44.0, 0.11, 0.28, WAVE_NOISE_THUMP)
	_spawn_voice(86.0, 38.0, 0.095, 0.20, WAVE_TRI)


func play_frenzy_start() -> void:
	_spawn_voice(392.00, 523.25, 0.18, 0.26, WAVE_BRASS, 0.0)
	_spawn_voice(523.25, 783.99, 0.26, 0.26, WAVE_TRI, 0.08)
	_spawn_voice(1046.50, 1318.51, 0.34, 0.20, WAVE_SINE, 0.16)


func play_vault_coin() -> void:
	var pitch_mul: float = pow(1.045, float(mini(_coin_combo, 14)))
	_coin_combo += 1
	_coin_combo_timer = 0.65
	_spawn_voice(880.0 * pitch_mul, 1318.5 * pitch_mul, 0.09, 0.20, WAVE_SINE)


func play_shield_hit() -> void:
	_spawn_voice(320.0, 82.0, 0.24, 0.32, WAVE_TRI)
	_spawn_voice(145.0, 55.0, 0.18, 0.22, WAVE_NOISE_THUMP)


func play_victory() -> void:
	# Triumphant 4-note heroic horn fanfare (C5 -> E5 -> G5 -> C6)
	_spawn_voice(523.25, 523.25, 0.16, 0.24, WAVE_BRASS, 0.0)
	_spawn_voice(659.25, 659.25, 0.18, 0.24, WAVE_BRASS, 0.10)
	_spawn_voice(783.99, 783.99, 0.22, 0.26, WAVE_BRASS, 0.20)
	_spawn_voice(1046.50, 1046.50, 0.44, 0.28, WAVE_BRASS, 0.31)
	_spawn_voice(523.25, 523.25, 0.44, 0.18, WAVE_SINE, 0.31)


func play_defeat() -> void:
	_spawn_voice(261.63, 220.00, 0.22, 0.24, WAVE_BRASS, 0.0)
	_spawn_voice(207.65, 138.59, 0.38, 0.26, WAVE_TRI, 0.14)


func drain_engine_events(engine: SwarmEngine) -> void:
	if engine.sfx_cannon > 0:
		play_cannon()
	if engine.sfx_gate_good > 0:
		play_gate_good()
	if engine.sfx_gate_bad > 0:
		play_gate_bad()
	if engine.sfx_clash > 0:
		play_clash()
	if engine.sfx_champion > 0:
		play_champion()
	if engine.sfx_base_hit > 0:
		play_base_hit()
	if engine.sfx_frenzy_start > 0:
		play_frenzy_start()
	if engine.sfx_vault_coin > 0:
		play_vault_coin()
	if engine.sfx_shield_hit > 0:
		play_shield_hit()
	if engine.sfx_victory > 0:
		play_victory()
	if engine.sfx_defeat > 0:
		play_defeat()
	engine.reset_audio_events()


func _process(delta: float) -> void:
	if _coin_combo_timer > 0.0:
		_coin_combo_timer -= delta
		if _coin_combo_timer <= 0.0:
			_coin_combo = 0
	if _gate_combo_timer > 0.0:
		_gate_combo_timer -= delta
		if _gate_combo_timer <= 0.0:
			_gate_combo = 0

	if _is_headless or _playback == null:
		return
	var frames: int = _playback.get_frames_available()
	if frames <= 0:
		return

	var dt: float = 1.0 / MIX_RATE
	var l_time: PackedFloat32Array = _v_time
	var l_delay: PackedFloat32Array = _v_delay
	var l_dur: PackedFloat32Array = _v_dur
	var l_f0: PackedFloat32Array = _v_f0
	var l_f1: PackedFloat32Array = _v_f1
	var l_gain: PackedFloat32Array = _v_gain
	var l_phase: PackedFloat32Array = _v_phase
	var l_wave: PackedInt32Array = _v_wave

	# Limit per-frame push to avoid main-thread stalls on low-end CPUs
	frames = mini(frames, 1024)
	for _f in range(frames):
		var mix: float = 0.0
		if not muted:
			for i in range(MAX_VOICES):
				var dur: float = l_dur[i]
				if dur <= 0.0:
					continue
				var del: float = l_delay[i]
				if del > 0.0:
					l_delay[i] = del - dt
					continue
				var t: float = l_time[i]
				if t >= dur:
					l_dur[i] = 0.0
					continue
				var frac: float = t / dur
				var attack: float = minf(1.0, frac * 14.0)
				var decay: float = (1.0 - frac) * (1.0 - frac)
				var env: float = attack * decay
				var freq: float = lerpf(l_f0[i], l_f1[i], frac)
				var ph: float = l_phase[i] + freq * dt
				if ph >= 1.0:
					ph -= floorf(ph)
				l_phase[i] = ph
				l_time[i] = t + dt

				var w: int = l_wave[i]
				var smp: float
				if w == WAVE_SINE:
					smp = sin(ph * TAU)
				elif w == WAVE_TRI:
					smp = 1.0 - 4.0 * absf(ph - 0.5)
				elif w == WAVE_BRASS:
					# Warm harmonic brass horn (fundamental + 2nd & 3rd partials)
					var a: float = ph * TAU
					smp = sin(a) * 0.62 + sin(a * 2.0) * 0.28 + sin(a * 3.0) * 0.14
				else:
					# Punchy sine thump + brief white-noise click
					_noise_state = (_noise_state * 1664525 + 1013904223) & 0x7fffffff
					var n_val: float = (float(_noise_state) / 1073741824.0) - 1.0
					var click: float = (1.0 - minf(1.0, frac * 4.5)) * 0.35
					smp = sin(ph * TAU) * 0.8 + n_val * click
				mix += smp * env * l_gain[i]

		# Soft clip
		if mix > 0.95:
			mix = 0.95
		elif mix < -0.95:
			mix = -0.95
		_playback.push_frame(Vector2(mix, mix))
