extends GdUnitTestSuite
## 여러 장 효과 방법 2·3 (12-17): 장 사이 섞기 몫(FlipbookData.mix_at)·타격 칸 시각(hit_time)·광개토 걸이.

const GW := "res://data/heroes/gwanggaeto.tres"


func _fb(blend: float) -> FlipbookData:
	var d := FlipbookData.new()
	d.hframes = 3
	d.vframes = 2
	d.fps = 10.0
	d.blend = blend
	return d


func test_mix_off_is_zero() -> void:
	var d := _fb(0.0)
	assert_float(d.mix_at(0.09, 0)).is_equal(0.0)


func test_mix_ramps_in_last_part_of_frame() -> void:
	var d := _fb(0.5)  # 칸 0.1초, 끝 절반 동안 다음 칸으로
	assert_float(d.mix_at(0.02, 0)).is_equal(0.0)
	assert_float(d.mix_at(0.075, 0)).is_equal_approx(0.5, 0.001)
	assert_float(d.mix_at(0.0999, 0)).is_greater(0.95)


func test_mix_never_on_last_frame() -> void:
	var d := _fb(1.0)
	assert_float(d.mix_at(0.58, 5)).is_equal(0.0)


func test_hit_time_is_hit_frame_start() -> void:
	var d := _fb(0.0)
	d.holds = PackedFloat32Array([1, 2, 1])
	d.hit_frames = PackedInt32Array([2])
	assert_float(d.hit_time()).is_equal_approx(0.3, 0.0001)
	d.hit_frames = PackedInt32Array()
	assert_float(d.hit_time()).is_equal(0.0)


func test_gwanggaeto_skills_carry_cues() -> void:
	var h := load(GW) as HeroData
	assert_object(h.kit.tap.get("flip_cue")).is_null()  # 뇌진격 충격파 여러 장: 사용자 20.13 '가' 지진으로 바꾸며 뺌 (12-18)
	assert_bool("flip_cue" in h.kit.counter).is_false()  # 정복자 옥쇄: 사용자 20.13 '옥쇄는 지금이 좋아' → 한 장 도장으로 고정, 여러 장·시안 지움


## 뇌진격 '지진' (사용자 20.13 '가', 12-18): 단계 성장은 갈래 수·길이만, 고르지 않은 갈래, 곁가지는 늦게 그어진다.
func test_quake_earth_grows_by_branches_and_length() -> void:
	var d := ((load(GW) as HeroData).kit.tap as QuakeSkill).earth
	assert_object(d.crack_tex).is_not_null()
	assert_object(d.slam_tex).is_not_null()
	var low := QuakeEarthFx.plan(d, 0, 200.0, 11)
	var top := QuakeEarthFx.plan(d, 4, 200.0, 11)
	assert_int(_mains(top)).is_greater(_mains(low))
	assert_float(_far(top)).is_greater(_far(low) * 0.95)
	var lens := []
	for p in top:
		if float(p["at"]) == 0.0:
			lens.append((p["pts"] as PackedVector2Array)[-1].length())
		else:
			assert_float(float(p["at"])).is_greater(0.0)  # 곁가지는 본 갈래가 거기 닿은 뒤
	assert_float(lens.max() - lens.min()).is_greater(20.0)  # 고르지 않은 길이


func _mains(paths: Array) -> int:
	return paths.filter(func(p: Dictionary) -> bool: return float(p["at"]) == 0.0).size()


func _far(paths: Array) -> float:
	var m := 0.0
	for p in paths:
		m = maxf(m, (p["pts"] as PackedVector2Array)[-1].length())
	return m
