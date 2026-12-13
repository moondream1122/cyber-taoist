extends Node
## Autoload：AudioManager — 純程式合成 8-bit 音效（無任何外部音檔）。
##
## 技術：在 `_ready()` 以數學波形（方波／鋸齒／三角／白噪音）＋頻率滑音＋衰減包絡，
## 在記憶體中預先生成一批 `AudioStreamWAV`（16-bit / 22050 Hz / 單聲道），
## 再用 `AudioStreamPlayer` 物件池支援高射速重疊播放。
##
## 對外 API：
##   - `play_sfx(name, pitch_scale = 1.0, volume_db = 0.0)`
##   - `set_master_volume(0.0 ~ 1.0)`／`get_master_volume()`
##   - `set_muted(bool)`／`is_muted()`（Phase 10 設定系統；Master bus 靜音）
##   - `has_sfx(name) -> bool`
##
## Phase 10：`_ready()` 最後會呼叫 `SettingsManager.ensure_loaded()` ＋ `apply_all()`，
## 讓任何場景啟動時都自動套用 `user://settings.cfg` 的音量／靜音／顯示設定。

const SAMPLE_RATE: int = 22050
const POOL_SIZE: int = 16

enum Wave { SQUARE, SAW, TRIANGLE, NOISE }

var master_volume: float = 0.8
## 是否靜音（與音量各自獨立；靜音優先於音量）。
var muted: bool = false

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _next_player: int = 0

func _ready() -> void:
	_build_all()
	_build_pool()
	set_master_volume(master_volume)
	# Phase 10：啟動即套用已儲存的系統設定（音量／靜音／視窗模式／VSync）。
	SettingsManager.ensure_loaded()
	SettingsManager.apply_all()

# ---------------------------------------------------------------------------
# 播放
# ---------------------------------------------------------------------------
func play_sfx(name: String, pitch_scale: float = 1.0, volume_db: float = 0.0) -> void:
	var stream: AudioStreamWAV = _streams.get(name) as AudioStreamWAV
	if stream == null or _pool.is_empty():
		return
	var player: AudioStreamPlayer = _pool[_next_player]
	_next_player = (_next_player + 1) % _pool.size()
	player.stream = stream
	player.pitch_scale = clampf(pitch_scale, 0.2, 4.0)
	player.volume_db = volume_db
	player.play()

func has_sfx(name: String) -> bool:
	return _streams.has(name)

func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	var bus: int = AudioServer.get_bus_index("Master")
	if bus < 0:
		return
	AudioServer.set_bus_mute(bus, muted or master_volume <= 0.005)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(master_volume, 0.005)))

func get_master_volume() -> float:
	return master_volume

## 設定靜音（Master bus 立即生效；解除靜音時恢復目前音量）。
func set_muted(value: bool) -> void:
	muted = value
	var bus: int = AudioServer.get_bus_index("Master")
	if bus < 0:
		return
	AudioServer.set_bus_mute(bus, muted or master_volume <= 0.005)

func is_muted() -> bool:
	return muted

# ---------------------------------------------------------------------------
# 播放池
# ---------------------------------------------------------------------------
func _build_pool() -> void:
	for i: int in range(POOL_SIZE):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "Sfx%d" % i
		player.bus = "Master"
		add_child(player)
		_pool.append(player)

# ---------------------------------------------------------------------------
# 音效配方（全部為程式合成）
# ---------------------------------------------------------------------------
func _build_all() -> void:
	# 武器
	_streams["shot"] = _tone(0.07, 900.0, 1600.0, Wave.SQUARE, 0.30, 2.2, 0.0)
	_streams["shotgun"] = _tone(0.16, 420.0, 110.0, Wave.SAW, 0.42, 1.6, 0.45)
	_streams["laser"] = _tone(0.26, 1500.0, 280.0, Wave.SAW, 0.34, 1.4, 0.20)
	_streams["flame"] = _tone(0.09, 260.0, 180.0, Wave.NOISE, 0.18, 1.5, 1.0)
	_streams["slash"] = _tone(0.12, 2400.0, 900.0, Wave.TRIANGLE, 0.30, 1.8, 0.05)
	_streams["reflect"] = _tone(0.14, 1800.0, 2800.0, Wave.SQUARE, 0.28, 1.2, 0.0)
	_streams["hit"] = _tone(0.07, 520.0, 240.0, Wave.SQUARE, 0.22, 1.8, 0.25)

	# 技能與結印
	_streams["dash"] = _tone(0.20, 300.0, 1400.0, Wave.SQUARE, 0.30, 1.0, 0.10)
	_streams["resonance"] = _chord(0.55, [98.0, 147.0, 196.0], Wave.SAW, 0.40, 1.3, 0.18)

	# 玩家回饋
	_streams["hurt"] = _tone(0.18, 240.0, 80.0, Wave.SQUARE, 0.38, 1.2, 0.15)
	_streams["shield_break"] = _chord(0.30, [220.0, 330.0], Wave.TRIANGLE, 0.32, 1.5, 0.30)
	_streams["coin"] = _sequence([[0.05, 1320.0, Wave.SQUARE], [0.08, 1760.0, Wave.SQUARE]], 0.26)
	_streams["orb"] = _tone(0.12, 700.0, 1400.0, Wave.TRIANGLE, 0.26, 1.4, 0.0)
	_streams["chest"] = _tone(0.22, 660.0, 1320.0, Wave.SQUARE, 0.30, 1.2, 0.0)
	_streams["buy"] = _sequence([[0.06, 1046.0, Wave.TRIANGLE], [0.10, 1568.0, Wave.TRIANGLE]], 0.28)

	# 機關與敵人
	_streams["explosion"] = _tone(0.5, 240.0, 50.0, Wave.NOISE, 0.55, 1.8, 0.85)
	_streams["enemy_down"] = _tone(0.16, 400.0, 120.0, Wave.SAW, 0.26, 1.5, 0.2)

	# Boss
	_streams["boss_roar"] = _chord(0.8, [82.0, 55.0], Wave.SAW, 0.5, 1.2, 0.35)
	_streams["boss_hit"] = _tone(0.08, 420.0, 180.0, Wave.SQUARE, 0.20, 1.6, 0.30)
	_streams["boss_defeat"] = _chord(1.1, [120.0, 80.0, 60.0], Wave.SAW, 0.55, 1.5, 0.45)
	_streams["laser_warn"] = _tone(0.1, 1500.0, 1500.0, Wave.SQUARE, 0.22, 0.6, 0.0)

	# Phase 8：電子符陣、擦彈與起卦
	_streams["array_pin"] = _tone(0.09, 1100.0, 1760.0, Wave.TRIANGLE, 0.28, 1.8, 0.05)
	_streams["array_detonate"] = _chord(0.48, [130.8, 196.0, 261.6, 392.0], Wave.SAW, 0.42, 1.35, 0.22)
	_streams["graze"] = _tone(0.055, 1900.0, 2600.0, Wave.TRIANGLE, 0.22, 2.2, 0.0)
	_streams["hexagram"] = _sequence([[0.06, 523.25, Wave.TRIANGLE], [0.06, 659.25, Wave.TRIANGLE], [0.12, 1046.5, Wave.SQUARE]], 0.30)

	# Phase 11：賽博煉器（部件鍛造／重鑄／神威施放）
	_streams["forge_upgrade"] = _sequence([
		[0.045, 880.0, Wave.TRIANGLE],
		[0.045, 1320.0, Wave.TRIANGLE],
		[0.10, 1760.0, Wave.SQUARE],
	], 0.30)
	_streams["forge_reforge"] = _tone(0.22, 1500.0, 320.0, Wave.NOISE, 0.26, 1.3, 0.85)
	_streams["divine_cast"] = _chord(0.72, [65.4, 98.0, 130.8], Wave.SAW, 0.45, 1.2, 0.15)

# ---------------------------------------------------------------------------
# 波形合成
# ---------------------------------------------------------------------------
## 單音：頻率由 f0 線性滑到 f1，包絡為 (1-p)^decay，可混入白噪音。
func _tone(duration: float, f0: float, f1: float, wave: int, gain: float,
		decay: float, noise_mix: float) -> AudioStreamWAV:
	var count: int = maxi(int(duration * float(SAMPLE_RATE)), 2)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var phase: float = 0.0

	for i: int in range(count):
		var p: float = float(i) / float(count - 1)
		var freq: float = lerpf(f0, f1, p)
		phase = fmod(phase + freq / float(SAMPLE_RATE), 1.0)
		var sample: float = _wave_value(wave, phase)
		if noise_mix > 0.0:
			sample = lerpf(sample, randf_range(-1.0, 1.0), noise_mix)
		var env: float = pow(maxf(1.0 - p, 0.0), decay)
		bytes.encode_s16(i * 2, _to_i16(sample * env * gain))

	return _to_stream(bytes)

## 和弦／多層：多個頻率同時發聲，適合雷鳴與失敗音。
func _chord(duration: float, freqs: Array, wave: int, gain: float,
		decay: float, noise_mix: float) -> AudioStreamWAV:
	var count: int = maxi(int(duration * float(SAMPLE_RATE)), 2)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var phases: Array[float] = []
	for i: int in range(freqs.size()):
		phases.append(0.0)

	for i: int in range(count):
		var p: float = float(i) / float(count - 1)
		var sample: float = 0.0
		for f: int in range(freqs.size()):
			var freq: float = float(freqs[f])
			phases[f] = fmod(phases[f] + freq / float(SAMPLE_RATE), 1.0)
			sample += _wave_value(wave, phases[f])
		sample /= float(maxi(freqs.size(), 1))
		if noise_mix > 0.0:
			sample = lerpf(sample, randf_range(-1.0, 1.0), noise_mix)
		var env: float = pow(maxf(1.0 - p, 0.0), decay)
		bytes.encode_s16(i * 2, _to_i16(sample * env * gain))

	return _to_stream(bytes)

## 連續音符（如銅錢的「叮咚」）：notes = [[duration, freq, wave], ...]
func _sequence(notes: Array, gain: float) -> AudioStreamWAV:
	var total: int = 0
	for note: Array in notes:
		total += maxi(int(float(note[0]) * float(SAMPLE_RATE)), 2)

	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(total * 2)
	var offset: int = 0

	for note: Array in notes:
		var count: int = maxi(int(float(note[0]) * float(SAMPLE_RATE)), 2)
		var wave: int = int(note[2])
		var freq: float = float(note[1])
		var phase: float = 0.0
		for i: int in range(count):
			var p: float = float(i) / float(count - 1)
			phase = fmod(phase + freq / float(SAMPLE_RATE), 1.0)
			var env: float = pow(maxf(1.0 - p, 0.0), 1.6)
			bytes.encode_s16((offset + i) * 2, _to_i16(_wave_value(wave, phase) * env * gain))
		offset += count

	return _to_stream(bytes)

func _wave_value(wave: int, phase: float) -> float:
	match wave:
		Wave.SQUARE:
			return 1.0 if phase < 0.5 else -1.0
		Wave.SAW:
			return 2.0 * phase - 1.0
		Wave.TRIANGLE:
			return 1.0 - 4.0 * absf(phase - 0.5)
		_:
			return randf_range(-1.0, 1.0)

func _to_i16(value: float) -> int:
	return int(clampf(value, -1.0, 1.0) * 32767.0)

func _to_stream(bytes: PackedByteArray) -> AudioStreamWAV:
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = bytes
	return stream
