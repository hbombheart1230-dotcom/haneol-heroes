extends GdUnitTestSuite
## 광폭 = 쉼 없는 몰아치기 (12-22): 필살은 광폭 끝 무렵 한 번 (BossPilsalClock.enter_frenzy, BossFrameData.pilsal_frenzy_line),
## 목록 밖에서 끼우는 공격도 광폭 빠르기 (BossFrenzySwap). 와키도 같은 줄 (12-22 메인 결정, 군기 값은 그대로).

## 소다·시마즈만 40%: 25%에서는 광폭의 큰 필살이 싸움 끝에야 나왔다 (사용자 12-25 "문제가 너무 늦게 나와 마지막에만").
const CLIMAX := {&"tsushima_1419": 0.4, &"noryang_1598": 0.4}
const WAKI_FRAMES := ["res://data/combat/boss_frame.tres", "res://data/combat/boss_frame_fast.tres", "res://data/combat/boss_frame_vfast.tres"]


## 12-23 사용자 "필살 늘려": 광폭 전 줄 둘 + 광폭 절정 하나, 싸움이 길면 광폭에서도 되풀이. 필살 사이는 min_gap.
func test_clock_two_before_frenzy_one_in_frenzy_then_repeat() -> void:
	var c := BossPilsalClock.new(PackedFloat32Array([0.8, 0.58]), 27.0, 0.3)
	c.frenzy_repeat = 27.0
	c.min_gap = 15.0
	c.tick(0.79, 0.1)
	assert_bool(c.ready()).is_true()  # 첫 줄
	c.take()
	c.rest()
	c.tick(0.57, 0.1)
	assert_bool(c.pending).is_true()  # 둘째 줄: 걸리지만
	assert_bool(c.ready()).is_false()  # 앞 필살이 끝난 지 15초 전에는 안 연다
	c.tick(0.57, 15.0)
	assert_bool(c.ready()).is_true()
	c.take()
	c.rest()
	c.enter_frenzy()  # 50%에서 광폭
	c.tick(0.4, 60.0)
	assert_bool(c.pending).is_false()  # 광폭 전 되풀이는 광폭 안에서 없음
	c.tick(0.29, 0.1)
	assert_bool(c.ready()).is_true()  # 광폭 절정
	c.take()
	c.rest()
	c.tick(0.2, 26.0)
	assert_bool(c.pending).is_false()
	c.tick(0.2, 1.5)
	assert_bool(c.ready()).is_true()  # 싸움이 길어지면 27초쯤 뒤 또


func test_clock_keeps_pending_through_frenzy_and_owes_each_line() -> void:
	var c := BossPilsalClock.new(PackedFloat32Array([0.8, 0.58]), 27.0, 0.3)
	c.min_gap = 15.0
	c.tick(0.5, 0.1)  # 한 번에 두 줄을 넘음: 겹치지 않게 하나가 걸리고 하나는 그 뒤에
	assert_bool(c.pending).is_true()
	assert_int(c.owed).is_equal(1)
	c.enter_frenzy()
	assert_bool(c.pending).is_true()  # 걸어 둔 필살은 광폭이 와도 사라지지 않는다
	assert_bool(c.ready()).is_false()  # 다만 외침 뒤 곧장은 아님
	c.tick(0.5, 15.0 * c.frenzy_hold + 0.1)
	assert_bool(c.ready()).is_true()
	c.take()
	assert_bool(c.pending).is_true()  # 밀린 둘째 줄 것
	assert_int(c.owed).is_equal(0)
	c.take()
	assert_bool(c.pending).is_false()
	c.tick(0.29, 0.1)
	assert_bool(c.pending).is_true()  # 그리고 광폭 절정
	var late := BossPilsalClock.new(PackedFloat32Array([0.8, 0.6]), 27.0, 0.25)
	late.tick(0.59, 0.1)
	late.take()
	late.enter_frenzy()  # 둘째 줄 것이 걸린 채 광폭
	late.tick(0.5, 0.1)
	late.tick(0.24, 0.1)  # 그것이 아직 안 열렸는데 절정 줄: 묻히지 않고 둘
	assert_bool(late.pending).is_true()
	assert_int(late.owed).is_equal(1)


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
		assert_float(f.pilsal_frenzy_line).override_failure_message(sid).is_equal_approx(float(CLIMAX.get(StringName(sid), 0.25)), 0.001)
		for line in f.pilsal_lines:  # 줄 둘 다 광폭 뽑기(10~50%)보다 위: 광폭이 언제 와도 둘은 나온다
			assert_float(line).override_failure_message(sid).is_greater(0.5)
		assert_int(f.pilsal_lines.size()).is_equal(2)
		assert_float(f.pilsal_min_gap).is_greater_equal(15.0)
	for p: String in WAKI_FRAMES:  # 와키 틀 셋 (모드 빠름·아주 빠름 포함)
		assert_float((load(p) as BossFrameData).pilsal_frenzy_line).is_equal_approx(0.25, 0.001)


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


## 둘이 걸린 채 (하나는 owed) 하나를 가져갔다가 접히면 둘 다 남는다 (검토 12-23: 되돌린 것이 걸려 있던 것에 묻혀 하나가 빠지던 것).
func test_give_back_keeps_the_owed_one() -> void:
	var c := BossPilsalClock.new()
	c.pending = true
	c.owed = 1
	c.take()
	assert_bool(c.pending).is_true()
	assert_int(c.owed).is_equal(0)
	c.give_back()
	assert_bool(c.pending).is_true()
	assert_int(c.owed).is_equal(1)
	c.give_back()  # 거듭 불려도 더 늘지 않는다
	assert_int(c.owed).is_equal(1)
	c.take()
	c.rest()  # 끝까지 간 것은 되돌릴 것이 없다
	c.give_back()
	assert_int(c.owed).is_equal(0)
