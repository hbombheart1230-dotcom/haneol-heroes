extends GdUnitTestSuite
## 순신 기술 단계 모습 (사용자 12-10 '단계 발전이 안 보여'): GrowthStep 배열 읽기,
## 단계마다 새 요소가 하나씩 붙는지 (크기만 키우지 않음, 메인 12-10), 칼바람 마지막 파도는 0.4초만 피해.

const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const LEVELS := [0, 1, 3, 6, 9]  # 단계 0~4의 첫 vfx_level

var _top_open := false
var _mode := -1


func before_test() -> void:
	_top_open = SkillGrowthData.top_open
	_mode = SkillGrowthData.mode
	SkillGrowthData.top_open = true
	SkillGrowthData.mode = -1  # 난이도 상한 없이 (보통 3단계 상한은 test_hero_growth)


func after_test() -> void:
	SkillGrowthData.top_open = _top_open
	SkillGrowthData.mode = _mode


func test_reads_stage_cell_and_defaults() -> void:
	var arr := PackedFloat32Array([1.0, 2.0, 3.0])
	assert_float(GrowthStep.k(arr, 0)).is_equal(1.0)
	assert_float(GrowthStep.k(arr, 3)).is_equal(3.0)
	assert_float(GrowthStep.k(arr, 9)).is_equal(3.0)  # 칸이 모자라면 마지막 칸
	assert_float(GrowthStep.k(PackedFloat32Array(), 9, 1.5)).is_equal(1.5)
	assert_int(GrowthStep.n(PackedInt32Array([2, 4]), 1, 0)).is_equal(4)
	assert_int(GrowthStep.n(PackedInt32Array(), 9, 7)).is_equal(7)
	assert_bool(GrowthStep.on(-1, 9)).is_false()
	assert_bool(GrowthStep.on(2, 1)).is_false()
	assert_bool(GrowthStep.on(2, 3)).is_true()


## 단계마다 무언가 하나는 더 붙는다: (켜진 요소 수, 개수 합)이 단계마다 늘어난다.
## 칼바람은 빠진다 (사용자 12-14 '추천' S3: 잔상·얹기 그림 없이 한 장, 강화는 크기·밝기로만 — 아래 따로).
func test_every_stage_adds_an_element() -> void:
	var hero: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var dragon: InkDragonData = load("res://data/heroes/ink_dragon/yi_sun_sin.tres")
	var look: BladeStormLook = load("res://data/heroes/blade_storm/yi_sun_sin.tres")
	var counter: CounterSlashSkill = hero.kit.counter
	var prev := [-1, -1, -1]
	for lv: int in LEVELS:
		var tap := int(GrowthStep.on(dragon.crests_from_stage, lv)) + int(GrowthStep.on(dragon.burst_from_stage, lv)) \
			+ GrowthStep.n(dragon.extra_by_stage, lv, 0)
		var storm_skill: BladeStormSkill = hero.kit.charge
		var storm := int(GrowthStep.on(look.ghost_from_stage, lv)) + int(GrowthStep.on(look.final_x_from_stage, lv)) 			+ _accents_on(look.accents, lv) + _accents_on(look.final_accents, lv) + int(GrowthStep.k(storm_skill.finish_tail_by_stage, lv) > 1.0)
		# 반격은 단계당 하나 (사용자 12-14 '나'): 켜진 얹기 ≤1, 대신 단계마다 새 그림 (가장 늦게 나오는 것의 단계가 오름).
		var shown := _accents_on(counter.accents, lv) + int(GrowthStep.on(counter.dragon_from_stage, lv))
		assert_int(shown).override_failure_message("반격 얹기 %d" % lv).is_less_equal(1)
		var jet := 0
		for a in counter.accents:
			if a.on_at(GrowthStep.stage(lv)):
				jet = maxi(jet, a.from_stage)
		if GrowthStep.on(counter.dragon_from_stage, lv):
			jet = maxi(jet, counter.dragon_from_stage)
		var now := [tap, 0, jet]  # 칼바람 자리는 비움 (S3)
		assert_int(storm).override_failure_message("칼바람 얹기 %d" % lv).is_less_equal(int(GrowthStep.on(look.final_x_from_stage, lv)) + 1)
		for i in [0, 2]:
			assert_int(now[i]).override_failure_message("skill %d level %d: %s -> %s" % [i, lv, prev, now]).is_greater(prev[i])
		prev = now


func test_stage0_not_smaller_than_old_max() -> void:  # 19.1 최대 = 배율 1
	var dragon: InkDragonData = load("res://data/heroes/ink_dragon/yi_sun_sin.tres")
	var hero: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	assert_float(GrowthStep.k(dragon.size_by_stage, 0)).is_greater_equal(1.0)
	assert_float(GrowthStep.k((hero.kit.counter as CounterSlashSkill).jet_by_stage, 0)).is_greater_equal(1.0)


func test_final_wave_harms_only_first_part() -> void:
	var p: Projectile = PROJECTILE_SCENE.instantiate()
	p.lifetime = 0.6
	p.harm_time = 0.4
	p.speed = 0.0
	add_child(p)
	p._physics_process(0.3)
	assert_bool(p.ignore_collisions).is_false()
	assert_float(p.modulate.a).is_equal(1.0)
	p._physics_process(0.2)
	assert_bool(p.ignore_collisions).is_true()  # 0.4초 뒤: 판정 끔
	assert_float(p.modulate.a).is_between(0.4, 0.6)  # 남은 0.2초 동안 옅어짐
	assert_bool(p.is_queued_for_deletion()).is_false()
	p.free()


func test_final_reach_counts_only_harm_part() -> void:  # 물길(피해) 길이도 0.4초 몫만
	var hero: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var s: Variant = hero.kit.charge
	assert_float(s.finish_reach()).is_equal_approx(s.finish_speed * s.finish_harm, 0.01)
	assert_float(s.finish_harm).is_less(s.finish_life)


func test_growth_accents_sit_in_aim_frame() -> void:
	var acc := StageAccent.new()
	acc.from_stage = 2
	acc.vfx = SkillVfxData.new()
	acc.points = PackedVector2Array([Vector2(1, 0), Vector2(0, 1)])
	acc.size_k = 0.5
	var list: Array[StageAccent] = [acc]
	assert_int(StageLookFx.plan_growth(list, 1, Vector2.ZERO, Vector2.UP, 100.0).size()).is_equal(0)
	var out := StageLookFx.plan_growth(list, 2, Vector2(10, 10), Vector2.UP, 100.0)
	assert_int(out.size()).is_equal(2)
	assert_vector(out[0]["pos"]).is_equal_approx(Vector2(10, -90), Vector2.ONE * 0.01)  # 앞 = 겨눈 쪽
	assert_vector(out[1]["pos"]).is_equal_approx(Vector2(-90, 10), Vector2.ONE * 0.01)  # y = 겨눈 쪽의 왼쪽 (위를 겨누면 왼쪽)
	assert_float(out[0]["fit"]).is_equal(50.0)


func _accents_on(list: Array[StageAccent], lv: int) -> int:
	var n := 0
	for a in list:
		n += int(a.on_at(GrowthStep.stage(lv)))
	return n
