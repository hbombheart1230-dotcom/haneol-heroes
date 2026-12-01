extends GdUnitTestSuite
## 그림·효과 난수 분리 (VfxRng): 겉모습 값이 전역 난수 줄(게임 로직: 보스 기술 고르기·적 뛰기)을 움직이지 않는다.

const VISUAL_DIRS := ["res://scripts/fx"]
const VISUAL_FILES := ["res://scripts/combat/spawn_warning.gd", "res://scripts/combat/summon_critter.gd"]
## 맨 전역 호출 (앞이 글자·밑줄·점이면 rng.randf() 같은 인스턴스 호출이라 제외).
const GLOBAL_RAND := "(^|[^A-Za-z_.])rand(f|i)(_range)?[(]"


func _logic_stream(n: int) -> Array:
	var out := []
	for i in n:
		out.append(randf())
	return out


func test_visual_scripts_never_call_the_global_random_line() -> void:
	var re := RegEx.create_from_string(GLOBAL_RAND)
	var files: Array = VISUAL_FILES.duplicate()
	for dir in VISUAL_DIRS:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd") and f != "vfx_rng.gd":
				files.append(dir + "/" + f)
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
	var sv: SkillVfxData = data.spark_vfx if data else null
	if sv:
		for i in 10:
			vfx.burst(sv, Vector2.ZERO, Vector2.RIGHT, 2)
	var rest := _logic_stream(4)
	assert_array(first + rest).is_equal(base)  # 로직 줄은 그림을 얼마나 그려도 그대로


func test_changing_vfx_values_does_not_change_the_logic_stream() -> void:
	seed(7)
	VfxRng.seed_for_test(1)
	var a := [randf(), VfxRng.f(), randf(), VfxRng.range_f(0.0, 9.0), randf()]
	seed(7)
	VfxRng.seed_for_test(2)  # 그림 쪽 씨앗만 다르다
	var b := [randf(), VfxRng.f(), randf(), VfxRng.range_f(0.0, 9.0), randf()]
	assert_float(a[0]).is_equal(b[0])
	assert_float(a[2]).is_equal(b[2])
	assert_float(a[4]).is_equal(b[4])
