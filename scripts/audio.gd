extends Node
## Ses efektleri ve müzik.
##
## Ses dosyası gerekmeden, açılışta kodla sentezlenir. res://sounds/<isim>.wav veya .ogg
## konursa o dosya kullanılır (isimler: cast, splash, catch, miss, coin, thunder, pop,
## gate, click, wave, win, lose, ambient, music).

const RATE := 22050
const SOUND_DIR := "res://sounds/"

var streams := {}
var players: Array = []
var next_player := 0
var ambient_player: AudioStreamPlayer
var music_player: AudioStreamPlayer
var muted := false
var game_music: AudioStream
var menu_music: AudioStream


func _ready() -> void:
	var gen := {
		"cast": _cast, "splash": _splash, "catch": _catch, "miss": _miss, "coin": _coin,
		"thunder": _thunder, "whirl": _whirl, "pop": _pop, "gate": _gate, "click": _click, "wave": _wave_horn,
		"win": _win, "lose": _lose,
	}
	for key in gen.keys():
		streams[key] = _custom(key)
		if streams[key] == null:
			streams[key] = _to_stream(gen[key].call())
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)

	ambient_player = AudioStreamPlayer.new()
	var amb: AudioStream = _custom("ambient")
	ambient_player.stream = amb if amb else _to_stream(_ambient(), true)
	ambient_player.volume_db = -14.0
	add_child(ambient_player)

	music_player = AudioStreamPlayer.new()
	var mus: AudioStream = _custom("music")
	music_player.stream = mus if mus else _to_stream(_music(), true)
	music_player.volume_db = -16.0
	add_child(music_player)
	game_music = music_player.stream
	menu_music = _custom("music_menu")
	for s in [game_music, menu_music]:
		if s is AudioStreamOggVorbis:
			s.loop = true   # CC0 müzik döngüleri kesintisiz tekrar etsin


func start_loops() -> void:
	if muted:
		return
	if not ambient_player.playing:
		ambient_player.play()
	if not music_player.playing:
		music_player.play()


## Menüde sakin menü müziği, oyunda oyun müziği
func set_music(menu: bool) -> void:
	var s: AudioStream = menu_music if menu and menu_music else game_music
	if music_player.stream != s:
		music_player.stream = s
		if not muted:
			music_player.play()
	elif not muted and not music_player.playing:
		music_player.play()


## Tüm sesleri durdurup akışları bırakır (oyundan çıkarken)
func stop_all() -> void:
	for c in get_children():
		if c is AudioStreamPlayer:
			(c as AudioStreamPlayer).stop()
			(c as AudioStreamPlayer).stream = null
	game_music = null
	menu_music = null
	streams.clear()


func set_muted(value: bool) -> void:
	muted = value
	if muted:
		ambient_player.stop()
		music_player.stop()
	else:
		start_loops()


func play(sound_name: String, volume_db := 0.0, pitch := 1.0) -> void:
	if muted or not streams.has(sound_name):
		return
	var p: AudioStreamPlayer = players[next_player]
	next_player = (next_player + 1) % players.size()
	p.stream = streams[sound_name]
	p.volume_db = volume_db
	p.pitch_scale = pitch * randf_range(0.96, 1.04)
	p.play()


# MARK: Dosya ve dönüşüm

func _custom(sound_name: String) -> AudioStream:
	for ext in [".wav", ".ogg"]:
		var path: String = SOUND_DIR + sound_name + ext
		if ResourceLoader.exists(path):
			return load(path) as AudioStream
	return null


static func _to_stream(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 30000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = samples.size()
	return s


static func _buf(seconds: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(int(seconds * RATE))
	return a


# MARK: Sentez

func _cast() -> PackedFloat32Array:
	var a := _buf(0.25)
	var lp := 0.0
	for i in a.size():
		var t := float(i) / a.size()
		var cutoff := 0.05 + 0.5 * t
		lp += cutoff * (randf_range(-1, 1) - lp)
		a[i] = lp * sin(t * PI) * 0.9
	return a


func _splash() -> PackedFloat32Array:
	var a := _buf(0.4)
	var lp := 0.0
	var phase := 0.0
	for i in a.size():
		var t := float(i) / RATE
		lp += (0.6 - t) * 0.5 * (randf_range(-1, 1) - lp)
		var env := exp(-t * 9.0)
		phase += TAU * lerpf(420.0, 160.0, t / 0.4) / RATE
		a[i] = lp * env * 0.8 + sin(phase) * exp(-t * 18.0) * 0.35
	return a


func _catch() -> PackedFloat32Array:
	var a := _buf(0.38)
	var notes := [[0.0, 784.0], [0.09, 1175.0], [0.18, 1568.0]]
	for i in a.size():
		var t := float(i) / RATE
		var v := 0.0
		for n in notes:
			var dt: float = t - n[0]
			if dt >= 0.0:
				v += (sin(TAU * n[1] * dt) + 0.3 * sin(TAU * n[1] * 2.0 * dt)) * exp(-dt * 14.0)
		a[i] = v * 0.3
	return a


func _miss() -> PackedFloat32Array:
	var a := _buf(0.14)
	var phase := 0.0
	for i in a.size():
		var t := float(i) / RATE
		phase += TAU * lerpf(300.0, 180.0, t / 0.14) / RATE
		a[i] = sin(phase) * exp(-t * 20.0) * 0.35
	return a


func _coin() -> PackedFloat32Array:
	var a := _buf(0.25)
	for i in a.size():
		var t := float(i) / RATE
		var f := 1568.0 if t < 0.06 else 2093.0
		var sq := 1.0 if sin(TAU * f * t) > 0.0 else -1.0
		a[i] = (sq * 0.25 + sin(TAU * f * t) * 0.3) * exp(-t * 12.0) * 0.6
	return a


func _thunder() -> PackedFloat32Array:
	var a := _buf(1.5)
	var lp := 0.0
	var lp2 := 0.0
	for i in a.size():
		var t := float(i) / RATE
		var n := randf_range(-1, 1)
		lp += 0.08 * (n - lp)
		lp2 += 0.02 * (lp - lp2)
		var crack := n * exp(-t * 40.0) * 0.9
		var rumble := lp2 * 9.0 * exp(-t * 2.2) * (0.7 + 0.3 * sin(t * 23.0))
		a[i] = crack + rumble
	return a


## Girdap: yükselip alçalan filtreli su uğultusu + kabarcık şıpırtıları
func _whirl() -> PackedFloat32Array:
	var a := _buf(1.6)
	var lp := 0.0
	var bp := 0.0
	for i in a.size():
		var t := float(i) / RATE
		var n := randf_range(-1, 1)
		var cut := 0.02 + 0.12 * (0.5 + 0.5 * sin(t * 9.0 + t * t * 6.0))
		lp += cut * (n - lp)
		bp += 0.3 * (lp - bp)
		var env := minf(1.0, t * 6.0) * exp(-maxf(0.0, t - 0.9) * 4.0)
		var bubble := 0.0
		if randf() < 0.002:
			bubble = 0.6
		a[i] = (lp - bp * 0.5) * 2.2 * env + sin(TAU * (90.0 + 40.0 * sin(t * 5.0)) * t) * 0.25 * env + bubble * env
	return a


func _pop() -> PackedFloat32Array:
	var a := _buf(0.2)
	var phase := 0.0
	for i in a.size():
		var t := float(i) / RATE
		phase += TAU * lerpf(700.0, 90.0, minf(t / 0.12, 1.0)) / RATE
		a[i] = (sin(phase) * 0.6 + randf_range(-1, 1) * 0.3 * exp(-t * 60.0)) * exp(-t * 14.0)
	return a


func _gate() -> PackedFloat32Array:
	var a := _buf(0.35)
	var phase := 0.0
	for i in a.size():
		var t := float(i) / RATE
		phase += TAU * lerpf(120.0, 55.0, t / 0.35) / RATE
		a[i] = (sin(phase) + 0.4 * sin(phase * 2.0)) * exp(-t * 10.0) * 0.6
	return a


func _click() -> PackedFloat32Array:
	var a := _buf(0.05)
	for i in a.size():
		var t := float(i) / RATE
		a[i] = sin(TAU * 1300.0 * t) * exp(-t * 90.0) * 0.4
	return a


func _wave_horn() -> PackedFloat32Array:
	var a := _buf(0.8)
	var lp := 0.0
	for i in a.size():
		var t := float(i) / RATE
		var env := minf(t / 0.08, 1.0) * exp(-maxf(t - 0.5, 0.0) * 10.0)
		var vib := 1.0 + 0.01 * sin(TAU * 6.0 * t)
		var saw := fmod(220.0 * vib * t, 1.0) * 2.0 - 1.0
		var saw2 := fmod(330.0 * vib * t, 1.0) * 2.0 - 1.0
		lp += 0.12 * ((saw + saw2) * 0.5 - lp)
		a[i] = lp * env * 0.7
	return a


func _arp(notes: Array, step: float, length: float) -> PackedFloat32Array:
	var a := _buf(length)
	for i in a.size():
		var t := float(i) / RATE
		var v := 0.0
		for k in notes.size():
			var dt := t - k * step
			if dt >= 0.0:
				var f: float = notes[k]
				v += (sin(TAU * f * dt) + 0.25 * sin(TAU * f * 3.0 * dt)) * exp(-dt * 5.0)
		a[i] = v * 0.22
	return a


func _win() -> PackedFloat32Array:
	return _arp([523.0, 659.0, 784.0, 1047.0, 1319.0], 0.11, 1.3)


func _lose() -> PackedFloat32Array:
	return _arp([392.0, 330.0, 262.0, 196.0], 0.18, 1.4)


func _ambient() -> PackedFloat32Array:
	# 4 sn'lik döngü: dalga hışırtısı (genlik 2 tam devirde değişir, döngü dikişsiz)
	var a := _buf(4.0)
	var lp := 0.0
	for i in a.size():
		var t := float(i) / a.size()
		lp += 0.03 * (randf_range(-1, 1) - lp)
		var swell := 0.55 + 0.45 * sin(TAU * 2.0 * t)
		a[i] = lp * swell * 2.2
	return a


func _music() -> PackedFloat32Array:
	# 8 sn'lik sakin döngü: pentatonik marimba + bas (110 bpm civarı, 16'lık notalar)
	var length := 8.0
	var a := _buf(length)
	var scale := [261.6, 293.7, 329.6, 392.0, 440.0, 523.3, 587.3, 659.3]
	var melody := [0, 2, 4, 5, 4, 2, 3, 1, 0, 2, 4, 6, 7, 6, 4, 2, 3, 4, 5, 3, 2, 1, 2, 0, 4, 5, 7, 5, 4, 3, 2, 1]
	var bass := [130.8, 130.8, 110.0, 110.0, 98.0, 98.0, 110.0, 130.8]
	var step := length / melody.size()
	for i in a.size():
		var t := float(i) / RATE
		var idx := int(t / step)
		var dt := t - idx * step
		var f: float = scale[melody[idx % melody.size()]]
		var v := (sin(TAU * f * dt) + 0.3 * sin(TAU * f * 4.0 * dt)) * exp(-dt * 7.0) * 0.18
		var bar := int(t / (length / bass.size()))
		var bdt := t - bar * (length / bass.size())
		var bf: float = bass[bar % bass.size()]
		v += sin(TAU * bf * bdt) * exp(-bdt * 1.5) * 0.16
		a[i] = v
	return a
