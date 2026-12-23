class_name SynthAudio
extends Node

## Procedural sci-fi synthesizer audio engine.
## Generates crisp 16-bit mono PCM AudioStreamWAV clips in memory with zero
## external asset files. Automatically skips AudioStreamPlayer.play() when
## running under the headless display server so tests run cleanly.

const SAMPLE_RATE: int = 22050
const POOL_SIZE: int = 8

const SOUND_IDS: Array[String] = [
	"mine_ping",
	"reaction_complete",
	"build_deploy",
	"upgrade_buy",
	"hub_ignite",
	"planet_awaken",
	"surge_activate",
	"ui_click",
	"ui_error"
]

var muted: bool = false
var is_headless: bool = false

var _clips: Dictionary = {}  # { sound_id: AudioStreamWAV }
var _pool: Array[AudioStreamPlayer] = []
var _next_player_idx: int = 0

func _ready() -> void:
	is_headless = DisplayServer.get_name().to_lower().contains("headless")
	_build_pool()
	synthesize_all()

func _build_pool() -> void:
	_pool.clear()
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.name = "SynthVoice_%d" % i
		player.volume_db = -6.0
		add_child(player)
		_pool.append(player)

func synthesize_all() -> void:
	_clips["mine_ping"] = _synth_chirp(520.0, 980.0, 0.11, 0.45, "sine")
	_clips["reaction_complete"] = _synth_arpeggio([440.0, 554.37, 659.25], 0.09, 0.42)
	_clips["build_deploy"] = _synth_chirp(140.0, 320.0, 0.22, 0.55, "triangle")
	_clips["upgrade_buy"] = _synth_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.06, 0.38)
	_clips["hub_ignite"] = _synth_chord_swell([110.0, 220.0, 329.63, 440.0], 0.65, 0.5)
	_clips["planet_awaken"] = _synth_chord_swell([130.81, 196.0, 261.63, 329.63, 523.25], 1.1, 0.55)
	_clips["surge_activate"] = _synth_chirp(180.0, 1240.0, 0.48, 0.5, "triangle")
	_clips["ui_click"] = _synth_chirp(760.0, 620.0, 0.04, 0.28, "sine")
	_clips["ui_error"] = _synth_chirp(240.0, 140.0, 0.16, 0.38, "noise_mix")

func set_muted(value: bool) -> void:
	muted = value

func get_clip(sound_id: String) -> AudioStreamWAV:
	return _clips.get(sound_id, null)

func play(sound_id: String, pitch_scale: float = 1.0) -> bool:
	if not _clips.has(sound_id):
		return false
	if muted or is_headless or _pool.is_empty():
		return true
	var player: AudioStreamPlayer = _pool[_next_player_idx]
	_next_player_idx = (_next_player_idx + 1) % _pool.size()
	player.stream = _clips[sound_id]
	player.pitch_scale = clamp(pitch_scale, 0.5, 2.0)
	player.play()
	return true

# --- PCM SYNTHESIS HELPERS ---

static func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		var clamped: float = clamp(samples[i], -1.0, 1.0)
		var pcm: int = int(round(clamped * 32767.0))
		bytes.encode_s16(i * 2, pcm)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	return wav

static func _sample_wave(phase: float, wave_type: String) -> float:
	match wave_type:
		"triangle":
			return 2.0 * absf(2.0 * fmod(phase, 1.0) - 1.0) - 1.0
		"noise_mix":
			var sq: float = 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
			var buzz: float = sin(phase * TAU * 3.17)
			return sq * 0.6 + buzz * 0.4
		_:
			return sin(phase * TAU)

static func _synth_chirp(f0: float, f1: float, duration: float, gain: float, wave_type: String) -> AudioStreamWAV:
	var count: int = max(1, int(duration * SAMPLE_RATE))
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i in count:
		var t: float = float(i) / float(count)
		var freq: float = lerp(f0, f1, t)
		phase += freq / float(SAMPLE_RATE)
		var env: float = min(1.0, t * 18.0) * pow(1.0 - t, 1.6)
		samples[i] = _sample_wave(phase, wave_type) * env * gain
	return _make_wav(samples)

static func _synth_arpeggio(freqs: Array, note_dur: float, gain: float) -> AudioStreamWAV:
	var per_note: int = max(1, int(note_dur * SAMPLE_RATE))
	var total: int = per_note * freqs.size()
	var samples := PackedFloat32Array()
	samples.resize(total)
	var phase: float = 0.0
	for n_idx in freqs.size():
		var freq: float = float(freqs[n_idx])
		for j in per_note:
			var t: float = float(j) / float(per_note)
			phase += freq / float(SAMPLE_RATE)
			var env: float = min(1.0, t * 22.0) * pow(1.0 - t, 1.4)
			samples[n_idx * per_note + j] = sin(phase * TAU) * env * gain
	return _make_wav(samples)

static func _synth_chord_swell(freqs: Array, duration: float, gain: float) -> AudioStreamWAV:
	var count: int = max(1, int(duration * SAMPLE_RATE))
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phases := PackedFloat32Array()
	phases.resize(freqs.size())
	var inv_n: float = 1.0 / max(1.0, float(freqs.size()))
	for i in count:
		var t: float = float(i) / float(count)
		var env: float = sin(t * PI) * pow(1.0 - t * 0.4, 1.2)
		var sum: float = 0.0
		for f_idx in freqs.size():
			phases[f_idx] += float(freqs[f_idx]) / float(SAMPLE_RATE)
			sum += sin(phases[f_idx] * TAU)
		samples[i] = sum * inv_n * env * gain
	return _make_wav(samples)
