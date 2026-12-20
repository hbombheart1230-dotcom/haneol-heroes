extends GdUnitTestSuite
## 정예·중장 기술 효과 틀 (메인 12-17 효과 균형 판, 사용자 승인): 정예 = 영웅 1단계(보통)·2단계(어려움), 중장 = 2·3단계.
## 군대 벌(waegun_fx 등)은 졸병도 쓰므로 벌이 아니라 등급(TierLookData)으로 건다 — 졸병은 틀 없음.


func after_test() -> void:
	SkillGrowthData.mode = -1


func _enemy(path: String) -> EnemyData:
	return load(path) as EnemyData


func test_elite_and_mid_get_tier_frames() -> void:
	var elite := _enemy("res://data/enemies/waegun_captain.tres")
	var mid := _enemy("res://data/enemies/waegun_gunner_captain.tres")
	assert_int(TierLookData.tier(elite)).is_equal(1)
	assert_int(TierLookData.tier(mid)).is_equal(2)
	var fe := EnemyAttackFx.frame_of(elite, elite.attack_fx)
	var fm := EnemyAttackFx.frame_of(mid, mid.attack_fx)
	assert_object(fe).is_not_null()
	assert_object(fm).is_not_null()
	for m in [0, 1, 2]:
		assert_int(fe.tier(m)).is_equal([1, 2, 2][m])
		assert_int(fm.tier(m)).is_equal([2, 3, 3][m])
	assert_int(fe.tier(0, true)).is_equal(1)  # 정예·중장은 필살 등급 올림 없음


func test_grunt_has_no_frame_even_on_shared_army_set() -> void:
	var elite := _enemy("res://data/enemies/waegun_captain.tres")
	var grunt := EnemyData.new()
	grunt.attack_fx = elite.attack_fx
	assert_int(TierLookData.tier(grunt)).is_equal(0)
	assert_object(EnemyAttackFx.frame_of(grunt, grunt.attack_fx)).is_null()
	assert_object(elite.attack_fx.frame).is_null()  # 군대 벌 자체에는 틀을 걸지 않는다


func test_boss_set_frame_wins() -> void:
	var fx := load("res://data/vfx/enemy/waki_fx.tres") as EnemyFxSet
	var boss := EnemyData.new()
	boss.is_boss = true
	assert_object(EnemyAttackFx.frame_of(boss, fx)).is_same(fx.frame)


## 등급이 낮을수록 작고 옅다 (정예 1 < 중장 2 < 대장 3), 같은 그림에서 틀마다 사본이 섞이지 않는다.
func test_tier_frames_scale_below_boss() -> void:
	var elite := _enemy("res://data/enemies/waegun_captain.tres")
	var mid := _enemy("res://data/enemies/waegun_gunner_captain.tres")
	var fx := elite.attack_fx
	var v: SkillVfxData = null
	for a in fx.impact + fx.strike:
		if a and a.has_decal():
			v = a
			break
	assert_object(v).is_not_null()
	var fe := EnemyAttackFx.frame_of(elite, fx)
	var fm := EnemyAttackFx.frame_of(mid, mid.attack_fx)
	var boss := BossFxFrame.data()
	assert_float(fe.free_radius(v, fe.tier(0))).is_less(fm.free_radius(v, fm.tier(0)))
	assert_float(fm.free_radius(v, fm.tier(0))).is_less(boss.free_radius(v, boss.tier(0)))
	var se := EnemyAttackFx.framed(v, fx, fe.tier(0), fe)
	var sm := EnemyAttackFx.framed(v, fx, fe.tier(0), fm)  # 같은 등급 번호라도 다른 틀이면 다른 사본
	assert_object(se).is_not_same(v)
	assert_object(se).is_not_same(sm)
	assert_object(se.stack).is_not_null()  # 잔향 → 바닥 먹 (붓·먹 무게)
	assert_float(se.glow).is_less_equal(fe.glow_cap)


## 정예·중장 틀 값: 빛을 쓰고(어두운 바닥에서 읽히게), 필살 올림 없음.
func test_frames_keep_colour_rules() -> void:
	for p in ["res://data/feel/elite_fx_frame.tres", "res://data/feel/mid_fx_frame.tres"]:
		var f := load(p) as BossFxFrame
		assert_object(f).is_not_null()
		assert_float(f.glow).is_greater(BossFxFrame.data().glow)  # 빛도 쓴다 (사용자 12-17 '먹의 무게는 한계', 어두운 바닥)
		assert_int(f.pilsal_tier).is_equal(0)


## 틀이 올린 빛은 금빛이 아니다 (12-17 메인 금 테 지적): 대장·정예·중장 틀 모두 흰·차가운 빛.
func test_frame_glow_is_not_gold() -> void:
	var elite := _enemy("res://data/enemies/waegun_captain.tres")
	var fx := elite.attack_fx
	for p in ["res://data/feel/boss_fx_frame.tres", "res://data/feel/elite_fx_frame.tres", "res://data/feel/mid_fx_frame.tres"]:
		var f := load(p) as BossFxFrame
		assert_float(f.glow_tint.a).is_greater(0.0)
		for a in fx.impact + fx.strike:
			if a == null or not (a.has_decal() or a.strip):
				continue
			var c := f.staged(a, f.tier(0), null, fx.ground_tint).glow_color
			var gold := c.s > 0.12 and c.h * 360.0 > 25.0 and c.h * 360.0 < 55.0
			assert_bool(gold).override_failure_message("%s %s" % [p, c]).is_false()
