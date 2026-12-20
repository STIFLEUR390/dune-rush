class_name GameAudio
extends Node
## Audio procédural Godot : bus Master / Music / SFX, musiques bouclées, moteur
## dont le pitch suit la vitesse, SFX générés (aucun asset externe, aucune licence).

const SR := 22050

var music_player: AudioStreamPlayer
var engine_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var sfx_streams: Dictionary = {}
var music_title: AudioStreamWAV
var music_race: AudioStreamWAV
var engine_stream: AudioStreamWAV
var _sfx_index := 0
var _current_scene := "none"
var settings: Dictionary = {"music_volume": 0.6, "sfx_volume": 0.8, "muted": false}


func _ready() -> void:
	_ensure_bus("Music")
	_ensure_bus("SFX")
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Music"
	add_child(music_player)
	engine_player = AudioStreamPlayer.new()
	engine_player.bus = "SFX"
	add_child(engine_player)
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		sfx_players.append(p)
	_build_streams()


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")


func _to_pcm(samples: PackedFloat32Array) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = clampi(int(round(clampf(samples[i], -1.0, 1.0) * 32767.0)), -32768, 32767)
		bytes.encode_s16(i * 2, v)
	return bytes


func _make_stream(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = SR
	s.stereo = false
	s.data = _to_pcm(samples)
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = samples.size()
	return s


func _tone(freq: float, dur: float, vol: float, wave: String = "sine", slide_to: float = -1.0, decay: bool = true) -> AudioStreamWAV:
	var n := int(dur * SR)
	var arr := PackedFloat32Array()
	arr.resize(n)
	for i in range(n):
		var t := float(i) / float(SR)
		var f := freq if slide_to <= 0.0 else lerpf(freq, slide_to, float(i) / float(max(1, n - 1)))
		var ph := fmod(t * f, 1.0)
		var v := 0.0
		match wave:
			"square":
				v = 1.0 if ph < 0.5 else -1.0
			"saw":
				v = 2.0 * ph - 1.0
			"triangle":
				v = 4.0 * absf(ph - 0.5) - 1.0
			_:
				v = sin(TAU * ph)
		var env := 1.0
		if decay:
			env = pow(1.0 - float(i) / float(n), 1.6)
		else:
			env = minf(1.0, float(i) / 400.0) * minf(1.0, float(n - i) / 400.0)
		arr[i] = v * vol * env
	return _make_stream(arr, false)


func _music(notes: Array, step_dur: float, vol: float, bass: Array) -> AudioStreamWAV:
	var step_samples := int(step_dur * SR)
	var total := step_samples * notes.size()
	var arr := PackedFloat32Array()
	arr.resize(total)
	for s in range(notes.size()):
		var f: float = float(notes[s])
		var bf: float = float(bass[s % bass.size()])
		for i in range(step_samples):
			var t := float(i) / float(SR)
			var ph := fmod(t * f, 1.0)
			var v := (4.0 * absf(ph - 0.5) - 1.0) * 0.22
			if s % 2 == 0:
				var ph2 := fmod(t * bf, 1.0)
				v += sin(TAU * ph2) * 0.22
			var env := 1.0 - 0.35 * float(i) / float(step_samples)
			arr[s * step_samples + i] = v * env * vol
	return _make_stream(arr, true)


func _build_streams() -> void:
	sfx_streams = {
		"click": _tone(660.0, 0.05, 0.25, "square"),
		"count": _tone(440.0, 0.14, 0.3, "square"),
		"go": _tone(880.0, 0.4, 0.32, "square"),
		"coin": _tone(1320.0, 0.12, 0.25, "square", 1760.0),
		"item_box": _tone(660.0, 0.16, 0.3, "triangle", 990.0),
		"item_use": _tone(520.0, 0.08, 0.25, "square"),
		"turbo": _tone(180.0, 0.45, 0.32, "saw", 620.0),
		"turbo_start": _tone(220.0, 0.35, 0.3, "saw", 820.0),
		"stall": _tone(130.0, 0.3, 0.28, "saw", 70.0),
		"drift1": _tone(1500.0, 0.08, 0.16, "triangle"),
		"drift2": _tone(2200.0, 0.1, 0.18, "triangle"),
		"drift3": _tone(2900.0, 0.14, 0.2, "triangle"),
		"miniturbo": _tone(330.0, 0.25, 0.26, "saw", 880.0),
		"jump": _tone(300.0, 0.25, 0.24, "triangle", 700.0),
		"land": _tone(90.0, 0.16, 0.3, "sine"),
		"wall": _tone(110.0, 0.12, 0.26, "square"),
		"item_hit": _tone(120.0, 0.24, 0.32, "square", 55.0),
		"oil_hit": _tone(140.0, 0.2, 0.26, "sine", 60.0),
		"mine_hit": _tone(90.0, 0.28, 0.34, "square", 45.0),
		"shield_block": _tone(900.0, 0.16, 0.22, "triangle"),
		"special": _tone(520.0, 0.4, 0.3, "saw", 1100.0),
		"lap": _tone(660.0, 0.28, 0.28, "triangle", 990.0),
		"finish": _tone(523.0, 0.5, 0.3, "triangle", 1047.0),
		"recovery_started": _tone(300.0, 0.15, 0.2, "square"),
		"recovery_cancelled": _tone(500.0, 0.1, 0.18, "triangle"),
		"respawn": _tone(420.0, 0.2, 0.24, "sine", 200.0),
		"wrong_way_warn": _tone(320.0, 0.2, 0.24, "square"),
		"magnet": _tone(700.0, 0.2, 0.2, "triangle", 1200.0),
	}
	music_title = _music([261.63, 329.63, 392.0, 440.0, 523.25, 392.0, 329.63, 293.66], 0.19, 0.55, [130.81, 146.83, 164.81, 196.0])
	music_race = _music([261.63, 329.63, 392.0, 523.25, 440.0, 349.23, 392.0, 523.25, 329.63, 392.0, 493.88, 392.0, 349.23, 329.63, 293.66, 392.0], 0.145, 0.62, [130.81, 130.81, 164.81, 146.83])
	engine_stream = _tone(80.0, 0.25, 0.4, "saw", -1.0, false)


func apply_settings(st: Dictionary) -> void:
	settings = st
	var muted: bool = bool(st.get("muted", false))
	var mv: float = float(st.get("music_volume", 0.6))
	var sv: float = float(st.get("sfx_volume", 0.8))
	var mi := AudioServer.get_bus_index("Music")
	if mi >= 0:
		AudioServer.set_bus_mute(mi, muted)
		AudioServer.set_bus_volume_db(mi, linear_to_db(maxf(0.0001, mv)))
	var si := AudioServer.get_bus_index("SFX")
	if si >= 0:
		AudioServer.set_bus_mute(si, muted)
		AudioServer.set_bus_volume_db(si, linear_to_db(maxf(0.0001, sv)))


func play_music(scene: String) -> void:
	if scene == _current_scene:
		return
	_current_scene = scene
	if scene == "title":
		music_player.stream = music_title
		music_player.play()
	elif scene == "race":
		music_player.stream = music_race
		music_player.play()
	else:
		music_player.stop()


func update_engine(ratio: float, active: bool) -> void:
	if active:
		if not engine_player.playing or engine_player.stream != engine_stream:
			engine_player.stream = engine_stream
			engine_player.play()
		engine_player.pitch_scale = 0.65 + clampf(ratio, 0.0, 1.0) * 1.25
		engine_player.volume_db = linear_to_db(0.28)
	else:
		if engine_player.playing:
			engine_player.stop()


func play_sfx(name: String) -> void:
	if not sfx_streams.has(name):
		return
	var p: AudioStreamPlayer = sfx_players[_sfx_index % sfx_players.size()]
	_sfx_index += 1
	p.stream = sfx_streams[name]
	p.play()


func sfx_for_event(ev: Dictionary) -> void:
	var t := String(ev.get("type", ""))
	match t:
		"count":
			play_sfx("count")
		"go":
			play_sfx("go")
		"turbo_start":
			play_sfx("turbo_start")
		"stall":
			play_sfx("stall")
		"drift1", "drift2", "drift3":
			play_sfx(t)
		"miniturbo":
			play_sfx("miniturbo")
		"boost":
			play_sfx("turbo")
		"jump":
			play_sfx("jump")
		"land":
			play_sfx("land")
		"wall":
			play_sfx("wall")
		"coin":
			play_sfx("coin")
		"item_box":
			play_sfx("item_box")
		"item_use":
			play_sfx("item_use")
		"item_hit":
			play_sfx("item_hit")
		"oil_hit":
			play_sfx("oil_hit")
		"mine_hit":
			play_sfx("mine_hit")
		"shield_block":
			play_sfx("shield_block")
		"special":
			play_sfx("special")
		"lap":
			play_sfx("lap")
		"finish":
			play_sfx("finish")
		"recovery_started":
			play_sfx("recovery_started")
		"recovery_cancelled":
			play_sfx("recovery_cancelled")
		"respawn":
			play_sfx("respawn")
		"wrong_way_warn":
			play_sfx("wrong_way_warn")
		"magnet":
			play_sfx("magnet")
		"turbo":
			play_sfx("turbo")
