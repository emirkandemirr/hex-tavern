extends SceneTree
# Oyundaki tüm script ve sahneleri yükler; ayrıştırma hatası veya eksik kaynak varsa 1 ile çıkar.
var bad := 0
var n := 0
func _initialize():
	for d in ["res://Scripts", "res://Scenes", "res://Resources", "res://tests"]:
		walk(d)
	check("res://main.gd")
	print("CHECK %d dosya, %d hatalı" % [n, bad])
	quit(1 if bad > 0 else 0)
func walk(d: String):
	for f in DirAccess.get_files_at(d):
		if f.get_extension() in ["gd", "tscn", "tres", "gdshader"]: check(d + "/" + f)
	for s in DirAccess.get_directories_at(d): walk(d + "/" + s)
func check(p: String):
	n += 1
	for dep in ResourceLoader.get_dependencies(p):
		var path: String = dep.get_slice("::", dep.get_slice_count("::") - 1)
		if path.begins_with("res://") and not ResourceLoader.exists(path):
			bad += 1; print("EKSIK ", p, " -> ", path)
	var r = load(p)
	if r == null or (r is GDScript and not r.can_instantiate()):
		bad += 1; print("BOZUK ", p)
