extends GdUnitTestSuite
## 판을 여러 번 해도 메모리가 쌓이지 않는다 (2026-12-02, 폰에서 몇 판 뒤 튕김 의심). Godot을 하나 더 띄워 30초 — sim 줄(클라우드). tests/run_cycle_mem_drive.gd를
## 따로 띄운 Godot에서 돌린다 (장면을 정말 다시 불러오므로). 둘째 고리부터 마지막까지 고리당 늘어남 평균이 MAX_GROW_MB 아래.

const DRIVE := "res://tests/run_cycle_mem_drive.gd"
const MAX_GROW_MB := 40.0


func _drive() -> PackedStringArray:
	var out: Array = []
	var args := PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", DRIVE])
	var code := OS.execute(OS.get_executable_path(), args, out, true)
	var lines := PackedStringArray()
	for chunk in out:
		for l in String(chunk).split("\n"):
			lines.append(l.strip_edges())
	lines.append("EXIT %d" % code)
	return lines


func test_memory_does_not_pile_up_over_runs(timeout := 600000) -> void:
	var lines := _drive()
	var mem: Array[float] = []
	var bad: Array[String] = []
	for l in lines:
		if l.begins_with("[run-mem] cycle"):
			print(l)
			mem.append(float(l.get_slice("static ", 1).get_slice(" MB", 0)))
		elif l.begins_with("FAIL") or l.contains("SCRIPT ERROR"):
			bad.append(l)
	assert_array(bad).override_failure_message("\n".join(lines)).is_empty()
	assert_int(mem.size()).override_failure_message("\n".join(lines)).is_equal(6)
	var grow := (mem[-1] - mem[1]) / float(mem.size() - 2)
	print("[run-mem] grow per run %.1f MB (cycle 2 → %d)" % [grow, mem.size()])
	assert_float(grow).override_failure_message("판마다 %.1f MB 쌓임: %s" % [grow, str(mem)]).is_less(MAX_GROW_MB)
