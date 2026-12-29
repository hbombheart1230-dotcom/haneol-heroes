extends GdUnitTestSuite
## 모으기 칸의 모습 (사용자 2026-12-29 "기모으는 차이가 없는데?"): 1칸은 그대로, 2칸과 다 모음은 놓자마자와 모으는 동안 모두 갈린다.
## 피해·범위·때는 그대로 (그림 값만).

const HEROES := ["gwanggaeto", "sejong", "shin_saimdang"]


func after_test() -> void:
	Feedback.instance = null


func _kit(id: String) -> SkillDef:
	return (load("res://data/heroes/%s.tres" % id) as HeroData).kit.charge


func _feedback() -> Feedback:
	var f: Feedback = auto_free(Feedback.new())
	f.camera = auto_free(Camera2D.new())
	add_child(f.camera)
	f.fx = auto_free(FxLayer.new())
	add_child(f.fx)
	f.sfx_enabled = false
	add_child(f)
	return f


## 2칸이 차는 순간 터짐이 한 번, 그 뒤 고리는 커진 채 머물고 다 차면 더 크다. 1칸은 예전 그대로.
func test_the_ring_stays_grown_from_the_second_step() -> void:
	for id: String in HEROES:
		var f := _feedback()
		var m := ChargeMarker.new((load("res://data/heroes/%s.tres" % id) as HeroData).charge_marker)
		m.tick(0.016, true, 0.4, Vector2.ZERO, 1, 3)
		assert_float(m._grown).override_failure_message(id).is_equal(1.0)
		assert_int(f.decals.count()).override_failure_message(id).is_equal(0)
		m.tick(0.016, true, 0.7, Vector2.ZERO, 2, 3)
		var two := m._grown
		assert_float(two).override_failure_message(id).is_greater(1.15)
		assert_int(f.decals.count()).override_failure_message(id).is_equal(1)
		m.tick(0.5, true, 0.9, Vector2.ZERO, 2, 3)
		assert_float(m._grown).override_failure_message(id).is_equal(two)
		assert_int(f.decals.count()).override_failure_message(id + " 한 번만").is_less_equal(1)
		m.tick(0.016, true, 1.0, Vector2.ZERO, 3, 3)
		assert_float(m._grown).override_failure_message(id).is_greater(two)
		m.tick(0.016, false, 0.0, Vector2.ZERO)
		m.tick(0.016, true, 0.1, Vector2.ZERO, 0, 3)
		assert_float(m._grown).override_failure_message(id + " 다음 모으기는 처음부터").is_equal(1.0)


func test_the_small_burst_leaves_the_full_one_alone() -> void:
	var full: SkillVfxData = (load("res://data/heroes/sejong.tres") as HeroData).charge_marker.full_vfx
	var was := full.decal_size
	var pop := ChargeMarker.pop_vfx(full, 0.5)
	assert_float(pop.decal_size).is_equal_approx(was * 0.5, 0.01)
	assert_float(full.decal_size).is_equal(was)


## 낙뢰: 1칸은 보통 굵기, 2칸은 첫 줄기부터 굵고 끝 줄기가 더 굵다. 어느 것도 끝 큰 벼락(기둥)보다 가늘다.
func test_the_bolts_grow_with_the_step() -> void:
	var l := _kit("gwanggaeto") as LightningSkill
	for i in 6:
		assert_float(l.strike_k(i, 6, 0.34)).is_equal(1.0)
	assert_float(l.strike_k(0, 11, 0.67)).is_greater(1.2)
	assert_float(l.strike_k(5, 11, 0.67)).is_equal(1.0)
	assert_float(l.strike_k(10, 11, 0.67)).is_greater(l.strike_k(0, 11, 0.67))
	assert_float(l.strike_k(0, 17, 1.0)).is_greater(l.strike_k(0, 11, 0.67))
	for v in l.first_by_stage + l.end_by_stage:
		assert_float(v * 9.5).is_less(46.0 * l.big_thick * 0.6)  # 줄기 반 굵기 9.5, 기둥 46 (gw_bolt half_px)


## 성좌진: 별비가 칸마다 굵어진다. 1칸은 그대로.
func test_the_star_rain_thickens_with_the_step() -> void:
	var s := _kit("sejong") as ConstellationSkill
	var ctx := SkillContext.new()
	assert_vector(StarShower.new(s, ctx, 0.34).look).is_equal(Vector2.ONE)
	var two := StarShower.new(s, ctx, 0.67).look
	var full := StarShower.new(s, ctx, 1.0).look
	assert_float(two.x * two.y).is_greater(1.3)
	assert_float(full.x * full.y).is_greater(two.x * two.y * 1.2)


## 화폭: 먹 고리의 획이 칸마다 하나씩 는다. 1칸은 그대로.
func test_the_rim_gains_a_stroke_each_step() -> void:
	var c := _kit("shin_saimdang") as CanvasSkill
	var got: Array = []
	for v: float in [0.1, 0.34, 0.67, 1.0]:
		got.append(int(c._stage_val(c.rim_by_stage, v, 0.0)))
	assert_array(got).is_equal([0, 0, 1, 2])
	assert_float(c.final_again).is_greater(0.0)
	assert_float(CanvasSkill.FLASH_OUT).is_greater(1.05)
