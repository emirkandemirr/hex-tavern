extends RefCounted
# Ortam sesi (Scripts/FX/sound.gd): içeride döner, dışarıda susar; alet sesi yalnız görünen işçiden gelir.

const CharView = preload("res://Scripts/View3D/char_view.gd")


func _wait(t, m):
	for i in 600:
		if not m.interior_ui.busy:
			return
		await t.process_frame


func test_ic_sesleri_girince_baslar_cikinca_susar(t):
	var m = await t.open_game()
	await _wait(t, m)
	var s = m.sound
	for p in [s.hearth, s.murmur]:
		t.ok(p.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "döngü sesi başa sarar")
		t.ok(p.stream.loop_end > 10 * p.stream.mix_rate, "döngü sesin tamamını kapsar")
		t.ok(not p.playing, "dışarıda ocak ve uğultu çalmaz")
	m.interior_ui.enter()
	await _wait(t, m)
	s._process(1.0)
	t.ok(s.hearth.playing and s.murmur.playing, "içeride ocak ve uğultu çalar")
	t.gm().week_time = 0.0
	s._process(0.0)
	var day: float = s.murmur.volume_db
	t.gm().week_time = t.gm().WEEK_LENGTH * 0.9
	s._process(0.0)
	t.ok(s.murmur.volume_db > day + 3.0, "akşam taverna kalabalıklaşır")
	m.interior_ui.leave()
	await _wait(t, m)
	s._process(1.0)
	t.ok(not s.hearth.playing and not s.murmur.playing, "çıkınca susar")


func test_alet_sesi(t):
	var m = await t.open_game()
	await _wait(t, m)
	var s = m.sound
	var mid := Vector2(960, 540)
	s.gap = 0.0
	t.ok(not s.work("wood", Vector2(-50, 540), 1.5), "ekran dışı işçi duyulmaz")
	t.ok(not s.work("none", mid, 1.5), "mesleksiz iş sessiz")
	t.ok(s.work("wood", mid, 1.5), "görünen oduncu duyulur")
	t.ok(not s.work("stone", mid, 1.5), "vuruşlar üst üste binmez")
	s.gap = 0.0
	m.inside = true
	t.ok(not s.work("stone", mid, 1.5), "içerideyken dışarının aleti duyulmaz")
	m.inside = false


func test_vurus_bir_kez_ses_verir(t):
	var c := CharView.new()
	c.setup(Node3D.new())
	var n := [0]
	c.struck.connect(func(): n[0] += 1)
	c.strike()
	for i in 60:
		c.tick(Vector3.ZERO, 1.0 / 60.0, 1.0)
	t.ok(n[0] == 1, "bir vuruş bir ses: %d" % n[0])
	c.free()


func test_isci_vurusu_sese_bagli(t):
	var m = await t.open_game()
	await _wait(t, m)
	await t.frames(5)
	var tied := 0
	for w in m.get_node("View3D").chars.values():
		tied += 1 if w.struck.get_connections().size() == 1 else 0
	t.ok(tied >= 3, "başlangıçtaki işçilerin vuruşu sese bağlı: %d" % tied)
