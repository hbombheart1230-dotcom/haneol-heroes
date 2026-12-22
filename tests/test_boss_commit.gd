extends GdUnitTestSuite
## 대장 결정타 (BossCommit, 12-14 와키자카 1단계): 예고 길이는 그대로, 닿는 거리·끌기·돌진이 빠르고 멀리,
## 사슬 끝 둘째 타 (보통 1 · 어려움 1 빠르게 · 지옥 2, 부채바람 세 자락는 보통 0), 스위치를 끄면 20.2 그대로.

const WAKI := "res://data/enemies/waegun_commander.tres"


var _was: bool


func before_test() -> void:
	_was = CommitSwitchData.get_default().enabled
	CommitSwitchData.get_default().enabled = true


func after_test() -> void:
	CommitSwitchData.get_default().enabled = _was


static func _waki() -> EnemyData:
	return ResourceLoader.load(WAKI, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData


static func _named(list: Array, n: String) -> EnemyAttackData:
	for a: EnemyAttackData in list:
		if a.move_name == n:
			return a
	return null


static func _chain(a: EnemyAttackData) -> Array:
	var out: Array = []
	var x := a
	while x and out.size() < 10:
		out.append(x)
		x = x.follow_up
	return out


func test_switch_off_keeps_data_same() -> void:
	var d := _waki()
	CommitSwitchData.get_default().enabled = false
	assert_object(BossCommit.apply(d, 0)).is_same(d)
	assert_float(BossCommit.swing_mult(d.patterns[0])).is_equal(1.0)


func test_unframed_boss_without_commit_unchanged() -> void:
	var other := load("res://tests/data/galohan_19_2e.tres") as EnemyData
	assert_object(BossCommit.apply(other, 2)).is_same(other)


func test_normal_hook_hits_into_three_cuts_flag_dash_from_hard() -> void:
	var src := _waki()
	var c := BossCommit.apply(src, 0)
	assert_object(c).is_not_same(src)
	var hook := _named(c.patterns, "갈고리 당기기")
	var hsrc := _named(src.patterns, "갈고리 당기기")
	assert_float(hook.windup).is_equal(hsrc.windup)  # 예고는 그대로
	assert_float(hook.length).is_equal_approx(hsrc.length * 1.2, 0.01)
	assert_float(hook.pull_time).is_equal_approx(hsrc.pull_time * 0.6, 0.001)
	assert_bool(hook.follow_if_hit).is_true()  # 갈고리 끝 베기는 맞았을 때만
	var hc := _chain(hook)
	assert_int(hc.size()).is_equal(4)  # 갈고리 + 돌진 베기 3 (보통엔 둘째 타 더 없음)
	var dmg := 0
	for i in range(1, 4):
		var x: EnemyAttackData = hc[i]
		assert_str(x.move_name).is_equal("갈고리 끝 베기")
		assert_int(x.kind).is_equal(EnemyAttackData.Kind.CONE)  # 베기 (줄 공격이 아니라 빠질 길 막기 띠 없음 — 끌려온 뒤 옆 내닫기가 열려 있게)
		assert_float(x.commit.lunge_px).is_equal_approx(100.0, 0.01)  # 짧게 치고 들어감 (12-15 반쯤 되돌림 180 → 100)
		assert_float(x.commit.lunge_time).is_less_equal(0.1)
		assert_float(x.windup).is_greater_equal(0.45)  # 내닫기로 반응할 길이 (보스 틀 작은 수 바닥)
		dmg += x.damage
	var combo := 0
	for x: EnemyAttackData in _chain(_named(src.patterns, "부채바람 세 자락")):
		combo += x.damage
	assert_int(dmg).is_between(combo - 3, combo + 3)  # 3타 합 ≈ 부채바람 세 자락
	# 끌려온 뒤 바로 맞지 않게: 첫 돌진 예고는 끌림이 끝난 뒤 시작
	assert_float(maxf(hook.recovery, hook.follow_gap)).is_greater_equal(hook.pull_time)
	assert_float(hook.miss_recovery).is_equal(1.0)  # 빗나가면 원래 때릴 틈
	assert_float(hook.follow_gap).is_equal_approx(0.6, 0.001)  # 12-15 "예고 보고도 못 피해": 끌린 뒤·베기 사이 틈 0.6초
	assert_float(hc[1].follow_gap).is_equal_approx(0.6, 0.001)
	assert_float(hc[2].follow_gap).is_equal_approx(0.6, 0.001)
	assert_int(_chain(_named(c.patterns, "군기 꽂기")).size()).is_equal(1)  # 12-15: 보통은 깃발 뒤 돌진 없음
	var flag := _named(BossCommit.apply(src, 1).patterns, "군기 꽂기")  # 어려움부터 돌진 베기
	var fx: EnemyAttackData = _chain(flag)[1]
	assert_int(fx.kind).is_equal(EnemyAttackData.Kind.CHARGE)  # 깃발은 멀리서: 빠른 돌진 베기
	assert_float(fx.charge_time).is_less(0.15)
	assert_float(fx.windup).is_equal_approx(0.42, 0.001)  # 어려움 둘째 타 예고 (main 12-23: 와키 .40/.35 → .42, 무적 없이 피해지게)
	assert_float(flag.follow_gap).is_equal_approx(0.3, 0.001)  # 어려움 틈
	assert_float(fx.recovery).is_equal(_named(src.patterns, "군기 꽂기").recovery)  # 때릴 틈(원래 회복)은 둘째 타 뒤로
	assert_int(fx.move_rank).is_equal(EnemyAttackData.MoveRank.NONE)
	assert_object(_named(src.patterns, "군기 꽂기").follow_up).is_null()  # 원본은 그대로


func test_combo_reach_up_extra_only_from_hard() -> void:
	var src := _waki()
	for lv in [0, 1, 2]:
		var c := BossCommit.apply(src, lv)
		var combo := _chain(c.patterns[0])
		var want: int = [3, 4, 5][lv]
		assert_int(combo.size()).override_failure_message("lv %d" % lv).is_equal(want)
		var s0: EnemyAttackData = src.patterns[0]
		assert_float((combo[0] as EnemyAttackData).radius).is_equal_approx(s0.radius * 1.1, 0.01)  # 12-15 반쯤 되돌림 1.2 → 1.1
		assert_float((combo[0] as EnemyAttackData).windup).is_equal(s0.windup)
	var hell := _chain(BossCommit.apply(src, 2).patterns[0])
	assert_float((hell[3] as EnemyAttackData).windup).is_equal_approx(0.42, 0.001)
	assert_float((hell[4] as EnemyAttackData).windup).is_equal_approx(0.42, 0.001)


func test_hell_hook_two_extras_and_same_copy_across_phases() -> void:
	var c := BossCommit.apply(_waki(), 2)
	assert_int(_chain(_named(c.patterns, "갈고리 당기기")).size()).is_equal(6)  # 갈고리 + 끝 베기 3 + 지옥 둘 더
	assert_object(c.phases[0].patterns[0]).is_same(c.patterns[0])  # 같은 공격은 같은 사본


func test_extra_windup_floor_and_gap_floor() -> void:
	var k := StrikeCommitData.new()
	k.extra_hit = EnemyAttackData.new()
	k.extra_windup_by_level = PackedFloat32Array([0.1])
	k.extra_gap_by_level = PackedFloat32Array([0.05])
	var a := EnemyAttackData.new()
	a.commit = k
	var e := EnemyData.new()
	e.patterns = [a] as Array[EnemyAttackData]
	var c := BossCommit.apply(e, 0)
	var x: EnemyAttackData = c.patterns[0].follow_up
	assert_float(x.windup).is_equal(BossCommit.MIN_EXTRA_WINDUP)
	assert_float(c.patterns[0].follow_gap).is_equal(BossLevels.MIN_FOLLOW_GAP)


func test_read_follow_chain_gets_no_extra() -> void:
	var k := StrikeCommitData.new()
	k.extra_hit = EnemyAttackData.new()
	var tail := EnemyAttackData.new()
	tail.commit = k
	var a := EnemyAttackData.new()
	a.follow_if_evaded = true
	a.follow_up = tail
	var e := EnemyData.new()
	e.patterns = [a] as Array[EnemyAttackData]
	var c := BossCommit.apply(e, 0)
	assert_object(c.patterns[0].follow_up.follow_up).is_null()


func test_levels_keep_commit_chain_and_skip_read_follow() -> void:
	var c := BossLevels.apply(_waki(), 2)
	var hook := _named(c.patterns, "갈고리 당기기")
	assert_object(hook.follow_up).is_not_null()
	assert_bool(hook.follow_if_evaded).is_false()


func test_swing_mult_reads_commit() -> void:
	var d := _waki()
	assert_float(BossCommit.swing_mult(d.patterns[0])).is_equal_approx(1.35, 0.001)  # 12-15 반쯤 되돌림 1.8 → 1.35
	var times := [0.0, 0.1, 0.2, 0.33, 0.53, 0.9]
	var slow := LiveAttackMotion.windup_index(times, 4, 0.9, 0.6, 1.0, 1.0)
	var fast := LiveAttackMotion.windup_index(times, 4, 0.9, 0.6, 1.0, 1.35)
	assert_float(fast).is_less(slow)  # 끝 무렵에도 아직 꼭대기 근처: 더 짧고 빠른 휘두름


## 갈고리 끝 베기 (메인 12-14): 갈고리가 빗나가거나 피하면 사슬 끝 — 제 쿨다운과 빗나간 경직 (원래 때릴 틈).
func test_follow_if_hit_skips_chain_on_miss() -> void:
	var f := EnemyAttackData.new()
	var d := EnemyAttackData.new()
	d.follow_up = f
	d.follow_if_hit = true
	d.recovery = 0.3
	d.miss_recovery = 1.0
	d.follow_gap = 0.3
	d.cooldown = 1.8
	var a := EnemyAttack.new(d)
	a.state = EnemyAttack.State.WINDUP
	var r := EnemyAttackPhase.land(a, null)  # 영웅 없음 = 빗나감
	assert_int(r).is_not_equal(EnemyAttack.Result.HIT)
	assert_bool(a._skip_follow).is_true()
	assert_float(a._timer).is_equal(1.0)
	assert_float(a._cooldown).is_equal(1.8)
	d.follow_if_hit = false  # 그냥 이어치기는 빗나가도 잇는다
	a.state = EnemyAttack.State.WINDUP
	EnemyAttackPhase.land(a, null)
	assert_bool(a._skip_follow).is_false()
	assert_float(a._cooldown).is_equal(0.3)


func test_combo_breath_gap_and_lunge_on_last_hit_only() -> void:
	# 12-15 사용자 "와키 부채꼴류 공격 텀 짧다" → C안: 예고는 그대로, 타 사이 0.40·수 사이 1.8초, 내딛기는 마지막 타에만
	# 12-22 피할 틈 1장 띠 (사용자 OK): 예고 .45 → .90을 타 사이 기다림에서 뺌 (틈 .40 → .163, 실판 ×1.9 = .31) — 타와 타 사이 실제 간격(1→2 1.21초·2→3 1.36초)은 그대로 (test_dodge_band_ch1이 실제 초로 단언), 수 사이 쿨 1.8 → 1.645
	var src := _waki()
	var combo := _chain(BossCommit.apply(src, 0).patterns[0])
	assert_int(combo.size()).is_equal(3)
	for i in 2:
		var x: EnemyAttackData = combo[i]
		assert_float(x.follow_gap).is_equal_approx([0.163, 0.268][i], 0.001)  # 실판 1→2 1.21초·2→3 1.36초 (12-22)
		assert_float(x.commit.lunge_px).is_equal(0.0)
		assert_float(x.radius).is_equal_approx((_chain(src.patterns[0])[i] as EnemyAttackData).radius * 1.1, 0.01)  # 사거리는 그대로 1.1배
	var last: EnemyAttackData = combo[2]
	assert_float(last.commit.lunge_px).is_equal_approx(60.0, 0.01)
	assert_float(last.cooldown).is_equal_approx(1.645, 0.001)
	assert_float(last.windup).is_equal((_chain(src.patterns[0])[2] as EnemyAttackData).windup)  # 예고 그대로


func test_flag_planted_toward_boss_and_no_ink_pool() -> void:
	var flag := _named(_waki().patterns, "군기 꽂기")
	assert_float(flag.spawn_toward_px).is_equal_approx(90.0, 0.01)  # 영웅 발밑에서 와키 쪽으로 (영웅 그림에 안 가림)
	var fx := load("res://data/vfx/enemy/waki_fx.tres") as EnemyFxSet
	var v: SkillVfxData = fx.strike[int(flag.kind)]
	var p := fx.planted(v)
	assert_object(p.stack).is_null()  # 잔향·바닥 먹 웅덩이 없음
	assert_float(p.decal_time).is_less_equal(0.35)
	assert_object(v.stack).is_not_null()  # 원본(단계 넘김 터짐 등)은 그대로
	assert_object(EnemyFxSet.new().planted(v)).is_same(v)  # 값이 없으면 그대로


func test_planted_flag_drawn_like_boss_banner() -> void:
	# 12-15 F1: 흰 사각 + 원 문양(기본 도형) → 우두머리 깃발 같은 붓 깃폭 + 한지빛 문장, 1.6배. 깃폭은 먹갈색 (12-15 '적장 보라 바꿔'), 빨강·보라 없음
	var fa: FlagArtData = (load("res://data/enemies/waegun_flag.tres") as EnemyData).aura.flag_art
	assert_object(fa).is_not_null()
	assert_float(fa.scale).is_equal_approx(1.6, 0.001)
	assert_float(fa.cloth.h * 360.0).is_between(20.0, 40.0)  # 먹갈색 (빨강·보라 아님, 12-15)
	assert_float(fa.cloth.s).is_less_equal(0.5)
	assert_float(fa.edge.get_luminance()).is_less(0.15)  # 먹 테두리
