extends GdUnitTestSuite
## 적장 머리 (메인 12-10, 19.2): CommanderBrain 꼴별 읽기 성질·공정함 상한, HeroThreat 자리 다리, CommanderSidestep 방향.


func after_test() -> void:
	CommanderBrain.override = null


func _atk(kind: int) -> EnemyAttackData:
	var a := EnemyAttackData.new()
	a.kind = kind
	a.windup = 0.8
	a.damage = 10
	return a


func _enemy(kind: int, elite: bool, mid: bool = false, boss: bool = false) -> Enemy:
	var e: Enemy = auto_free(Enemy.new())
	e.data = EnemyData.new()
	e.data.is_elite = elite
	e.data.is_boss = boss
	if mid:
		e.data.boss_feel = BossFeelData.new()
	e.data.attack = _atk(kind)
	e.attack = EnemyAttack.new(e.data.attack)
	e.ai_seed = 7
	return e


func _kinds(list: Array[EnemyTraitData]) -> Array:
	return list.map(func(t: EnemyTraitData) -> int: return int(t.kind))


func test_shape_by_attack_list() -> void:
	assert_int(CommanderBrain.shape_of_list([_atk(EnemyAttackData.Kind.SHOOT)])).is_equal(CommanderBrain.Shape.SHOOTER)
	assert_int(CommanderBrain.shape_of_list([_atk(EnemyAttackData.Kind.SLAM), _atk(EnemyAttackData.Kind.CHARGE)])).is_equal(CommanderBrain.Shape.CHARGER)
	assert_int(CommanderBrain.shape_of_list([_atk(EnemyAttackData.Kind.CONE)])).is_equal(CommanderBrain.Shape.MELEE)


## 보통부터 켜짐: 정예·중간 우두머리는 꼴에 맞는 셋, 졸병·우두머리는 없음.
func test_traits_by_shape_and_tier() -> void:
	var none: Array[EnemyTraitData] = []
	var melee := CommanderBrain.traits_for(_enemy(EnemyAttackData.Kind.SLAM, true), none)
	assert_array(_kinds(melee)).contains_exactly_in_any_order([EnemyTraitData.Kind.DASH_END, EnemyTraitData.Kind.PUNISH_CHARGE, EnemyTraitData.Kind.BACKSTAB])
	var shooter := CommanderBrain.traits_for(_enemy(EnemyAttackData.Kind.SHOOT, true, true), none)
	assert_array(_kinds(shooter)).contains_exactly_in_any_order([EnemyTraitData.Kind.DASH_END, EnemyTraitData.Kind.PUNISH_CHARGE, EnemyTraitData.Kind.LEAD_SHOT])
	var charger := CommanderBrain.traits_for(_enemy(EnemyAttackData.Kind.CHARGE, true), none)
	assert_array(_kinds(charger)).contains(EnemyTraitData.Kind.BLOCK_PATH)
	assert_array(CommanderBrain.traits_for(_enemy(EnemyAttackData.Kind.SLAM, false), none)).is_empty()
	assert_array(CommanderBrain.traits_for(_enemy(EnemyAttackData.Kind.SLAM, true, true, true), none)).is_empty()


## 자료에 같은 종류가 있으면 붙이지 않는다; 쫓는 꼴이 아니면 움직임 성질 뺌; 끄면 없음.
func test_traits_dedupe_style_and_toggle() -> void:
	var e := _enemy(EnemyAttackData.Kind.SLAM, true)
	var lead := EnemyTraitData.new()
	lead.kind = EnemyTraitData.Kind.PUNISH_CHARGE
	var have: Array[EnemyTraitData] = [lead]
	assert_array(_kinds(CommanderBrain.traits_for(e, have))).not_contains([EnemyTraitData.Kind.PUNISH_CHARGE])
	e.data.behaviour = EnemyBehaviourData.new()
	e.data.behaviour.style = EnemyBehaviourData.Style.HOP
	var none: Array[EnemyTraitData] = []
	assert_array(_kinds(CommanderBrain.traits_for(e, none))).not_contains([EnemyTraitData.Kind.BACKSTAB])
	var d := CommanderBrain.data().duplicate() as CommanderBrainData
	d.reads_on = false
	CommanderBrain.override = d
	assert_array(CommanderBrain.traits_for(e, none)).is_empty()


## 공정함: 반응 0.25~0.45초 (정해진 값), 예고 하나면 안 놓침, 많아도 상한 0.8.
func test_fairness_caps() -> void:
	var d := CommanderBrain.data()
	for n in 50:
		var r := CommanderBrain.react_time(3, n, d)
		assert_float(r).is_between(0.25, 0.45)
		assert_float(CommanderBrain.react_time(3, n, d)).is_equal(r)
		assert_bool(CommanderBrain.misses(3, n, 1, d)).is_false()
	var missed := 0
	for n in 400:
		missed += int(CommanderBrain.misses(5, n, 30, d))
	assert_int(missed).is_between(260, 380)  # 상한 0.8 근처


## 적장이 아니면 예전 그대로 바로 본다; 적장은 반응 시간 전엔 못 본다.
func test_sees_waits_for_reaction() -> void:
	var grunt := _enemy(EnemyAttackData.Kind.SLAM, false)
	assert_bool(CommanderBrain.sees(grunt, &"k", true)).is_true()
	var e := _enemy(EnemyAttackData.Kind.SLAM, true)
	EnemyAttack.clock = func() -> float: return 10.0
	assert_bool(CommanderBrain.sees(e, &"k", true)).is_false()
	var t := 10.0
	for i in 10:  # 매 틀 보는 중 (끊기면 새 계기)
		t += 0.05
		EnemyAttack.clock = func() -> float: return t
		CommanderBrain.sees(e, &"k", true)
	assert_bool(CommanderBrain.sees(e, &"k", true)).is_true()
	assert_bool(CommanderBrain.sees(e, &"k", false)).is_false()
	assert_bool(e.has_meta(&"k")).is_false()
	EnemyAttack.clock = Callable()


## 바빴던 사이(보는 사이 끊김) 새 계기는 다시 반응한다 — 옛 계기의 반응을 물려받지 않음 (검토 12-10).
func test_gap_means_new_cue_and_late_by() -> void:
	var e := _enemy(EnemyAttackData.Kind.SLAM, true)
	EnemyAttack.clock = func() -> float: return 10.0
	CommanderBrain.react_left(e, &"d")
	var m: Array = e.get_meta(&"d")
	assert_float(CommanderBrain.late_by(e, &"d", 10.0)).is_equal_approx(float(m[1]), 0.001)
	assert_float(CommanderBrain.late_by(e, &"d", 11.0)).is_equal(0.0)
	EnemyAttack.clock = func() -> float: return 12.0
	assert_float(CommanderBrain.react_left(e, &"d")).is_greater(0.0)
	assert_float(float((e.get_meta(&"d") as Array)[0])).is_equal(12.0)
	EnemyAttack.clock = Callable()


func test_lead_error_rotates_only_lead() -> void:
	var v := SmartMoves.shot_lead(Vector2(100, 0), 1.0, 0.0, 0.0, 1.0, 500.0, 20.0)
	assert_float(rad_to_deg(v.angle())).is_equal_approx(20.0, 0.01)
	assert_float(v.length()).is_equal_approx(100.0, 0.01)


func test_hero_threat_area_from_skill() -> void:
	assert_float(HeroThreat.radius_of(SkillDef.new())).is_equal(HeroThreat.DEFAULT_RADIUS)
	var storm := BladeStormSkill.new()
	assert_float(HeroThreat.radius_of(storm)).is_equal(storm.radius)
	assert_float(HeroThreat.time_of(storm)).is_equal(storm.cut_time.y)


func test_sidestep_dir_out_of_area_away_from_hero() -> void:
	assert_vector(CommanderSidestep.step_dir(Vector2(500, 0), Vector2.ZERO, 200.0, Vector2.ZERO)).is_equal(Vector2.ZERO)
	var d := CommanderSidestep.step_dir(Vector2(100, 0), Vector2.ZERO, 200.0, Vector2(0, 0))
	assert_vector(d).is_equal_approx(Vector2.RIGHT, Vector2(0.01, 0.01))


## 보통은 비켜서지 않는다 (치는 맛), 어려움부터.
func test_no_sidestep_on_normal() -> void:
	var d := CommanderBrain.data()
	assert_int(d.sidestep_from_mode).is_greater_equal(1)
	var e := _enemy(EnemyAttackData.Kind.SLAM, true)
	e.difficulty_mode = 0
	var p: Player = auto_free(Player.new())
	p.set_meta(HeroThreat.AREA, [0.0, Vector2.ZERO, 300.0, 99.0])
	assert_vector(CommanderSidestep.steer(e, p, Vector2(5, 0), d)).is_equal(Vector2(5, 0))
