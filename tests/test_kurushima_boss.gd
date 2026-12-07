extends GdUnitTestSuite
## 명량 우두머리 구루시마 미치후사 (feel/kurushima-boss, 설계 kurushima_boss_12-03.md).
## 한산 v4 교훈 "쏠 때 서 있는 과녁": 모든 사격(이어치기 안까지)은 겨누며 움직이고(kite > 0) 회복이 짧다(≤ 0.4).
## 보통은 고정(뽑기 0), 제어는 닻줄 올가미 하나(예고 ≥ 0.8, 묶기 ≤ 1, 내닫기로 풀림), 어려움+ 뽑기 넷은 바탕과 금지 짝이 없다.

const BOSS := "res://data/enemies/myeongnyang_kurushima.tres"
const POOL := "res://data/enemies/draw/myeongnyang_pool.tres"
const DIR := "res://data/enemies/draw/myeongnyang/%s.tres"
## 쏠 때 서 있지 않음 (R1·R2): 겨누는 동안 뒷걸음, 쏜 뒤 회복 상한.
const SHOT_RECOVERY_MAX := 0.4


func after_test() -> void:
	BossSim.reset_globals()


## 우두머리가 쓸 수 있는 모든 공격 (바탕·단계·지옥 단계·뽑기 묶음, 이어치기까지 펼쳐서).
static func all_attacks(d: EnemyData) -> Array[EnemyAttackData]:
	var lists: Array = [d.patterns]
	for ph in d.phases:
		lists.append(ph.patterns)
	if d.boss_feel.extra_phase:
		lists.append(d.boss_feel.extra_phase.patterns)
	lists.append(d.boss_feel.draw_pool.skills)
	var out: Array[EnemyAttackData] = []
	for l in lists:
		for a: EnemyAttackData in l:
			var x := a
			while x and not out.has(x):
				out.append(x)
				x = x.follow_up
	return out


func test_every_shot_moves_while_aiming_and_recovers_fast() -> void:
	var d := load(BOSS) as EnemyData
	var shots := all_attacks(d).filter(func(a: EnemyAttackData) -> bool: return a.kind == EnemyAttackData.Kind.SHOOT)
	assert_int(shots.size()).is_greater_equal(4)  # 뱃전 활 셋 + 물러나며 세 발
	for a: EnemyAttackData in shots:
		assert_float(a.kite_while_aiming).override_failure_message("shot stands still while aiming").is_greater(0.0)
		assert_float(a.recovery).override_failure_message("shot recovery %.2f" % a.recovery).is_less_equal(SHOT_RECOVERY_MAX)
		assert_float(a.projectile_speed).is_between(650.0, 900.0)  # 적 탄 속도 규칙 (test_hades_move)


func test_free_bow_is_answered_by_the_sword_and_never_fires_up_close() -> void:
	var d := load(BOSS) as EnemyData
	var free_shots := d.patterns.filter(func(a: EnemyAttackData) -> bool: return a.kind == EnemyAttackData.Kind.SHOOT)
	for ph in d.phases:
		free_shots.append_array(ph.patterns.filter(func(a: EnemyAttackData) -> bool: return a.kind == EnemyAttackData.Kind.SHOOT))
	assert_int(free_shots.size()).is_greater_equal(2)
	for a: EnemyAttackData in free_shots:  # 스스로 고르는 활: 붙으면 안 쏘고(R4), 쏜 뒤 근접 이어치기(R3)
		assert_float(a.min_range).is_greater_equal(280.0)
		assert_object(a.follow_up).is_not_null()
		assert_bool(a.follow_up.kind != EnemyAttackData.Kind.SHOOT).is_true()
		assert_float(a.follow_gap).is_between(0.3, 0.7)


func test_normal_is_fixed_with_one_fair_control() -> void:
	var d := load(BOSS) as EnemyData
	var pool := d.boss_feel.draw_pool
	assert_object(pool).is_equal(load(POOL))
	assert_int(BossDraw.draws_for(pool, 0)).is_equal(0)
	assert_int(BossDraw.draws_for(pool, 1)).is_equal(1)
	assert_int(BossDraw.draws_for(pool, 2)).is_equal(2)
	assert_object(BossDraw.apply(d, 5)).is_same(d)  # 보통: 사본 없이 그대로
	var controls := all_attacks(d).filter(func(a: EnemyAttackData) -> bool: return "control" in a.draw_tags)
	assert_int(controls.size()).is_greater_equal(1)
	for c: EnemyAttackData in controls:  # 닻줄 올가미 (바탕·지옥판)
		assert_int(c.kind).is_equal(EnemyAttackData.Kind.THRUST)
		assert_float(c.windup).is_greater_equal(0.8)
		assert_float(c.root_time).is_between(0.01, 1.0)
		assert_str(c.draw_name).is_empty()  # 바탕 장치: 뽑기로 치지 않음
		assert_float(c.follow_up.windup).is_greater(c.root_time)  # 묶인 채 맞지 않는다: 이어 쏘기 예고가 묶기보다 길다
	for s: EnemyAttackData in pool.skills:
		assert_bool("control" in s.draw_tags).is_false()


func test_pool_skills_are_korean_and_never_clash_with_the_base() -> void:
	var d := load(BOSS) as EnemyData
	var pool := d.boss_feel.draw_pool
	var names: Array = pool.skills.map(func(a: EnemyAttackData) -> String: return a.draw_name)
	assert_array(names).contains_exactly_in_any_order(["물러나며 세 발", "작은 배 에워싸기", "화포 한 방"])  # 뱃머리 뛰어들기는 뺌 (고정 거대형, 12-08)
	var latin := RegEx.create_from_string("[A-Za-z]")
	for n: String in names:
		assert_object(latin.search(n)).is_null()
	var base := BossDraw.base_attacks(d)
	for s: EnemyAttackData in pool.skills:
		assert_bool(BossDraw.allowed(pool, [], s, base)).override_failure_message("%s clashes with the base" % s.draw_name).is_true()
	for seed in 60:  # 지옥 두 개: 늘 둘
		var got := BossDraw.pick(pool, 2, seed, base).map(func(x: EnemyAttackData) -> String: return x.draw_name)
		assert_int(got.size()).is_equal(2)


## 고정 거대형 (사용자 12-08): 걷기·쫓기 0, 밀리지 않고, 몸을 옮기는 공격(돌진·뛰어들기)이 없다. 기술은 팔·갈고리·포·조류 4~5.
func test_fixed_giant_never_moves() -> void:
	var d := load(BOSS) as EnemyData
	assert_float(d.move_speed).is_equal(0.0)
	assert_float(d.boss_feel.chase_speed).is_equal(0.0)
	assert_object(d.boss_feel.chase_dash).is_null()
	assert_float(d.knockback_scale).is_equal(0.0)
	assert_object(d.boss_feel.fixed_giant).is_not_null()
	for a in all_attacks(d):
		assert_bool(a.kind == EnemyAttackData.Kind.CHARGE or a.leap).override_failure_message("moves: %s" % a.resource_name).is_false()
	assert_int(d.patterns.size()).is_between(4, 5)
	for ph in d.phases:
		assert_int(ph.patterns.size()).is_between(4, 5)
	var opens := d.boss_feel.fixed_giant.open_after
	assert_bool(opens.has(String(d.boss_feel.big_beat.attack.resource_name))).is_true()  # 물때 포격 뒤 뱃전이 낮아짐
	assert_float(d.boss_feel.big_beat.attack.windup).is_equal(2.0)  # 다수 원 2초 예고
	assert_float(d.boss_feel.fixed_giant.open_time).is_equal(3.0)


func test_phases_tide_turns_and_hell_flag_breaks_the_boss() -> void:
	var d := load(BOSS) as EnemyData
	assert_int(d.phases.size()).is_equal(2)
	var turned := d.phases[1].patterns.filter(func(a: EnemyAttackData) -> bool: return a.marks and a.marks.linger > 0.0)
	assert_int(turned.size()).is_equal(1)
	var t: EnemyAttackData = turned[0]
	assert_float(t.marks.owner_reel).is_greater(0.0)
	assert_object(t.follow_up).is_not_null()  # 물살 두 줄
	assert_float(t.follow_up.windup).is_greater_equal(0.7)
	var hell := d.boss_feel.extra_phase
	assert_object(hell).is_not_null()
	var flags := hell.patterns.filter(func(a: EnemyAttackData) -> bool: return a.spawn_on_strike != null)
	assert_int(flags.size()).is_equal(1)
	assert_float((flags[0] as EnemyAttackData).spawn_on_strike.break_reels_owner).is_greater(0.0)
	for ph in d.phases:  # 3국면 이후엔 이 판에 없던 꼴이 추가되지 않는다 (지옥 단계 대장기만)
		for a: EnemyAttackData in ph.patterns:
			assert_object(a.spawn_on_strike).is_null()


func test_look_is_the_baked_kurushima_model() -> void:
	var d := load(BOSS) as EnemyData
	assert_str(d.sprite_sheet.resource_path).is_equal("res://assets/sprites/myeong_kurushima/myeong_kurushima.tres")
	for a in all_attacks(d):  # 지금 그림(왜군 수군 장수 자리표시)에 있는 동작만
		assert_bool(a.anim in d.sprite_sheet.anim_names).override_failure_message("anim %s" % a.anim).is_true()
