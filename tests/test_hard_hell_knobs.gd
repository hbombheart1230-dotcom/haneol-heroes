extends GdUnitTestSuite
## 어려움·지옥 손잡이 (build/plan/hard_hell_plan.md): 졸병 성질 SYNC·KITE·SURROUND (SmartMoves), 우두머리 둘째 고리
## (BossFeelData.smarts_follow_2), 소환 (BossFrenzyData.mid_next_by_level, BossFeelData.phase_mids_by_mode). 모두 기본 꺼짐.


## 물러나며 쏘기(hard_kite)를 붙인 쏘는 적 (거란 궁수는 제 뒷걸음 0.7이 이미 있음).
const HELL_BOSSES := ["waegun_commander", "boss_general", "jurchen_chieftain", "cc_frog"]
const KITERS := ["jurchen_archer", "cc_grasshopper", "khitan_bow_captain", "jurchen_bow_captain", "cc_hopper_captain",
	"cc2_hopper_a", "mk_hopper"]  # 12-07 2·3장 새 그림 사본 (수치·성질은 cc_grasshopper 그대로)
## 12-08 승급·객귀 사본 (원본 견제 성질 그대로, 어려움부터)
const KITER_COPIES := ["cc2_hopper_leader", "fg_hunt_archer", "fg_hunt_bowman", "gu_jurchen_bow", "gu_jurchen_bow_chief", "gu_khitan_bow"]


func after_test() -> void:
	EnemyAttack.active_windups = 0


func _atk(kind: EnemyAttackData.Kind, windup: float = 0.8) -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = kind
	d.windup = windup
	d.trigger_range = 200.0
	return d


func test_sync_needs_ready_in_range_and_under_cap() -> void:
	var a := EnemyAttack.new(_atk(EnemyAttackData.Kind.THRUST))
	assert_bool(SmartMoves.can_sync(a, 150.0)).is_true()
	assert_bool(SmartMoves.can_sync(a, 260.0)).is_false()  # 사거리 밖
	assert_bool(SmartMoves.can_sync(EnemyAttack.new(_atk(EnemyAttackData.Kind.THRUST), 1.0), 150.0)).is_false()  # 쉬는 중
	assert_bool(SmartMoves.can_sync(EnemyAttack.new(_atk(EnemyAttackData.Kind.SHOOT)), 150.0)).is_false()  # 쏘기는 일제 사격 틀이 따로
	EnemyAttack.active_windups = EnemyAttack.max_concurrent
	assert_bool(SmartMoves.can_sync(a, 150.0)).is_false()  # 동시 예고 상한 (읽힘)


func test_just_started_window() -> void:
	var p: Player = auto_free(Player.new())
	add_child(p)
	var a := EnemyAttack.new(_atk(EnemyAttackData.Kind.SLAM))
	a.begin_windup(Vector2.ZERO, p)
	assert_bool(SmartMoves.just_started(a, 0.2)).is_true()
	a.tick(0.3, Vector2.ZERO, p)
	assert_bool(SmartMoves.just_started(a, 0.2)).is_false()


func test_surround_goes_to_own_slot() -> void:
	var chase := Vector2(-100, 0)  # 영웅(0,0) 쪽으로 곧장
	var far := SmartMoves.surround_dir(Vector2(600, 0), Vector2.ZERO, 1, 4, 200.0, chase)  # 칸 1 = 아래쪽 (0, 200)
	assert_float(far.length()).is_equal_approx(100.0, 0.01)
	assert_float(far.y).is_greater(0.0)
	var near := SmartMoves.surround_dir(Vector2(150, 0), Vector2.ZERO, 1, 4, 200.0, chase)  # 고리 안: 둘레를 돈다
	assert_float(absf(near.x)).is_less(0.01)
	assert_float(near.y).is_greater(0.0)
	assert_vector(SmartMoves.surround_dir(Vector2(0, 150), Vector2.ZERO, 1, 4, 200.0, Vector2(0, -100))).is_equal(Vector2(0, -100))  # 제 칸 쪽: 평소대로
	assert_vector(SmartMoves.surround_dir(Vector2(0, 400), Vector2.ZERO, 1, 4, 200.0, Vector2(0, -100))).is_equal(Vector2(0, -100))
	assert_vector(SmartMoves.surround_dir(Vector2(600, 0), Vector2.ZERO, 1, 0, 200.0, chase)).is_equal(chase)  # 칸 0 = 꺼짐


func test_kite_extra_backs_off_while_aiming() -> void:
	var a := EnemyAttack.new(_atk(EnemyAttackData.Kind.SHOOT))
	a.state = EnemyAttack.State.WINDUP
	var b := EnemyBrain.new(EnemyAIData.new(), null, 1, false)
	assert_vector(b.busy_dir(a, Vector2.RIGHT)).is_equal(Vector2.ZERO)
	a.kite_extra = 0.5
	assert_vector(b.busy_dir(a, Vector2.RIGHT)).is_equal(Vector2(-0.5, 0))
	var melee := EnemyAttack.new(_atk(EnemyAttackData.Kind.THRUST))
	melee.state = EnemyAttack.State.WINDUP
	melee.kite_extra = 0.5
	assert_vector(b.busy_dir(melee, Vector2.RIGHT)).is_equal(Vector2.ZERO)  # 근접은 예고가 제자리라 뒷걸음 안 함


func test_second_follow_link_only_from_its_level() -> void:
	var boss := EnemyData.new()
	boss.boss_feel = BossFeelData.new()
	var first := _atk(EnemyAttackData.Kind.CHARGE)
	first.follow_up = _atk(EnemyAttackData.Kind.THRUST)
	boss.patterns = [first]
	boss.boss_feel.smarts_follow = _atk(EnemyAttackData.Kind.SHOCKWAVE)
	boss.boss_feel.smarts_follow_2 = _atk(EnemyAttackData.Kind.SLAM)
	assert_int(_chain_len(BossDraw.apply(boss, 1, 0, 2).patterns[0])).is_equal(3)  # 어려움: 고리 하나
	var hell := BossDraw.apply(boss, 1, 0, 3).patterns[0]
	assert_int(_chain_len(hell)).is_equal(4)  # 지옥: 둘째 고리까지
	assert_object(_last(hell)).is_same(boss.boss_feel.smarts_follow_2)
	assert_int(_chain_len(first)).is_equal(2)  # 원본은 그대로
	boss.boss_feel.smarts_follow_2 = null
	assert_int(_chain_len(BossDraw.apply(boss, 1, 0, 3).patterns[0])).is_equal(3)  # 비면 꺼짐


func test_shipped_defaults_are_off() -> void:
	for f in DirAccess.get_files_at("res://data/enemies"):
		if not f.ends_with(".tres"):
			continue
		var d := load("res://data/enemies/" + f) as EnemyData
		if d == null:
			continue
		for t in d.traits:
			if t.kind == EnemyTraitData.Kind.KITE and (KITERS.has(f.get_basename()) or KITER_COPIES.has(f.get_basename())):  # 원거리 견제 ④ (메인 2026-12-03): 쏘는 적에 어려움부터
				assert_int(t.min_level).override_failure_message(f).is_greater_equal(2)
				continue
			assert_bool(t.kind in [EnemyTraitData.Kind.SYNC, EnemyTraitData.Kind.KITE, EnemyTraitData.Kind.SURROUND]).override_failure_message(f).is_false()
		if d.boss_feel and HELL_BOSSES.has(f.get_basename()):  # 1장 우두머리 지옥 수 (메인 12-05): 둘째 고리·단계 넘김 중간 부르기는 지옥 칸만
			var pm := d.boss_feel.phase_mids_by_mode
			assert_bool(pm.size() < 2 or (pm[0] == 0 and pm[1] == 0)).override_failure_message(f).is_true()
		elif d.boss_feel:
			assert_object(d.boss_feel.smarts_follow_2).override_failure_message(f).is_null()
			assert_bool(d.boss_feel.phase_mids_by_mode.is_empty()).override_failure_message(f).is_true()
			if d.boss_feel.frenzy:
				assert_bool(d.boss_feel.frenzy.mid_next_by_level.is_empty()).override_failure_message(f).is_true()
	for id: String in KITERS:  # 붙인 곳은 빠짐없이
		var k := (load("res://data/enemies/%s.tres" % id) as EnemyData).active_traits(2, 1).filter(func(t: EnemyTraitData) -> bool: return t.kind == EnemyTraitData.Kind.KITE)
		assert_int(k.size()).override_failure_message(id).is_equal(1)
	for tname in ["hard_sync", "hard_kite", "hard_surround"]:
		var t := load("res://data/enemies/traits/%s.tres" % tname) as EnemyTraitData
		assert_int(t.min_level).is_equal(2)  # 붙이면 어려움부터


static func _chain_len(a: EnemyAttackData) -> int:
	var n := 0
	while a and n < 10:
		n += 1
		a = a.follow_up
	return n


static func _last(a: EnemyAttackData) -> EnemyAttackData:
	while a.follow_up:
		a = a.follow_up
	return a


## 전장 손잡이 (StageKnobs): 이어치기 한 고리 더는 같은 꼴도 잇고 원본은 그대로, 표시 얹기는 그 꼴 공격에만.
func test_chain_extra_extends_copy_only() -> void:
	var c := EnemyData.new()
	var first := _atk(EnemyAttackData.Kind.CHARGE)
	first.follow_up = _atk(EnemyAttackData.Kind.CHARGE)
	var single := _atk(EnemyAttackData.Kind.THRUST)
	c.patterns = [first, single]
	var tail := (load("res://data/enemies/traits/manchuria_third_ride.tres") as EnemyTraitData).jab
	assert_bool(StageKnobs.extend(c, tail)).is_true()
	assert_int(_chain_len(c.patterns[0])).is_equal(3)  # 돌진 셋 (같은 꼴도)
	assert_object(_last(c.patterns[0])).is_same(tail)
	assert_object(c.patterns[1]).is_same(single)  # 홑 공격은 그대로
	assert_int(_chain_len(first)).is_equal(2)  # 원본 그대로
	var d := EnemyData.new()
	d.patterns = [single]
	assert_bool(StageKnobs.extend(d, tail)).is_false()


func test_manchuria_knob_files_off_by_default() -> void:
	for tname in ["manchuria_third_ride", "manchuria_charge_rain", "manchuria_slam_rain"]:
		var t := load("res://data/enemies/traits/%s.tres" % tname) as EnemyTraitData
		assert_bool(t.label.unicode_at(0) >= 0xAC00).is_true()
		for f in DirAccess.get_files_at("res://data/enemies"):
			if f.ends_with(".tres"):
				var d := load("res://data/enemies/" + f) as EnemyData
				if d:
					assert_bool(d.traits.has(t)).override_failure_message("%s %s" % [f, tname]).is_false()
	assert_float((load("res://data/enemies/traits/manchuria_third_ride.tres") as EnemyTraitData).jab.windup).is_greater_equal(0.8)  # 정예 예고 0.8 이상
