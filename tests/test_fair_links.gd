extends GdUnitTestSuite
## 공정한 이어치기 (12-24, 독립 검토): 자료에 적힌 값이 아니라 게임이 실제로 쓰는 우두머리(뽑기 → 난이도판 → 빠르기)로 본다.
## 배율 뒤 빈틈이 0.6~1.0초로 줄고, 내닫기를 읽히면 둘째 타 예고가 0.45초가 되던 것.

## fair_link를 켠 이어치기는 전장·대장을 가리지 않고 모두 훑는다 (켜기만 하면 여기서 본다).
const HAVE := ["four_garrisons_1443", "yodong_402", "gyeongbokgung_1433", "silla_relief_400", "chochungdo"]


func _built(sid: String, diff: int) -> EnemyData:
	var st := DodgeBuild.stage(sid)
	var b := BossDraw.apply(BossHpScale.for_hero(BossModePick.apply(st.boss), DodgeBuild.home_of(st.id)), 1, -1, DodgeBuild.smarts(st.id, diff, false), diff)
	return BossSpeed.apply(BossLevels.apply(b, diff))


func _is_fair(a: EnemyAttackData) -> bool:
	var d := a.follow_up
	while d:
		if d.fair_link:
			return true
		d = d.follow_up
	return false


## 보통: 공정한 사슬의 둘째 타부터 예고 0.8초 이상이고 읽혀도 안 줄며, 맞으면 끝나고, 다 피하면 1.6초 넘는 빈틈.
func test_built_chains_keep_tells_and_opening() -> void:
	var seen := {}
	for sid: String in DodgeBuild.STAGES:
		var b := _built(sid, 0)
		var lists: Array = [b.patterns]
		for ph in b.phases:
			lists.append(ph.patterns)
		for list: Array in lists:
			for a: EnemyAttackData in list:
				if not _is_fair(a):
					continue
				seen[sid] = true
				var who := "%s %s" % [b.id, a.move_name]
				var d := a
				while d.follow_up:
					assert_bool(d.follow_if_evaded).override_failure_message(who + ": 맞아도 이어짐").is_true()
					d = d.follow_up
					assert_bool(d.fair_link).override_failure_message(who + ": fair_link 빠진 타").is_true()
					assert_float(d.windup).override_failure_message(who + " 예고").is_greater_equal(0.8)
					assert_bool(BossFrameRead.keeps_tell(d, 0)).is_true()
					assert_bool(BossFrameRead.keeps_tell(d, 1)).is_false()  # 어려움부터는 읽는다
				var open := d.miss_recovery if d.miss_recovery > 0.0 else d.recovery  # 빗나갔을 때 (EnemyAttackPhase.land)
				assert_float(open).override_failure_message("%s 빈틈 %.2f" % [who, open]).is_greater_equal(1.6)
	for sid: String in HAVE:
		assert_bool(seen.has(sid)).override_failure_message(sid + ": 공정한 이어치기가 없음").is_true()


## 덫 둘레가 닫히는 때 앞에 덮치기가 시작되지 않는다 (맞으면 거기서 끝나게).
func test_trap_chain_waits_for_the_outer_jaws() -> void:
	var b := _built("four_garrisons_1443", 0)
	for a: EnemyAttackData in b.patterns:
		if a.move_name == "사냥 덫":
			assert_float(maxf(a.miss_recovery, a.follow_gap)).is_greater(a.marks.strike_delay)


## 대장 맞추기 곱은 공정한 끝 타의 빈틈을 비껴가고, 빠르기 단계(빠르게·광폭 몰아침)는 예전대로 줄인다 (12-24: 광폭 뒤에도 1.65초로 남던 것).
func test_only_the_tuning_skips_the_opening() -> void:
	var v := BossSpeedData.new()
	v.recovery_mult = 0.5
	var a := EnemyAttackData.new()
	a.recovery = 1.6
	a.windup = 1.0
	var lo := Vector2(0.45, 0.45)
	assert_float(BossSpeed._attack(a, v, lo, {}, true).recovery).is_equal_approx(0.8, 0.01)
	a.fair_link = true
	assert_float(BossSpeed._attack(a, v, lo, {}, true).recovery).is_equal_approx(1.6, 0.01)
	assert_float(BossSpeed.attack_at(a, v, lo).recovery).is_equal_approx(0.8, 0.01)


## 광폭 뒤(몰아침)엔 세 대장의 빈틈도 짧아진다: 판에서 쓰는 표시(PRE → POST)로 옮긴 값.
func test_frenzy_still_shortens_the_opening() -> void:
	for sid: String in HAVE:
		var b := _built(sid, 0)
		for a: EnemyAttackData in BossSpeedAfter.list_for(b.patterns):
			if not _is_fair(a):
				continue
			var d := a
			while d.follow_up:
				d = d.follow_up
			assert_float(d.recovery).override_failure_message("%s %s 광폭 빈틈 %.2f" % [sid, a.move_name, d.recovery]).is_less(1.0)
