extends GdUnitTestSuite
## 싸움 난수 (FightRng, 12-20): 싸움 로직은 전역 난수 줄을 쓰지 않는다 — 엔진 입자가 만들 때 전역 줄을 뽑아,
## 실제 시각으로 거르는 그림이 같은 씨앗 시뮬을 기계 속도에 따라 갈랐다.

const GLOBAL := "(?<![.\\w])(randf|randi|randf_range|randi_range|randfn)\\("


func _scan(dir: String, re: RegEx, out: PackedStringArray) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			var lines := FileAccess.get_file_as_string(dir + f).split("\n")
			for n in lines.size():
				var line := lines[n].strip_edges()
				if not line.begins_with("#") and re.search(line.get_slice("#", 0)):
					out.append("%s%s:%d" % [dir, f, n + 1])
	for d in DirAccess.get_directories_at(dir):
		_scan(dir + d + "/", re, out)


func test_game_code_has_no_global_random() -> void:
	var hits := PackedStringArray()
	_scan("res://scripts/", RegEx.create_from_string(GLOBAL), hits)
	for f in ["res://tests/sim_human.gd", "res://tests/sim_dodge.gd", "res://tests/sim_deflect.gd", "res://tests/horde_sim.gd"]:
		var tmp := PackedStringArray()
		var re := RegEx.create_from_string(GLOBAL)
		var lines := FileAccess.get_file_as_string(f).split("\n")
		for n in lines.size():
			if re.search(lines[n].get_slice("#", 0)):
				tmp.append("%s:%d" % [f, n + 1])
		hits.append_array(tmp)
	assert_array(Array(hits)).override_failure_message("전역 randf/randi 대신 FightRng(싸움)·VfxRng(그림):\n" + "\n".join(hits)).is_empty()


func test_seed_run_fixes_the_fight_line() -> void:
	FightRng.seed_run(77)
	var a := [FightRng.f(), FightRng.range_f(2.0, 5.0), FightRng.i()]
	FightRng.seed_run(77)
	assert_array([FightRng.f(), FightRng.range_f(2.0, 5.0), FightRng.i()]).is_equal(a)
	randomize()


## 입자 노드는 만들 때 전역 줄을 뽑지만 싸움 줄은 그대로.
func test_particles_leave_the_fight_line_alone() -> void:
	FightRng.seed_run(5)
	var want := FightRng.f()
	FightRng.seed_run(5)
	var p := GPUParticles2D.new()
	p.restart()
	assert_float(FightRng.f()).is_equal(want)
	p.free()
	randomize()
