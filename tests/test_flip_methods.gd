extends GdUnitTestSuite
## 여러 장 효과 방법 2·3 (12-17): 장 사이 섞기 몫(FlipbookData.mix_at)·타격 칸 시각(hit_time)·성좌진 코드 빛살(StarRayFx)·광개토 걸이.

const WAVE := "res://data/vfx/flipbook/gw_quake_wave.tres"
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


func test_new_sheets_load_and_line_up() -> void:
	for p in [WAVE]:
		var d := load(p) as FlipbookData
		assert_object(d.atlas).is_not_null()
		assert_int(d.count()).is_equal(6)
		assert_bool(d.rotate_with_dir).is_false()  # 위에서 본 바닥: 돌리지 않음
	assert_float((load(WAVE) as FlipbookData).blend).is_greater(0.0)  # 방법 3: 퍼지는 고리는 장 사이 섞기


func test_gwanggaeto_skills_carry_cues() -> void:
	var h := load(GW) as HeroData
	assert_object(h.kit.tap.get("flip_cue")).is_not_null()
	assert_bool("flip_cue" in h.kit.counter).is_false()  # 정복자 옥쇄: 사용자 20.13 '옥쇄는 지금이 좋아' → 한 장 도장으로 고정, 여러 장·시안 지움


func test_star_rays_grow_break_and_clear() -> void:
	var fx := StarRayFx.new()
	VfxRng.seed_for_test(7)
	fx.add(Vector2(100, 100), 120.0)
	assert_int(fx.ray_count()).is_equal(fx.data.rays)
	assert_int(fx.spark_count()).is_equal(fx.data.sparks)
	fx.step(0.05)
	assert_int(fx.ray_count()).is_equal(fx.data.rays)
	fx.step(fx.data.grow + fx.data.break_time)
	assert_int(fx.ray_count()).is_equal(0)
	fx.step(fx.data.spark_life.y)
	assert_int(fx.spark_count()).is_equal(0)
	fx.free()
	VfxRng.reset()


func test_star_rays_differ_per_star() -> void:
	var fx := StarRayFx.new()
	VfxRng.seed_for_test(3)
	fx.add(Vector2.ZERO, 100.0)
	fx.add(Vector2.ZERO, 100.0)
	var n := fx.data.rays
	assert_float(fx._rays[0][2]).is_not_equal(fx._rays[n][2])  # 별마다 각이 달라 복사본처럼 안 보임
	fx.free()
	VfxRng.reset()


## 12-18 무리 끊김 (S20 만주 적 20+): 뇌진격 충격파는 0~2단계 섞기 없는 판, 3단계부터 흐름 섞기 판 — 같은 칸·같은 크기.
func test_quake_wave_blends_only_from_stage_three() -> void:
	var c := (load(GW) as HeroData).kit.tap.get("flip_cue") as FlipbookCue
	assert_int(c.to_stage).is_equal(2)
	assert_float(c.flipbook.blend).is_equal(0.0)
	assert_bool(c.flipbook.wants_shader()).is_true()  # 마름(erode)은 그대로
	var big := c.also[0]
	assert_int(big.from_stage).is_equal(3)
	assert_float(big.flipbook.blend).is_greater(0.0)
	assert_float(big.fit_k).is_equal(c.fit_k)
	assert_object(big.flipbook.atlas).is_same(c.flipbook.atlas)
	assert_float(big.flipbook.length()).is_equal_approx(c.flipbook.length(), 0.001)


## 여러 장 충격파가 새로면 3단계 둘째 고리(같은 때·같은 자리 같은 일)는 빠지고, 지금이면 그대로.
func test_second_quake_ring_yields_to_flipbook() -> void:
	var look := load("res://data/feel/stage_look/gwanggaeto_quake_new.tres") as SkillStageLook
	var second: StageAccent = look.a[2]
	assert_bool(second.flipbook_replaces).is_true()
	FlipbookSwitch.is_on()  # _d 채우기
	var was := FlipbookSwitch._d.on
	FlipbookSwitch._d.on = true
	assert_bool(second.on_at(4)).is_false()
	assert_bool(look.a[0].on_at(4)).is_true()
	FlipbookSwitch._d.on = false
	assert_bool(second.on_at(4)).is_true()
	FlipbookSwitch._d.on = was
