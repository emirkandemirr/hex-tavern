extends Node
# Ortam sesi. İçeride ocak ve uğultu döner, kadehler görüntüyle birlikte tokuşur, ara sıra gülme gelir; dışarıda alet vuruşları duyulur.
# Müzik iki katmandır: lavta hep, flüt ve davul akşam biner (node art-src/make_music.js). İki tur çalar, biraz susar.
# Tek seferlik arayüz sesleri main.gd play_sfx'tedir. Sesler: node art-src/make_sfx.js

const DIR := "res://Assets/Audio/SFX/"
const WORK := {      # iş -> [ses, dB]
	"wood": [preload(DIR + "chop.wav"), -13.0],
	"stone": [preload(DIR + "pick.wav"), -17.0],
	"wheat": [preload(DIR + "scythe.wav"), -17.0],
	"fish": [preload(DIR + "scythe.wav"), -22.0],
	"game": [preload(DIR + "scythe.wav"), -22.0],
	"grape": [preload(DIR + "scythe.wav"), -20.0],
}
const LAUGHS := [preload(DIR + "laugh1.wav"), preload(DIR + "laugh2.wav"), preload(DIR + "laugh3.wav")]
const CLINK := preload(DIR + "clink.wav")
const HEARTH_DB := -11.0
const MURMUR_DB := [-18.0, -9.0]      # gündüz, akşam
const MUSIC := [preload("res://Assets/Audio/Music/gunduz.wav"), preload("res://Assets/Audio/Music/aksam.wav")]
const MUSIC_DB := [-6.0, -5.0]        # dışarıda, içeride
const MUSIC_PLAY := 115.2               # iki tur (sn)
const MUSIC_REST := 35.0
const MUSIC_FADE := 4.0
const FADE := 1.6                       # içeri girince sesin açılma hızı (1/sn)
const WORK_GAP := 0.3                   # kalabalık köyde vuruşlar üst üste binmesin (sn)

var main: Node
var hearth: AudioStreamPlayer
var murmur: AudioStreamPlayer
var music: AudioStreamPlayer
var layers: AudioStreamSynchronized
var music_t := -3.0                           # eksi: susuyor
var shots: Array[AudioStreamPlayer] = []      # kısa sesler; arayüz seslerinin yerini almasın diye ayrı
var shot := 0
var open := 0.0                               # 0 dışarıda, 1 içeride
var gap := 0.0
var laugh_in := 14.0
var rng := RandomNumberGenerator.new()        # genel rastgeleliğe dokunma: aynı tohum aynı oyunu versin


func setup(p_main: Node):
	main = p_main
	process_mode = PROCESS_MODE_ALWAYS      # eşya eldeyken ve hafta özetinde de sürsün
	hearth = _player(preload(DIR + "hearth.wav"))
	murmur = _player(preload(DIR + "murmur.wav"))
	layers = AudioStreamSynchronized.new()
	layers.stream_count = MUSIC.size()
	for i in MUSIC.size():
		layers.set_sync_stream(i, MUSIC[i])
	music = _player(layers)
	for i in 4:
		shots.append(_player(null))


func _player(s: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = s
	add_child(p)
	return p


func _process(dt: float):
	gap = maxf(gap - dt, 0.0)
	open = move_toward(open, 1.0 if main.inside else 0.0, dt * FADE)
	var night := smoothstep(0.45, 0.8, GameManager.week_progress())
	_music(dt, night)
	_loop(hearth, HEARTH_DB)
	_loop(murmur, lerpf(MURMUR_DB[0], MURMUR_DB[1], night))
	if not main.inside:
		return
	laugh_in -= dt
	if laugh_in <= 0.0:
		laugh_in = rng.randf_range(16.0, 34.0) * lerpf(1.6, 1.0, night)
		_shot(LAUGHS[rng.randi() % LAUGHS.size()], -21.0, rng.randf_range(0.93, 1.07))


func _music(dt: float, night: float):
	music_t += dt
	if music_t >= MUSIC_PLAY:
		music_t = -MUSIC_REST
		music.stop()
	if music_t < 0.0:
		return
	layers.set_sync_stream_volume(1, linear_to_db(maxf(night, 0.001)))
	var edge := minf(music_t, MUSIC_PLAY - music_t) / MUSIC_FADE      # başta açılır, sonda kısılır
	music.volume_db = lerpf(MUSIC_DB[0], MUSIC_DB[1], open) + linear_to_db(clampf(edge, 0.001, 1.0))
	if not music.playing:
		music.play()


# Masadakiler kadeh kaldırdı (interior_life.gd)
func clink():
	if main.inside:
		_shot(CLINK, -19.0, rng.randf_range(0.92, 1.1))


func _loop(p: AudioStreamPlayer, db: float):
	if open <= 0.0:
		if p.playing:
			p.stop()
		return
	p.volume_db = db + linear_to_db(open)
	if not p.playing:
		p.play(rng.randf() * p.stream.get_length())      # her girişte aynı yerden başlamasın


func _shot(s: AudioStream, db: float, pitch: float):
	var p := shots[shot]
	shot = (shot + 1) % shots.size()
	p.stream = s
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()


# Alet kaynağa indi. at: ekrandaki yer. Ekran dışı duyulmaz, uzaktan bakınca kısılır.
func work(job: String, at: Vector2, zoom: float) -> bool:
	if main.inside or gap > 0.0 or not WORK.has(job) or not get_viewport().get_visible_rect().has_point(at):
		return false
	gap = WORK_GAP
	_shot(WORK[job][0], WORK[job][1] + linear_to_db(clampf(zoom / 1.5, 0.35, 1.4)), rng.randf_range(0.9, 1.12))
	return true
