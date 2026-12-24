extends SceneTree
## 편집기 가져오기의 스크립트 오류 줄 수 (12-24, 읽기 고리 지킴이): 엔진을 한 번 더 --import로 띄워 기록을 센다. 0이 아니면 실패로 끝난다.
## 스크립트가 preload한 자료가 그 스크립트로 되돌아오는 고리(tools/ci/preload_cycles.py)가 생기면 여기서 늘어난다.
## godot --headless --path . -s res://tools/ci/import_check.gd


func _initialize() -> void:
	var out: Array = []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--import"], out, true)
	var n := 0
	var shown := 0
	for l: String in "\n".join(PackedStringArray(out)).split("\n"):
		if l.contains("SCRIPT ERROR") or l.contains("Parse Error"):
			n += 1
		if shown < 14 and (l.contains("ERROR") or (shown > 0 and l.strip_edges().begins_with("at:"))):
			print("[import] ", l.left(220))
			shown += 1
	print("[import] 끝 코드 %d · 스크립트 오류 줄 %d" % [code, n])
	quit(0 if n == 0 and code == 0 else 1)
