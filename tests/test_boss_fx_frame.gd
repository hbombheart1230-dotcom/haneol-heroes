extends GdUnitTestSuite
## 대장 기술 효과 공통 틀 (사용자 12-15 "적장 스킬 이펙트는 영웅 3단계 급, 어려움·지옥은 4단계 급"): BossFxFrame.
## 등급은 난이도에서, 4단계 비율은 영웅 성장 값에서. 겉모습만 (판정·시간은 대장 데이터 그대로).

const FRAME := "res://data/feel/boss_fx_frame.tres"
## 틀을 건 대장 벌 (묶음마다 늘린다).
const SETS := ["waki_fx", "kurushima_fx", "shimazu_fx"]
const SLOT := EnemyFxSet.Slot


func after_test() -> void:
	SkillGrowthData.mode = -1


func _frame() -> BossFxFrame:
	return load(FRAME) as BossFxFrame


func _fxset(n: String) -> EnemyFxSet:
	return load("res://data/vfx/enemy/%s.tres" % n) as EnemyFxSet


## 벌이 쓰는 휘두름·맞닿음·단계 넘김 그림 (영웅급 칸 포함).
func _arts(fx: EnemyFxSet) -> Array[SkillVfxData]:
	var out: Array[SkillVfxData] = []
	for src: EnemyFxSet in [fx, fx.hero]:
		if src == null:
			continue
		for v: SkillVfxData in src.strike + src.impact + [src.phase, src.hero_mark]:
			if v and not out.has(v):
				out.append(v)
	return out


func test_tier_from_difficulty() -> void:
	var f := _frame()
	assert_int(f.tier(0)).is_equal(3)
	assert_int(f.tier(1)).is_equal(4)
	assert_int(f.tier(2)).is_equal(4)
	assert_int(f.tier(-1)).is_equal(3)  # 난이도 모름 (시험·도구) = 보통


func test_tier_four_ratios_come_from_hero_growth() -> void:
	var g := SkillGrowthData.get_default()
	var r := _frame().ratio(4)
	assert_float(float(r["size"])).is_equal_approx(g.size[4] / g.size[3], 0.0001)
	assert_float(float(r["glow"])).is_equal_approx(g.glow[4] / g.glow[3], 0.0001)
	assert_float(float(_frame().ratio(3)["size"])).is_equal_approx(1.0, 0.0001)
	assert_float(float(r["shake"])).is_equal_approx(g.cast_shake[4], 0.0001)


## 3단계 급 기준: 본 그림 ≥0.7초, 빛 = 틀 값(상한 안), 한 장, 시간 순서 두 단계 이상, 끝 1.4~2.0초.
func test_every_framed_art_meets_tier_three() -> void:
	var f := _frame()
	for n in SETS:
		var fx := _fxset(n)
		assert_object(fx.frame).override_failure_message(n).is_same(f)
		assert_bool(fx.art_under_bodies).override_failure_message(n).is_false()  # 몸 위 (와키 안 A)
		for v in _arts(fx):
			var d := f.staged(v, 3, fx.frame_ramp, fx.ground_tint)
			var tag := "%s %s" % [n, v.resource_path]
			assert_float(d.glow).override_failure_message(tag).is_less_equal(f.glow_cap)
			if f.ink_shadow.a > 0.0:
				assert_bool(d.has_ink_shadow()).override_failure_message(tag).is_true()
			if not v.has_decal():
				continue
			assert_float(d.decal_time).override_failure_message(tag).is_greater_equal(f.main_time)
			assert_int(d.decal_layers).override_failure_message(tag).is_equal(1)
			assert_object(d.stack).override_failure_message(tag).is_not_null()
			var last := 0.0
			for i in d.stack.layers.size():
				assert_float(d.stack.delays[i]).override_failure_message(tag).is_greater(last)
				last = d.stack.delays[i]
			assert_float(BossFxFrame.end_time(d)).override_failure_message(tag).is_between(1.4, 2.0)


## 4단계 급: 빛이 비율만큼 (상한 안), 판정 없는 그림 최소 크기도. 겹 크기는 본 반지름 비율이라 그대로 (등급 배율 한 번만, 판정 밖으로 안 번짐).
func test_tier_four_is_bigger_and_capped() -> void:
	var f := _frame()
	var fx := _fxset("kurushima_fx")
	for v in _arts(fx):
		if not v.has_decal():
			continue
		var a := f.staged(v, 3, fx.frame_ramp, fx.ground_tint)
		var b := f.staged(v, 4, fx.frame_ramp, fx.ground_tint)
		assert_float(b.glow).is_greater(a.glow)
		assert_float(b.glow).is_less_equal(f.glow_cap)
		assert_float(b.stack.sizes[0]).is_equal_approx(a.stack.sizes[0], 0.0001)
		assert_float(b.stack.sizes[0]).is_less_equal(1.0)  # 잔향이 판정 맞춤 초승달 밖으로 안 감
		assert_float(f.free_radius(b, 4)).is_greater(f.free_radius(a, 3))
		assert_object(f.staged(v, 4, fx.frame_ramp, fx.ground_tint)).is_same(b)  # 한 번 만들어 둠


func test_framed_follows_difficulty_and_skips_unframed_sets() -> void:
	var fx := _fxset("waki_fx")
	var v := fx.get_slot(SLOT.IMPACT, EnemyAttackData.Kind.PULL)
	SkillGrowthData.mode = 0
	var normal := EnemyAttackFx.framed(v, fx)
	SkillGrowthData.mode = 2
	var hell := EnemyAttackFx.framed(v, fx)
	assert_object(normal).is_not_same(hell)
	assert_float(hell.glow).is_greater(normal.glow)
	var plain := EnemyFxSet.new()
	assert_object(EnemyAttackFx.framed(v, plain)).is_same(v)


## 바닥 먹 색은 깊은 색 (빨강·금 아님, 밝지 않음).
func test_ground_tint_is_deep_not_red_or_gold() -> void:
	for n in SETS:
		var c := _fxset(n).ground_tint
		assert_float(c.v).override_failure_message(n).is_less(0.35)
		var red := c.s > 0.35 and (c.h < 25.0 / 360.0 or c.h > 335.0 / 360.0)
		var gold := c.h > 35.0 / 360.0 and c.h < 60.0 / 360.0 and c.s > 0.4
		assert_bool(red or gold).override_failure_message(n).is_false()
