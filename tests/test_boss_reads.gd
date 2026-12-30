extends GdUnitTestSuite
## 우두머리 '읽는 수' (어려움부터, build/plan/boss_difficulty_tools_12-04.md): 내닫기 직후 노리기(DASH_PUNISH)·버릇 읽기(HABIT)·
## 피한 자리 이어 치기(AttackLevelData.follow_by_level + follow_if_evaded). 보통 판은 그대로여야 한다.

const BOSSES := {
	"res://data/enemies/waegun_commander.tres": "Boss_charge",
	"res://data/enemies/boss_general.tres": "Gu_chop",
	"res://data/enemies/jurchen_chieftain.tres": "Ju_slam",
	"res://data/enemies/cc_frog.tres": "Fr_slam",
}


## 대장 결정타(BossCommit)는 끄고 이 장치만 본다 (결정타는 test_boss_commit).
var _commit_was: bool


func before() -> void:
	_commit_was = CommitSwitchData.get_default().enabled
	CommitSwitchData.get_default().enabled = false


func after() -> void:
	CommitSwitchData.get_default().enabled = _commit_was


func _d(path: String) -> EnemyData:
	return ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData


func _ids(list: Array[EnemyTraitData]) -> Array:
	return list.map(func(t: EnemyTraitData) -> StringName: return t.id)


## 보통: 사다리 칸·원정 덤·물결이 올라도 읽는 수는 꺼져 있고, 간판 기술 사본도 원본 그대로.
func test_normal_untouched() -> void:
	for p: String in BOSSES:
		var e := _d(p)
		for level in [0, 1, 2, 3, 5]:
			var ids := _ids(e.active_traits(level, 9, 0))
			assert_bool(ids.has(&"boss_dash_punish") or ids.has(&"boss_habit")).override_failure_message("%s 보통 %d" % [p, level]).is_false()
		var u := UnframedBoss.of(e)  # 보스 틀(와키자카)은 피한 자리 이어치기를 보통부터 (test_boss_frame_levers) — 공용 규칙은 틀 없이
		if not BossLevels._has_gate_above(u, 0):  # 와키 쇠사슬 (12-23): 둘째 베기를 보통에서 뗀 사본
			assert_object(BossLevels.apply(u, 0)).is_same(u)
		for a: EnemyAttackData in e.patterns:
			if a.track == null:  # 따라 겨눔 이어치기(12-24 오이당)는 자료에 있는 보통 수
				assert_bool(a.follow_if_evaded).is_false()


## 어려움·지옥: 읽는 수 둘이 켜지고, 간판 홑 공격에 '피했을 때만' 이어 치기가 붙는다.
func test_hard_reads_on() -> void:
	for p: String in BOSSES:
		var e := _d(p)
		for mode in [1, 2]:
			var ids := _ids(e.active_traits(2, 1, mode))
			assert_bool(ids.has(&"boss_dash_punish") and ids.has(&"boss_habit")).override_failure_message("%s 난이도 %d" % [p, mode]).is_true()
			var hard := BossLevels.apply(e, mode)
			var found := 0
			for a: EnemyAttackData in hard.patterns:
				if a.follow_if_evaded and a.track == null and not a.has_meta(FollowShare.SHARE):  # 섞어서 잇는 수(38)는 test_smart_follow
					found += 1
					assert_object(a.follow_up).is_not_null()
					assert_object(a.follow_up.follow_up).is_null()  # 한 번만
					assert_float(maxf(a.follow_gap, a.recovery)).is_greater_equal(BossLevels.MIN_FOLLOW_GAP)
					assert_float(a.follow_up.windup).is_greater_equal(0.8)  # 예고는 그대로 읽힌다
			var want := 0 if e.boss_feel.frame else 1  # 와키자카 기술 4개 (12-13): 어려움·지옥 더함은 뽑기 (+1·+2)뿐, 피한 자리 이어치기 없음
			assert_int(found).override_failure_message("%s 1단계 이어 치기" % p).is_equal(want)


## 버릇 읽기: 붙음은 밀어내기, 멂은 끌어오기 — 우두머리마다 하나(제어 하나).
func test_habit_one_control_each() -> void:
	for p: String in BOSSES:
		var e := _d(p)
		var habit: EnemyTraitData = null
		for t in e.traits:
			if t.kind == EnemyTraitData.Kind.HABIT:
				habit = t
		assert_object(habit).is_not_null()
		assert_bool((habit.habit_near_attack != null) != (habit.habit_far_attack != null)).override_failure_message(p).is_true()
		if habit.habit_near_attack:
			assert_float(habit.habit_near_attack.push_distance).is_greater(0.0)
		else:
			assert_float(habit.habit_far_attack.pull_distance).is_greater(0.0)
		assert_int(habit.min_mode).is_equal(1)


func test_want_dash_punish() -> void:
	var a := EnemyAttack.new(EnemyAttackData.new())
	assert_bool(BossReads.want_dash_punish(false, true, true, a)).is_true()
	assert_bool(BossReads.want_dash_punish(true, true, true, a)).is_false()  # 아직 내닫는 중
	assert_bool(BossReads.want_dash_punish(false, false, true, a)).is_false()  # 오래전에 끝난 내닫기 (바빴던 사이)
	assert_bool(BossReads.want_dash_punish(false, true, false, a)).is_false()  # 이번 내닫기는 이미 노림
	a.state = EnemyAttack.State.WINDUP
	assert_bool(BossReads.want_dash_punish(false, true, true, a)).is_false()


## 버릇 읽기는 원본이 아니라 난이도 사본 안의 같은 공격을 쓴다 (어려움 배율·장판 그대로).
func test_habit_uses_scaled_copy() -> void:
	for p: String in BOSSES:
		var e := _d(p)
		var habit: EnemyTraitData = null
		for t in e.traits:
			if t.kind == EnemyTraitData.Kind.HABIT:
				habit = t
		var ref := habit.habit_near_attack if habit.habit_near_attack else habit.habit_far_attack
		assert_str(ref.resource_name).is_not_empty()
		if BossReads._live(e, ref) == ref:  # 갈로한 기술 4개 (12-13 결정 C): 밀쳐내기는 네 기술 밖 버릇 읽기 전용 — 데이터 그대로
			continue
		var hard := BossLevels.apply(e, 1)
		var c := hard.duplicate() as EnemyData
		var pats: Array[EnemyAttackData] = []
		for a in hard.patterns:
			pats.append(a.duplicate() as EnemyAttackData)
		c.patterns = pats
		var live := BossReads._live(c, ref)
		assert_object(live).override_failure_message(p).is_not_same(ref)
		assert_bool(BossReads.same(live, ref)).is_true()


func test_want_habit() -> void:
	var t := EnemyTraitData.new()
	t.habit_near_attack = EnemyAttackData.new()
	t.habit_far_attack = EnemyAttackData.new()
	var a := EnemyAttack.new(EnemyAttackData.new())
	assert_object(BossReads.want_habit(a, t, 1.0, 0.0, true)).is_null()
	assert_object(BossReads.want_habit(a, t, t.habit_near_secs, 0.0, true)).is_same(t.habit_near_attack)
	assert_object(BossReads.want_habit(a, t, 0.0, t.habit_far_secs, true)).is_same(t.habit_far_attack)
	assert_object(BossReads.want_habit(a, t, 9.0, 0.0, false)).is_null()  # 읽기 쿨
	a.state = EnemyAttack.State.RECOVER
	assert_object(BossReads.want_habit(a, t, 9.0, 0.0, true)).is_null()


## 어려움·지옥 버릇 읽기도 같은 종류 연속 금지 (18.5, 메인 12-08): 바로 전 공격과 같은 종류는 내지 않고, 다른 쪽(멂)이 되면 그쪽.
func test_habit_skips_same_kind_as_last_strike() -> void:
	var t := EnemyTraitData.new()
	t.habit_near_attack = EnemyAttackData.new()
	t.habit_near_attack.kind = EnemyAttackData.Kind.SHOCKWAVE
	t.habit_far_attack = EnemyAttackData.new()
	t.habit_far_attack.kind = EnemyAttackData.Kind.PULL
	var a := EnemyAttack.new(EnemyAttackData.new())
	a.last_kind = int(EnemyAttackData.Kind.PULL)  # 바로 전에 당기기 (광폭 당기기·갈고리)
	assert_object(BossReads.want_habit(a, t, 0.0, 9.0, true)).is_null()  # 갈고리(당기기) 또 안
	assert_object(BossReads.want_habit(a, t, 9.0, 9.0, true)).is_same(t.habit_near_attack)  # 다른 종류는 됨
	a.last_kind = int(EnemyAttackData.Kind.SHOCKWAVE)
	assert_object(BossReads.want_habit(a, t, 9.0, 9.0, true)).is_same(t.habit_far_attack)  # 붙음이 막히면 멂으로
	a.last_kind = -1
	assert_object(BossReads.want_habit(a, t, 0.0, 9.0, true)).is_same(t.habit_far_attack)  # 바로 전 공격 없음
	assert_bool(BossPatternPicker.repeats(t.habit_far_attack, int(EnemyAttackData.Kind.PULL) + 100)).is_true()  # 뛰는 꼴도 종류로


## 맞았으면 이어 치기 없음 (다음 공격은 제 쿨다운), 피했으면 이어 치기.
func test_follow_only_when_evaded() -> void:
	var f := EnemyAttackData.new()
	var d := EnemyAttackData.new()
	d.follow_up = f
	d.follow_if_evaded = true
	var a := EnemyAttack.new(d)
	a._skip_follow = true
	a._next_pattern(100.0)
	assert_object(a.data).is_same(d)
	assert_bool(a.is_chaining()).is_false()
	a._next_pattern(100.0)
	assert_object(a.data).is_same(f)
	assert_bool(a.is_chaining()).is_true()
