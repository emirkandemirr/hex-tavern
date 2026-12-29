extends SceneTree
# tests/test_*.gd içindeki test_* fonksiyonlarını koşar. Her test: func test_x(t) ; t.ok(koşul, "açıklama")
# İsteğe bağlı: `-- dosya_adı_parçası` ile süz; `-- grup 2/3` ile dosyaların yalnız bir bölümünü koş (ci.sh üçünü aynı anda koşar).
var passed := 0
var failed := 0
func ok(cond: bool, msg: String):
	if cond: passed += 1
	else:
		failed += 1; print("FAIL ", msg)
func frames(n: int):
	for i in n: await process_frame
# Oyunu temiz kayıtla açar, ana sahneyi döndürür
func open_game() -> Node:
	root.get_node("GameManager").inns.now = "yol"
	root.get_node("GameManager").reset_game()
	paused = false
	change_scene_to_file("res://Scenes/UI/main.tscn")
	await frames(6)
	return current_scene
# Görünen ve basılabilir düğmeler; click ilk eşleşene basar
func buttons(prefix := "") -> Array:
	return current_scene.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and not b.disabled and b.text.begins_with(prefix))
func click(prefix: String) -> bool:
	var b := buttons(prefix)
	ok(b.size() > 0, "düğme yok: " + prefix)
	if b.is_empty(): return false
	b[0].pressed.emit()
	await frames(2)
	return true
# Büyük dosyadan başlayıp hep en boş gruba koyar: her dosya tam bir gruba düşer
func group(files: Array, no: int, count: int) -> Array:
	var size := {}
	for f in files: size[f] = FileAccess.get_file_as_string("res://tests/" + f).length()
	files.sort_custom(func(a, b): return size[a] > size[b] or (size[a] == size[b] and a < b))
	var load_ := []; var out := []
	for i in count: load_.append(0); out.append([])
	for f in files:
		var k: int = load_.find(load_.min())
		load_[k] += size[f]
		out[k].append(f)
	return out[no - 1]
func gm() -> Node: return root.get_node("GameManager")
func _initialize(): run.call_deferred()
func run():
	await process_frame
	root.size = Vector2i(1920, 1080)   # başsız pencere kare açılıyor; arayüz ölçüleri için
	var args := OS.get_cmdline_user_args()
	var files := Array(DirAccess.get_files_at("res://tests")).filter(func(f): return f.begins_with("test_") and f.ends_with(".gd"))
	if args.size() == 2 and args[0] == "grup":
		files = group(files, int(args[1].get_slice("/", 0)), int(args[1].get_slice("/", 1)))
	elif args.size() > 0:
		files = files.filter(func(f): return f.contains(args[0]))
	var ran := 0
	for f in files:
		var t0 := Time.get_ticks_msec()
		var s = load("res://tests/" + f)
		if s == null:
			failed += 1; print("FAIL yüklenemedi ", f); continue
		var o = s.new()
		for m in o.get_method_list():
			if m.name.begins_with("test_"):
				ran += 1
				var before := failed + passed
				await o.call(m.name, self)
				if failed + passed == before: ok(false, f + ":" + m.name + " hiçbir şey doğrulamadı")
		print("SURE %5.1f sn  %s" % [(Time.get_ticks_msec() - t0) / 1000.0, f])
	print("GRUP %d dosya %d test" % [files.size(), ran])
	print("TESTS %d gecti, %d kaldi" % [passed, failed])
	quit(1 if failed > 0 or passed == 0 else 0)
