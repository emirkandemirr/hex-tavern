extends RefCounted
# Kenney sesleri: her ses bulunur, çeşitler art arda yinelenmez, genel rastgelelik bozulmaz

const Sfx = preload("res://Scripts/FX/sfx.gd")

func test_sesler(t):
	for id in Sfx.OLD:
		t.ok(Sfx.pick(id) is AudioStream, id)
	for id in Sfx.NEW:
		t.ok(Sfx.OLD.has(id), "%s eskisine dönebilir" % id)
		var seen := {}
		var same := 0
		var was: AudioStream = null
		for i in 80:
			var s: AudioStream = Sfx.pick(id)
			same += int(s == was)
			was = s
			seen[s] = true
		t.ok(same == 0 and seen.size() == Sfx.NEW[id].size(), "%s: %d çeşit, art arda aynı %d" % [id, seen.size(), same])
	seed(3)
	var a := randi()
	seed(3)
	Sfx.pick("chop")
	t.ok(randi() == a, "oyunun rastgeleliği aynı")
	var m = await t.open_game()
	for job in m.sound.WORK: t.ok(Sfx.OLD.has(m.sound.WORK[job][0]), "%s işinin sesi" % job)
	for id in Sfx.OLD: m.play_sfx(id)
