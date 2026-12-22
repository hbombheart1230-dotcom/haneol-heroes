extends GdUnitTestSuite
## 광폭 = 쉼 없는 몰아치기 (12-22): 필살은 광폭 끝 무렵 한 번 (BossPilsalClock.enter_frenzy, BossFrameData.pilsal_frenzy_line),
## 목록 밖에서 끼우는 공격도 광폭 빠르기 (BossFrenzySwap). 와키도 같은 줄 (12-22 메인 결정, 군기 값은 그대로).

const WAKI_FRAMES := ["res://data/combat/boss_frame.tres", "res://data/combat/boss_frame_fast.tres", "res://data/combat/boss_frame_vfast.tres"]


func test_clock_frenzy_one_climax() -> void:
	var c := BossPilsalClock.new(PackedFloat32Array([0.8, 0.39]), 27.0, 0.15)
	c.tick(0.79, 0.1)
	assert_bool(c.pending).is_true()  # 첫 줄은 광폭 전 그대로
	c.take()
	c.enter_frenzy()  # 50%에서 광폭
	c.tick(0.38, 0.1)
	assert_bool(c.pending).is_false()  # 둘째 줄은 광폭 안이라 없음
	c.tick(0.3, 60.0)
	assert_bool(c.pending).is_false()  # 되풀이도 없음
	c.tick(0.14, 0.1)
	assert_bool(c.pending).is_true()  # 끝 무렵 절정 한 번
	c.take()
	c.tick(0.05, 60.0)
	assert_bool(c.pending).is_false()


func test_clock_frenzy_drops_pending_and_waits_for_refill() -> void:
	var c := BossPilsalClock.new(PackedFloat32Array([0.8, 0.39]), 27.0, 0.15)
	c.tick(0.1, 0.1)  # 광폭 뽑기 10%: 두 줄 다 넘어 걸린 필살
	assert_bool(c.pending).is_true()
	c.enter_frenzy()
	assert_bool(c.pending).is_false()  # 외침 뒤 곧장 필살로 광폭을 먹지 않게
	c.tick(0.1, 0.1)
	assert_bool(c.pending).is_false()  # 아직 채우기 전 (문턱 아래에서 켜짐)
	c.tick(0.5, 0.1)
	c.tick(0.15, 0.1)
	assert_bool(c.pending).is_true()


func test_clock_without_frenzy_line_is_old() -> void:
	var c := BossPilsalClock.new(PackedFloat32Array([0.7, 0.35]), 27.0)
	c.enter_frenzy()
	assert_bool(c.in_frenzy).is_false()
	c.tick(0.34, 0.1)
	assert_bool(c.pending).is_true()


func test_frames_climax_line() -> void:
	for sid: String in DodgeBuild.STAGES:
		var st := DodgeBuild.stage(sid)
		var b := DodgeBuild.boss(st, DodgeBuild.home_of(st.id), 0)
		var f := b.boss_feel.frame
		assert_float(f.pilsal_frenzy_line).override_failure_message(sid).is_equal_approx(0.15, 0.001)
		assert_float(f.pilsal_lines[0]).override_failure_message(sid).is_greater(f.frenzy_at)  # 첫 줄은 광폭 전
	for p: String in WAKI_FRAMES:  # 와키 틀 셋 (모드 빠름·아주 빠름 포함)
		assert_float((load(p) as BossFrameData).pilsal_frenzy_line).is_equal_approx(0.15, 0.001)


func test_live_outside_attack_takes_frenzy_speed() -> void:
	if not BossSpeedAfter.active():
		return
	var st := DodgeBuild.stage("noryang_1598")
	var data := DodgeBuild.boss(st, DodgeBuild.home_of(st.id), 0)
	var e: Enemy = auto_free(Enemy.new())
	e.data = data
	var f := data.boss_feel.frame
	var d := f.brace.attack
	assert_object(d).is_not_null()
	assert_object(BossFrenzySwap.live(e, d)).is_same(d)  # 광폭 전: 그대로
	e.set_meta(BossFrenzy.META, true)
	var t := BossFrenzySwap.live(e, d)
	assert_object(t).is_not_same(d)
	var post := BossSpeed.chosen_after()
	assert_float(t.windup).is_equal_approx(BossSpeed.windup(d.windup, post.windup_mult, f.chain_min_tell if d.frame_hp_frac > 0.0 else f.read_min_windup), 0.001)
	assert_float(t.recovery).is_equal_approx(d.recovery * post.recovery_mult, 0.001)
	assert_object(BossFrenzySwap.live(e, d)).is_same(t)  # 같은 사본 (되돌리기 표시가 맞게)
	assert_object(BossFrenzySwap.live(e, t)).is_same(t)  # 두 번 줄이지 않음
	e.set_meta(BossFrenzy.PENDING, true)
	e.remove_meta(BossFrenzySwap.MEMO)
	assert_object(BossFrenzySwap.live(e, d)).is_same(d)  # 목록을 아직 안 갈아 끼움 (외침 전)


## 대장 평타 (표시 commander_basic, 시마즈 가지): 광폭이어도 예고·회복·쿨 그대로 — 같은 것을 돌려준다 (live·attack_at 둘 다).
func test_commander_basic_keeps_speed() -> void:
	var st := DodgeBuild.stage("noryang_1598")
	var data := DodgeBuild.boss(st, DodgeBuild.home_of(st.id), 0)
	var e: Enemy = auto_free(Enemy.new())
	e.data = data
	e.set_meta(BossFrenzy.META, true)
	var d := EnemyAttackData.new()
	d.windup = 0.7
	d.recovery = 0.5
	d.cooldown = 1.0
	d.set_meta(&"commander_basic", true)
	var t := BossFrenzySwap.live(e, d)
	assert_object(t).is_same(d)
	assert_float(t.windup).is_equal(0.7)
	assert_bool(e.has_meta(BossFrenzySwap.MEMO)).is_false()  # 사본을 만들지도 기억하지도 않음
	var v := load("res://data/combat/boss_speed/onslaught.tres") as BossSpeedData
	assert_object(BossSpeed.attack_at(d, v, Vector2(0.4, 0.45))).is_same(d)
	var plain := EnemyAttackData.new()  # 표시 없는 같은 값은 줄어든다 (대조)
	plain.windup = 0.7
	assert_float(BossSpeed.attack_at(plain, v, Vector2(0.4, 0.45)).windup).is_less(0.7)


## 목록·단계 공격의 이름 짝 (버릇 읽기 _live가 e.data에서 찾은 광폭 전 사본): 목록과 같은 BossSpeedAfter.shift.
func test_live_marked_attack_uses_shift() -> void:
	if not BossSpeedAfter.active():
		return
	var st := DodgeBuild.stage("noryang_1598")
	var data := DodgeBuild.boss(st, DodgeBuild.home_of(st.id), 0)
	var e: Enemy = auto_free(Enemy.new())
	e.data = data
	e.set_meta(BossFrenzy.META, true)
	var a := data.patterns[0]
	assert_bool(a.has_meta(BossSpeedAfter.POST)).is_true()
	var t := BossFrenzySwap.live(e, a)
	assert_float(t.windup).is_equal_approx(BossSpeedAfter.shift(a).windup, 0.001)


## 쉼 줄이기 (12-22): 헛친 빈틈(miss_recovery)은 따로 곱 (음수면 회복 곱과 같음).
func test_waits_keep_miss_window() -> void:
	var a := EnemyAttackData.new()
	a.recovery = 1.0
	a.miss_recovery = 2.0
	a.cooldown = 1.0
	var c := a.duplicate() as EnemyAttackData
	AttackWaits.scale_into(c, a, 0.4, 0.35, 0.58)
	assert_float(c.recovery).is_equal_approx(0.4, 0.001)
	assert_float(c.miss_recovery).is_equal_approx(1.16, 0.001)
	assert_float(c.cooldown).is_equal_approx(0.35, 0.001)
	AttackWaits.scale_into(c, a, 0.4, 0.35)
	assert_float(c.miss_recovery).is_equal_approx(0.8, 0.001)  # 예전 길
	var v := load("res://data/combat/boss_speed/onslaught.tres") as BossSpeedData
	assert_float(v.miss_mult).is_greater_equal(v.recovery_mult)
	var vf := load("res://data/combat/boss_speed/vfast.tres") as BossSpeedData  # 아주 빠르게는 그대로 (광폭 전 스위치 뜻 유지)
	assert_float(vf.recovery_mult).is_equal_approx(0.58, 0.001)
	assert_float(vf.gap_mult).is_equal_approx(0.66, 0.001)
	assert_float(vf.miss_mult).is_less(0.0)


## 광폭 안 멈춤: 외침 뒤 더 쉼 0, 단계 넘김 0.6초 (틀 열다섯 모두).
func test_frames_frenzy_holds() -> void:
	for p in DirAccess.get_files_at("res://data/combat"):
		if not p.ends_with(".tres") or not (p.begins_with("boss_frame") or p.begins_with("frame_")):
			continue
		var f := load("res://data/combat/" + p) as BossFrameData
		if f == null:
			continue
		assert_float(f.frenzy_hold_extra).override_failure_message(p).is_equal(0.0)
		assert_float(f.frenzy_transition_hold).override_failure_message(p).is_equal_approx(0.6, 0.001)
