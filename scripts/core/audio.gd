extends Node
## 程序合成的音效与八音盒背景音乐（自动加载为 Sfx）。零音频素材依赖。

const SFX_RATE := 22050
const MUSIC_RATE := 16000

var _sfx: Dictionary = {}
var _music: Dictionary = {}
var _players: Array = []
var _music_player: AudioStreamPlayer
var _want_track := ""
var _thread: Thread
var _mutex := Mutex.new()
var _pending: Dictionary = {}

## 曲目：和弦根音（MIDI）+ 速度 + 音色明暗
const TRACKS := {
	"day":    {"chords": [[60, 64, 67], [57, 60, 64], [53, 57, 60], [55, 59, 62]], "bpm": 84.0, "mel": [72, 74, 76, 79, 81]},
	"night":  {"chords": [[57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62]], "bpm": 66.0, "mel": [69, 72, 74, 76, 79]},
	"ending": {"chords": [[53, 57, 60], [48, 52, 55], [50, 53, 57], [46, 50, 53]], "bpm": 56.0, "mel": [65, 67, 69, 72, 74]},
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music_player = AudioStreamPlayer.new()
	add_child(_music_player)
	_build_sfx()
	if DisplayServer.get_name() != "headless":
		_thread = Thread.new()
		_thread.start(_build_music_thread)


func _exit_tree() -> void:
	if _thread and _thread.is_started():
		_thread.wait_to_finish()


func _process(_delta: float) -> void:
	_mutex.lock()
	var ready := _pending.duplicate()
	_pending.clear()
	_mutex.unlock()
	for k in ready.keys():
		_music[k] = ready[k]
		if k == _want_track and not _music_player.playing:
			_start_track(k)
	_music_player.volume_db = linear_to_db(maxf(0.001, float(G.settings["music"]) * 0.55))


# ------------------------------------------------------------------ 公共接口
func play(id: String, pitch: float = 1.0) -> void:
	if not _sfx.has(id):
		return
	var vol := float(G.settings["sfx"])
	if vol <= 0.01:
		return
	for p in _players:
		if not p.playing:
			p.stream = _sfx[id]
			p.pitch_scale = pitch
			p.volume_db = linear_to_db(vol * 0.7)
			p.play()
			return


## 叫声随年龄变低沉
func bark(stage_idx: int) -> void:
	var pitch: float = [1.45, 1.25, 1.0, 0.95, 0.88, 0.82][clampi(stage_idx, 0, 5)]
	play("bark", pitch * randf_range(0.95, 1.05))


func music(track: String) -> void:
	if _want_track == track:
		return
	_want_track = track
	if _music.has(track):
		_start_track(track)
	else:
		_music_player.stop()


func _start_track(track: String) -> void:
	_music_player.stream = _music[track]
	_music_player.play()


# ------------------------------------------------------------------ 合成
func _build_sfx() -> void:
	_sfx["click"] = _to_wav(_tone([880.0], 0.05, 0.002, 30.0, 0.35), SFX_RATE, false)
	_sfx["pop"] = _to_wav(_sweep(500.0, 1200.0, 0.08, 0.45), SFX_RATE, false)
	_sfx["coin"] = _to_wav(_seq([[1318.5, 0.07], [1760.0, 0.16]], 0.35), SFX_RATE, false)
	_sfx["good"] = _to_wav(_seq([[784.0, 0.08], [988.0, 0.08], [1175.0, 0.2]], 0.35), SFX_RATE, false)
	_sfx["bad"] = _to_wav(_seq([[330.0, 0.12], [262.0, 0.22]], 0.3), SFX_RATE, false)
	_sfx["page"] = _to_wav(_noise(0.12, 0.18, 2500.0), SFX_RATE, false)
	_sfx["chime"] = _to_wav(_tone([1046.5, 1568.0, 2093.0], 1.2, 0.005, 3.0, 0.3), SFX_RATE, false)
	_sfx["bark"] = _to_wav(_bark(), SFX_RATE, false)
	_sfx["whine"] = _to_wav(_sweep(900.0, 600.0, 0.45, 0.25), SFX_RATE, false)
	_sfx["heart"] = _to_wav(_seq([[1046.5, 0.06], [1318.5, 0.12]], 0.22), SFX_RATE, false)
	_sfx["camera"] = _to_wav(_noise(0.09, 0.45, 6000.0), SFX_RATE, false)
	_sfx["splash"] = _to_wav(_noise(0.25, 0.3, 1800.0), SFX_RATE, false)


func _tone(freqs: Array, dur: float, attack: float, decay: float, amp: float) -> PackedFloat32Array:
	var n := int(dur * SFX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / SFX_RATE
		var env := minf(1.0, t / maxf(attack, 0.0001)) * exp(-t * decay)
		var v := 0.0
		for f in freqs:
			v += sin(TAU * float(f) * t)
		out[i] = v / float(freqs.size()) * env * amp
	return out


func _sweep(f0: float, f1: float, dur: float, amp: float) -> PackedFloat32Array:
	var n := int(dur * SFX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var k := float(i) / float(n)
		ph += TAU * lerpf(f0, f1, k) / SFX_RATE
		out[i] = sin(ph) * sin(PI * k) * amp
	return out


func _seq(notes: Array, amp: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for nd in notes:
		out.append_array(_tone([float(nd[0]), float(nd[0]) * 2.0], float(nd[1]) + 0.05, 0.003, 10.0, amp))
	return out


func _noise(dur: float, amp: float, cutoff: float) -> PackedFloat32Array:
	var n := int(dur * SFX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var a := clampf(cutoff / SFX_RATE * TAU, 0.0, 1.0)
	var y := 0.0
	for i in n:
		y += a * (randf_range(-1.0, 1.0) - y)
		var k := float(i) / float(n)
		out[i] = y * amp * 3.0 * (1.0 - k)
	return out


func _bark() -> PackedFloat32Array:
	var n := int(0.18 * SFX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var k := float(i) / float(n)
		var f := lerpf(520.0, 360.0, k) + 60.0 * sin(k * 18.0)
		ph += TAU * f / SFX_RATE
		var env := minf(1.0, k * 25.0) * pow(1.0 - k, 1.6)
		var v := sin(ph) * 0.6 + sin(ph * 2.0) * 0.25 + sin(ph * 3.0) * 0.1 + randf_range(-0.12, 0.12)
		out[i] = v * env * 0.5
	return out


func _build_music_thread() -> void:
	for k in ["day", "night", "ending"]:
		var data := _to_wav(_compose(TRACKS[k], k.hash()), MUSIC_RATE, true)
		_mutex.lock()
		_pending[k] = data
		_mutex.unlock()


## 八音盒：分解和弦 + 五声音阶旋律，8 小节循环
func _compose(tr: Dictionary, seed_v: int) -> PackedFloat32Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var beat := 60.0 / float(tr["bpm"])
	var bars := 8
	var total := int(beat * 4.0 * bars * MUSIC_RATE)
	var out := PackedFloat32Array()
	out.resize(total)
	var chords: Array = tr["chords"]
	var mel: Array = tr["mel"]
	for b in bars:
		var ch: Array = chords[b % chords.size()]
		var bar_t := b * 4.0 * beat
		# 低音
		_add_note(out, bar_t, int(ch[0]) - 12, 2.4, 0.16)
		# 分解和弦（八分音符）
		var pat := [0, 1, 2, 1, 0, 1, 2, 1]
		for i in 8:
			_add_note(out, bar_t + i * beat * 0.5, int(ch[pat[i]]), 1.0, 0.09)
		# 旋律
		var last := 2
		for q in 4:
			if r.randf() < 0.3 and q != 0:
				continue
			last = clampi(last + r.randi_range(-2, 2), 0, mel.size() - 1)
			_add_note(out, bar_t + q * beat, int(mel[last]), 1.4, 0.13)
	# 头尾淡入淡出，避免循环时爆音
	var fade := int(0.05 * MUSIC_RATE)
	for i in fade:
		var k := float(i) / float(fade)
		out[i] *= k
		out[total - 1 - i] *= k
	return out


func _add_note(buf: PackedFloat32Array, t0: float, midi: int, dur: float, amp: float) -> void:
	var f := 440.0 * pow(2.0, (midi - 69) / 12.0)
	var start := int(t0 * MUSIC_RATE)
	var n := int(dur * MUSIC_RATE)
	var w := TAU * f / MUSIC_RATE
	for i in n:
		var idx := start + i
		if idx >= buf.size():
			idx -= buf.size()
		var t := float(i) / MUSIC_RATE
		var env := exp(-t * 3.2) * minf(1.0, t * 300.0)
		buf[idx] += (sin(w * i) + 0.3 * sin(w * 2.0 * i) + 0.08 * sin(w * 3.0 * i)) * env * amp


func _to_wav(samples: PackedFloat32Array, rate: int, loop: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w
