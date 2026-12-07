extends Node
## Cheerful sound effects and a dance tune, synthesized at startup
## so the game ships with no audio files.

const RATE := 22050

var _sounds := {}
var _players: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _next := 0
var _muted := false


func _ready() -> void:
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -6.0
	add_child(_music)
	_sounds["place"] = _make([[520.0, 880.0, 0.09]], 0.5)
	_sounds["erase"] = _make([[520.0, 200.0, 0.12]], 0.45)
	_sounds["paint"] = _make([[700.0, 700.0, 0.05], [940.0, 940.0, 0.07]], 0.35)
	_sounds["turn"] = _make([[400.0, 600.0, 0.06], [600.0, 400.0, 0.06]], 0.35)
	_sounds["click"] = _make([[660.0, 660.0, 0.05]], 0.3)
	_sounds["error"] = _make([[180.0, 150.0, 0.14]], 0.35, true)
	_sounds["star"] = _make([[1046.0, 1046.0, 0.12], [1318.0, 1318.0, 0.2]], 0.4)
	_sounds["win"] = _make([[523.0, 523.0, 0.12], [659.0, 659.0, 0.12], [784.0, 784.0, 0.12],
		[1046.0, 1046.0, 0.35]], 0.45)
	_sounds["boing"] = _make([[260.0, 820.0, 0.1], [820.0, 560.0, 0.1]], 0.4)
	_sounds["hello"] = _make([[660.0, 880.0, 0.08], [880.0, 880.0, 0.04], [990.0, 1320.0, 0.12]], 0.35)
	_sounds["step"] = _make([[190.0, 120.0, 0.045]], 0.22)
	_sounds["jump"] = _make([[320.0, 640.0, 0.11]], 0.3)
	_sounds["land"] = _make([[150.0, 90.0, 0.07]], 0.3)
	var tune := []
	for f in [523.0, 659.0, 784.0, 659.0, 587.0, 698.0, 880.0, 698.0, 523.0, 659.0, 784.0, 1046.0,
			784.0, 659.0, 587.0, 523.0]:
		tune.append([f, f, 0.18])
	var music := _make(tune, 0.3)
	music.loop_mode = AudioStreamWAV.LOOP_FORWARD
	music.loop_end = music.data.size() / 2
	_music.stream = music
	set_muted(not Game.sound_on())


## notes: [[start_hz, end_hz, seconds], ...] played one after another.
func _make(notes: Array, vol: float, square := false) -> AudioStreamWAV:
	var data := PackedByteArray()
	var phase := 0.0
	for n in notes:
		var count := int(RATE * float(n[2]))
		var start := data.size()
		data.resize(start + count * 2)
		for i in count:
			var k := float(i) / count
			var f := lerpf(n[0], n[1], k)
			phase += TAU * f / RATE
			var s := sin(phase)
			if square:
				s = signf(s) * 0.6
			var env := minf(1.0, i / (RATE * 0.004)) * pow(1.0 - k, 1.6)
			data.encode_s16(start + i * 2, int(clampf(s * env * vol, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w


func play(snd: String) -> void:
	if _muted or not _sounds.has(snd):
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _sounds[snd]
	p.pitch_scale = randf_range(0.95, 1.05) if snd == "place" else 1.0
	p.play()


func music(on: bool) -> void:
	if on and not _muted:
		if not _music.playing:
			_music.play()
	else:
		_music.stop()


func set_muted(m: bool) -> void:
	_muted = m
	if m:
		_music.stop()
