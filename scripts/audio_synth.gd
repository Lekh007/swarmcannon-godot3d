class_name AudioSynth
extends Node

const MIX_RATE: float = 22050.0
const MAX_VOICES: int = 12

const WAVE_SINE: int = 0
const WAVE_TRI: int = 1
const WAVE_NOISE_THUMP: int = 2

var muted: bool = false
var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback

# Pre-allocated voice pool (zero allocations per frame)
var _v_time: PackedFloat32Array = PackedFloat32Array()
var _v_dur: PackedFloat32Array = PackedFloat32Array()
var _v_f0: PackedFloat32Array = PackedFloat32Array()
var _v_f1: PackedFloat32Array = PackedFloat32Array()
var _v_gain: PackedFloat32Array = PackedFloat32Array()
var _v_phase: PackedFloat32Array = PackedFloat32Array()
var _v_wave: PackedInt32Array = PackedInt32Array()
var _cursor: int = 0
var _coin_combo: int = 0
var _coin_combo_timer: float = 0.0
var _noise_state: int = 2463534242


func _ready() -> void:
	_v_time.resize(MAX_VOICES)
	_v_dur.resize(MAX_VOICES)
	_v_f0.resize(MAX_VOICES)
	_v_f1.resize(MAX_VOICES)
	_v_gain.resize(MAX_VOICES)
	_v_phase.resize(MAX_VOICES)
	_v_wave.resize(MAX_VOICES)
	for i in range(MAX_VOICES):
		_v_dur[i] = 0.0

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


func toggle_mute() -> bool:
	muted = not muted
	return muted


func _spawn_voice(f0: float, f1: float, dur: float, gain: float, wave: int) -> void:
	if muted:
		return
	var idx: int = _cursor
	_cursor = (_cursor + 1) % MAX_VOICES
	_v_time[idx] = 0.0
	_v_dur[idx] = dur
	_v_f0[idx] = f0
	_v_f1[idx] = f1
	_v_gain[idx] = gain
	_v_phase[idx] = 0.0
	_v_wave[idx] = wave


func play_cannon() -> void:
	_spawn_voice(175.0, 58.0, 0.075, 0.30, WAVE_NOISE_THUMP)


func play_gate_good() -> void:
	_spawn_voice(523.25, 783.99, 0.11, 0.22, WAVE_TRI)
	_spawn_voice(659.25, 1046.5, 0.13, 0.16, WAVE_SINE)


func play_gate_bad() -> void:
	_spawn_voice(260.0, 110.0, 0.14, 0.24, WAVE_TRI)


func play_clash() -> void:
	_spawn_voice(220.0, 95.0, 0.045, 0.12, WAVE_NOISE_THUMP)


func play_champion() -> void:
	_spawn_voice(130.81, 196.0, 0.34, 0.36, WAVE_TRI)
	_spawn_voice(261.63, 392.0, 0.38, 0.24, WAVE_SINE)


func play_base_hit() -> void:
	_spawn_voice(140.0, 62.0, 0.09, 0.22, WAVE_NOISE_THUMP)


func play_frenzy_start() -> void:
	_spawn_voice(440.0, 880.0, 0.26, 0.28, WAVE_TRI)
	_spawn_voice(554.37, 1108.73, 0.32, 0.22, WAVE_SINE)


func play_vault_coin() -> void:
	var pitch_mul: float = pow(1.045, float(mini(_coin_combo, 14)))
	_coin_combo += 1
	_coin_combo_timer = 0.65
	_spawn_voice(880.0 * pitch_mul, 1318.5 * pitch_mul, 0.095, 0.20, WAVE_SINE)


func play_shield_hit() -> void:
	_spawn_voice(320.0, 85.0, 0.24, 0.32, WAVE_TRI)


func play_victory() -> void:
	_spawn_voice(523.25, 523.25, 0.18, 0.24, WAVE_TRI)
	_spawn_voice(659.25, 783.99, 0.30, 0.24, WAVE_SINE)
	_spawn_voice(1046.5, 1046.5, 0.42, 0.20, WAVE_SINE)


func play_defeat() -> void:
	_spawn_voice(246.94, 146.83, 0.38, 0.28, WAVE_TRI)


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

	if _playback == null:
		return
	var frames: int = _playback.get_frames_available()
	if frames <= 0:
		return
	var dt: float = 1.0 / MIX_RATE
	var l_time: PackedFloat32Array = _v_time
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
				var t: float = l_time[i]
				if t >= dur:
					l_dur[i] = 0.0
					continue
				var frac: float = t / dur
				var env: float = (1.0 - frac) * (1.0 - frac)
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
