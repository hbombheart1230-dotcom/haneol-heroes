extends GdUnitTestSuite
## 그림·효과 난수 분리 (VfxRng): 겉모습 값이 전역 난수 줄(게임 로직: 보스 기술 고르기·적 뛰기)을 움직이지 않는다.

const VISUAL_DIRS := ["res://scripts/fx"]
## summon_critter.gd는 일부러 뺐다: 풀벌레의 흔들림(_wobble)이 실제 위치(맞힘 판정)를 정하는 게임 로직이라 전역 줄에 둔다.
const VISUAL_FILES := ["res://scripts/combat/spawn_warning.gd"]
## 맨 전역 호출 (앞이 글자·밑줄·점이면 rng.randf() 같은 인스턴스 호출이라 제외).
const GLOBAL_RAND := "(^|[^A-Za-z_.])(rand(f|i|fn)(_range)?|randomize|shuffle|pick_random)[ 	]*[(]|[.](shuffle|pick_random)[ 	]*[(]"


func _logic_stream(n: int) -> Array:
	var out := []
	for i in n:
		out.append(randf())
	return out


func _collect(dir: String, out: Array) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd") and f != "vfx_rng.gd":
			out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		_collect(dir + "/" + d, out)


func after_test() -> void:
	VfxRng.reset()  # 고정한 씨앗을 뒤 시험에 남기지 않는다


func test_forbidden_pattern_catches_spaced_and_method_forms() -> void:
	var re := RegEx.create_from_string(GLOBAL_RAND)
	for bad in ["var a := randf()", "var b = randf_range (1, 2)", "x.shuffle ()", "list.pick_random ()", "randomize ()", "randi()", "y = randfn(0.0, 1.0)", "arr.pick_random()"]:
		assert_object(re.search(bad)).override_failure_message("잡혀야 함: " + bad).is_not_null()
	for ok in ["VfxRng.f()", "_rng.randf()", "r.randf_range(0, 1)", "VfxRng.range_f(1.0, 2.0)", "operand(x)"]:
		assert_object(re.search(ok)).override_failure_message("잡히면 안 됨: " + ok).is_null()


func test_visual_scripts_never_call_the_global_random_line() -> void:
	var re := RegEx.create_from_string(GLOBAL_RAND)
	var files: Array = VISUAL_FILES.duplicate()
	for dir in VISUAL_DIRS:
		_collect(dir, files)
	assert_int(files.size()).is_greater(10)
	for path in files:
		var txt := FileAccess.get_file_as_string(path)
		for line in txt.split("\n"):
			if line.strip_edges().begins_with("##") or line.strip_edges().begins_with("#"):
				continue
			assert_object(re.search(line)).override_failure_message("전역 난수 호출: %s: %s" % [path, line.strip_edges()]).is_null()


func test_vfx_line_is_deterministic_when_seeded() -> void:
	VfxRng.seed_for_test(99)
	var a := [VfxRng.f(), VfxRng.range_f(2.0, 5.0), VfxRng.i(), VfxRng.range_i(3, 9)]
	VfxRng.seed_for_test(99)
	var b := [VfxRng.f(), VfxRng.range_f(2.0, 5.0), VfxRng.i(), VfxRng.range_i(3, 9)]
	assert_array(a).is_equal(b)
	assert_float(a[1]).is_between(2.0, 5.0)
	assert_int(a[3]).is_between(3, 9)


func test_drawing_effects_does_not_move_the_global_stream() -> void:
	seed(4242)
	var base := _logic_stream(6)  # 효과 없이 로직만 뽑은 줄
	seed(4242)
	var fx: FxLayer = auto_free(FxLayer.new())
	add_child(fx)
	var first := _logic_stream(2)
	for i in 30:  # 그 사이 그림 값을 잔뜩 뽑는다 (불꽃·고리·번개·숫자)
		fx.add_ring(Vector2(i, 0), 40.0, 0.4, Color.WHITE)
		fx.add_spark(Vector2(0, i))
		fx.add_bolt(Vector2.ZERO, Vector2(100, 0), 6.0, 0.3, Color.WHITE)
		fx.add_number(Vector2.ZERO, 12, 0)
	var vfx: SkillVfx = auto_free(SkillVfx.new())
	add_child(vfx)
	var data := load("res://data/heroes/charge/sejong.tres") as ChargeMarkerData
	assert_object(data).is_not_null()
	var sv: SkillVfxData = data.spark_vfx
	assert_object(sv).is_not_null()  # 없으면 이 증명이 건너뛰어지므로 실패로
	for i in 10:
		vfx.burst(sv, Vector2.ZERO, Vector2.RIGHT, 2)
	assert_int(vfx.count()).is_greater(0)  # 정말 그림 값을 뽑았다
	var rest := _logic_stream(4)
	assert_array(first + rest).is_equal(base)  # 로직 줄은 그림을 얼마나 그려도 그대로
