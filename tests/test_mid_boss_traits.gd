extends GdUnitTestSuite
## 중간 우두머리 성질 (B3, 어려움 1·지옥 2): 갈래 가르기, 뽑기(겹침 없음·제어 하나·판 고정), 사본에만 입히기, 발 묶는 화살·버팀, 부르기.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const POOL := "res://data/enemies/traits/mid_boss_traits.tres"
const MELEE := ["waegun_captain", "elite_warrior_captain", "jurchen_elite_captain", "cc_mantis_captain", "waegun_elite", "jurchen_elite"]
const RANGED := ["waegun_gunner_captain", "khitan_bow_captain", "jurchen_bow_captain", "cc_hopper_captain"]
const SUMMONER := ["khitan_shaman", "waegun_drummer", "jurchen_horn", "cc_beetle_drummer"]


func after_test() -> void:
	AttackTokens.clear()
	Feedback.instance = null


func _d(id: String) -> EnemyData:
	return load("res://data/enemies/%s.tres" % id) as EnemyData


func _trait(id: String) -> MidBossTraitData:
	return load("res://data/enemies/traits/%s.tres" % id) as MidBossTraitData


func test_roles_of_every_mid_boss() -> void:
	for id in MELEE:
		assert_str(String(MidBossTraits.role_of(_d(id), load(POOL)))).override_failure_message(id).is_equal("melee")
	for id in RANGED:
		assert_str(String(MidBossTraits.role_of(_d(id), load(POOL)))).override_failure_message(id).is_equal("ranged")
	for id in SUMMONER:
		assert_str(String(MidBossTraits.role_of(_d(id), load(POOL)))).override_failure_message(id).is_equal("summoner")


func test_pool_labels_are_korean_and_each_role_has_two_plus() -> void:
	var pool := load(POOL) as MidBossTraitPool
	for role in [&"melee", &"ranged", &"summoner"]:
		assert_int(pool.of(role).size()).is_greater_equal(2)
		for t in pool.of(role):
			assert_bool(t.label != "" and not t.label.to_lower().contains("a")).is_true()


func test_pick_never_two_controls_and_no_repeats() -> void:
	var a := MidBossTraitData.new()
	a.control = true
	var b := MidBossTraitData.new()
	b.control = true
	var c := MidBossTraitData.new()
	var list: Array[MidBossTraitData] = [a, b, c]
	for s in 40:
		var r := RandomNumberGenerator.new()
		r.seed = s
		var got := MidBossTraits.pick(list, 2, r)
		assert_int(got.size()).is_equal(2)
		assert_bool(got.has(c)).is_true()  # 제어 둘은 안 되니 나머지 하나는 늘 c
		assert_bool(got[0] != got[1]).is_true()


func test_off_by_default_and_fixed_within_a_run() -> void:
	var off := MidBossTraits.new(load(POOL), 0, 1)
	assert_int(off.pick_for(_d("waegun_captain")).size()).is_equal(0)
	var on := MidBossTraits.new(load(POOL), 2, 7)
	var first := on.pick_for(_d("waegun_captain"))
	assert_int(first.size()).is_equal(2)
	for i in 5:
		assert_array(on.pick_for(_d("waegun_captain"))).is_equal(first)


func test_apply_changes_only_the_copy() -> void:
	var src := _d("waegun_captain")
	var before := src.attack.follow_up
	var nd := MidBossTraits.apply(src, [_trait("trip")] as Array[MidBossTraitData])
	assert_object(src.attack.follow_up).is_same(before)  # 원본 그대로
	assert_object(nd).is_not_same(src)
	assert_int(nd.attack.follow_up.kind).is_equal(EnemyAttackData.Kind.PULL)
	var gun := MidBossTraits.apply(_d("waegun_gunner_captain"), [_trait("binding_arrow"), _trait("volley")] as Array[MidBossTraitData])
	var links := MidBossTraits._links(gun.patterns[0])
	assert_float(links.back().hit_slow).is_less(1.0)  # 마지막 한 발만
	assert_float(links[0].hit_slow).is_equal(1.0)
	for l in links:
		assert_bool(l.volley).is_true()
	assert_float(_d("waegun_gunner_captain").patterns[0].hit_slow).is_equal(1.0)


## 이어치기 성질 둘(발 걸기 + 한 발 더): 공격 하나에 고리 하나, 여러 공격에 돌아가며. 성질 자원 자체는 그대로 (12-25).
func test_two_follow_up_traits_take_turns_without_touching_trait_data() -> void:
	var nd := MidBossTraits.apply(_d("myeong_inferno"), [_trait("trip"), _trait("one_more_step")] as Array[MidBossTraitData])
	var kinds := {}
	for a in nd.patterns:
		var links := MidBossTraits._links(a)
		assert_int(links.filter(func(x: EnemyAttackData) -> bool: return TraitLink.is_link(x)).size()).is_less_equal(1)
		if TraitLink.is_link(links.back()):
			kinds[int(links.back().kind)] = true
	assert_array(kinds.keys()).contains([int(EnemyAttackData.Kind.PULL), int(EnemyAttackData.Kind.CHARGE)])
	assert_object(_trait("trip").follow_up.follow_up).is_null()
	assert_bool(_trait("trip").follow_up.has_meta(TraitLink.META)).is_false()
	assert_bool(_trait("trip").follow_up.chain_restart).is_false()


func test_summoner_calls_twice_as_often_and_drum_keeps_numbers() -> void:
	var src := _d("khitan_shaman")
	var nd := MidBossTraits.apply(src, [_trait("call_twice"), _trait("drum_volley")] as Array[MidBossTraitData])
	assert_float(nd.boss_feel.summon_every).is_equal_approx(src.boss_feel.summon_every * 0.5, 0.001)
	assert_object(nd.aura).is_same(src.aura)  # 북 박자는 속도를 올리지 않는다 (사용자 결정: 수치 그대로, 때만 맞춤)
	assert_object(_trait("drum_volley").drum_volley).is_not_null()
	assert_float(src.boss_feel.summon_every).is_equal(15.0)


func test_spawner_puts_traits_on_mid_boss_with_label() -> void:
	var p: Player = auto_free(Player.new())
	add_child(p)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = p
	add_child(sp)
	sp.set_physics_process(false)
	sp.elite_data = _d("waegun_captain")  # 근접 대장은 정예 길(변종 + 성질)로 나온다
	sp.mid_traits = MidBossTraits.new(load(POOL), 1, 3)
	for id in ["waegun_captain", "waegun_gunner_captain"]:  # 근접(정예 길) · 원거리(중간 보스 길)
		var e := sp.spawn_elite(Vector2(200, 0), _d(id))
		assert_object(e).override_failure_message(id).is_not_null()
		assert_str(String(e.get_meta(&"trait_label", ""))).override_failure_message(id).is_not_empty()
		assert_object(e.data).is_not_same(_d(id))
	sp.mid_traits = null
	var plain := sp.spawn_elite(Vector2(-200, 0), _d("waegun_gunner_captain"))
	assert_object(plain.data).is_same(_d("waegun_gunner_captain"))
	assert_str(String(plain.get_meta(&"trait_label", ""))).is_empty()


func test_binding_arrow_slows_and_respects_guard() -> void:
	var p: Player = auto_free(Player.new())
	add_child(p)
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SHOOT
	d.hit_slow = 0.6
	d.hit_slow_time = 0.8
	var a: EnemyArrow = auto_free(EnemyArrow.new())
	a.setup(p, Vector2.ZERO, d)
	a.shooter = RefCounted.new()
	a.on_hit()  # 맞은 뒤 처리 (맞힘 판정 자체는 기존 시험)
	assert_float(p._swing_left).is_greater(0.0)
	p._swing_left = 0.0
	var b: EnemyArrow = auto_free(EnemyArrow.new())
	b.setup(p, Vector2.ZERO, d)
	b.shooter = RefCounted.new()  # 다른 적: 버팀 중이라 안 느려짐
	b.on_hit()
	assert_float(p._swing_left).is_equal(0.0)


class _Rc:
	extends RefCounted
	var difficulty_level := -1
	var stage: StageTheme


class _StageMain:  # StageApply.stage가 읽는 main 칸만
	extends Node
	var run_config: Object = null
	var player: Player = null
	var spawner: EnemySpawner = null
	var breakables: Node = null
	var hud: Node = null
	var difficulty: DifficultyCurve = null


class _Main:
	extends RefCounted
	var run_config: Object = null


func test_difficulty_level_sets_trait_count() -> void:
	# 난이도 틀(B1)의 RunConfig.difficulty_level을 읽는다: 칸이 없거나 음수면 보통, 0 보통·1 어려움·2 지옥.
	var m := _Main.new()
	assert_int(MidBossTraits.level_of(m)).is_equal(0)
	m.run_config = RunConfig.new()  # 판 시작 전(-1, 고른 난이도를 아직 안 채움)은 보통
	assert_int(MidBossTraits.level_of(m)).is_equal(0)
	var rc := _Rc.new()
	m.run_config = rc
	assert_int(MidBossTraits.level_of(m)).is_equal(0)
	assert_object(MidBossTraits.for_level(0)).is_null()
	rc.difficulty_level = 1
	var hard := MidBossTraits.for_level(MidBossTraits.level_of(m))
	assert_int(hard.count).is_equal(1)
	assert_object(MidBossTraits.for_level(1, hard)).is_same(hard)  # 다시 불러도 판 고정 그대로
	rc.difficulty_level = 2
	assert_int(MidBossTraits.for_level(SmartsLadder.get_default().smarts(MidBossTraits.level_of(m), 0), hard).count).is_equal(3)  # 지옥 1칸 = 똑똑함 3 (사다리 '다')
	assert_int(MidBossTraits.for_level(9).count).is_equal(3)  # 표 끝을 넘으면 마지막 값
	assert_array(Array((load(POOL) as MidBossTraitPool).count_by_level)).is_equal([0, 1, 2, 3, 3, 3])  # 똑똑함 단계 0~5 (사다리 2026-12-01)


func test_stage_apply_hands_traits_to_spawner_by_level() -> void:
	# 진짜 RunConfig.difficulty_level (난이도 틀 B1)과 난이도 데이터(보통·어려움·지옥의 level)로.
	var m: _StageMain = auto_free(_StageMain.new())
	m.spawner = auto_free(EnemySpawner.new())
	var rc := RunConfig.new()
	rc.difficulty_level = (load("res://data/difficulty/normal.tres") as DifficultyData).level
	m.run_config = rc
	var st := StageTheme.new()
	StageApply.stage(m, st)
	assert_object(m.spawner.mid_traits).is_null()
	rc.difficulty_level = (load("res://data/difficulty/hard.tres") as DifficultyData).level
	StageApply.stage(m, st)
	assert_int(m.spawner.mid_traits.count).is_equal(2)  # 어려움 1칸 = 똑똑함 2 (사다리 '가')
	rc.difficulty_level = (load("res://data/difficulty/hell.tres") as DifficultyData).level
	StageApply.stage(m, st)
	assert_int(m.spawner.mid_traits.count).is_equal(3)  # 지옥 1칸 = 똑똑함 3 (사다리 '다')
	var first: MidBossTraits = m.spawner.mid_traits
	StageApply.stage(m, st)  # 다음 판 (begin_run이 같은 장면에서 다시 입힘): 새로 뽑는다
	assert_object(m.spawner.mid_traits).is_not_same(first)


func test_stand_firm_raises_elite_armor_and_boss_gauge() -> void:
	# 버티기는 비틀거림만: 정예(근접 대장)는 갑옷, 우두머리 급은 휘청 막대가 커진다 (체력·공격은 그대로).
	var firm := load("res://data/enemies/traits/stand_firm.tres") as MidBossTraitData
	var t: Array[MidBossTraitData] = [firm]
	var ai := EnemyAIData.new()
	ai.elite_armor_frac = 0.3
	ai.boss_stagger_frac = 0.3
	for tier in [HitReaction.Tier.ELITE, HitReaction.Tier.BOSS]:
		var e: Enemy = auto_free(Enemy.new())
		e.poise = EnemyPoise.new(tier, 1000, ai)
		var before := maxf(e.poise.armor_max, e.poise.gauge_max)
		assert_float(before).is_greater(0.0)
		MidBossTraits.after_spawn(e, t)
		assert_float(maxf(e.poise.armor_max, e.poise.gauge_max)).override_failure_message(str(tier)).is_equal_approx(before * firm.poise_mult, 0.01)
		if tier == HitReaction.Tier.ELITE:
			assert_float(e.poise.armor).is_equal_approx(e.poise.armor_max, 0.01)  # 처음엔 가득
	assert_float(firm.poise_mult).is_greater(1.0)


func test_binding_arrow_after_shooter_is_gone() -> void:
	# 쏜 대장이 먼저 쓰러져 지워져도, 날아가던 화살은 오류 없이 느리게 한다.
	var p: Player = auto_free(Player.new())
	add_child(p)
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SHOOT
	d.hit_slow = 0.6
	d.hit_slow_time = 0.8
	var a: EnemyArrow = auto_free(EnemyArrow.new())
	a.setup(p, Vector2.ZERO, d)
	var gone := Node.new()
	a.shooter = gone
	gone.free()
	a.on_hit()
	assert_float(p._swing_left).is_greater(0.0)
