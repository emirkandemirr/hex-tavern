extends RefCounted
# 0.9.13 Hız: büyük ekranda 3D'nin çizilen satırı sınırlıdır, saydam 2D zemin hiç çizilmez

func test_cozunurluk_siniri(t):
	var m = await t.open_game()
	var v = m.get_node("View3D")
	for d in [[Vector2i(1280, 720), 1.0], [Vector2i(2560, 1440), 1.0], [Vector2i(3600, 2260), 1440.0 / 2260.0], [Vector2i(3840, 2160), 1440.0 / 2160.0], [Vector2i(7680, 4320), 0.5]]:
		t.root.size = d[0]
		await t.frames(2)
		t.ok(absf(t.root.scaling_3d_scale - d[1]) < 0.01, "%s: %.2f" % [d[0], t.root.scaling_3d_scale])
	t.root.size = Vector2i(1920, 1080)
	await t.frames(2)
	t.ok(m.tile_map.visibility_layer == 0 and m.fog_layer.visibility_layer == 0 and m.tile_map.visible, "eski zemin çizilmez, veri olarak durur")
	t.ok(v.main == m, "görünüm")
