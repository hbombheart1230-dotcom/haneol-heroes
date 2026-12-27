extends SceneTree
## 내보낸 pck 안의 모든 스크립트를 편집기 캐시 없이 읽어 컴파일 실패를 센다.
## 쓰기: godot --headless --main-pack <pck> --script <이 파일의 절대 경로>  (export_gate.ps1이 부름)
## 30초 첫 화면 검사는 판 안에서만 읽히는 스크립트를 못 본다 (20.5 AllyShow 순환 의심, 메인 12-15).

var _bad := 0
var _count := 0


func _init() -> void:
	for c in ProjectSettings.get_global_class_list():
		print("[load-all] class ", c["path"])
	_walk("res://scripts")
	print("[load-all] scripts ", _count, " failed ", _bad)
	quit(1 if _bad > 0 else 0)


func _walk(dir_path: String) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	for sub in d.get_directories():
		_walk(dir_path.path_join(sub))
	for f in d.get_files():
		var p := ""
		if f.ends_with(".gd.remap"):
			p = dir_path.path_join(f.trim_suffix(".remap"))
		elif f.ends_with(".gd"):
			p = dir_path.path_join(f)
		if p == "":
			continue
		_count += 1
		var s := load(p) as GDScript
		if s == null or not s.can_instantiate():
			_bad += 1
			print("[load-all] FAIL ", p)
