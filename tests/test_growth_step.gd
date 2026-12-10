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
func test_every_stage_adds_an_element() -> void:
	var hero: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var dragon: InkDragonData = load("res://data/heroes/ink_dragon/yi_sun_sin.tres")
	var look: BladeStormLook = load("res://data/heroes/blade_storm/yi_sun_sin.tres")
	var counter: CounterSlashSkill = hero.kit.counter
	var prev := [-1, -1, -1]
	for lv: int in LEVELS:
		var tap := int(GrowthStep.on(dragon.crests_from_stage, lv)) + int(GrowthStep.on(dragon.burst_from_stage, lv)) \
			+ GrowthStep.n(dragon.extra_by_stage, lv, 0)
		var storm := GrowthStep.n(look.streaks_by_stage, lv, 0) + GrowthStep.n(look.final_pairs_by_stage, lv, 1)
		var jet := GrowthStep.n(counter.jet_forks_by_stage, lv, 0)
		var now := [tap, storm, jet]
		for i in 3:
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

