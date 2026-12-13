extends GdUnitTestSuite
## 무력화 체크 받아치기 창 (BossCheckWindows, 사용자·메인 12-10 "3 2 1 동안 붙어서 계속 치면 됨") — 셈 시작과 창 열기:
## 1장 와키자카는 셈 시작에 영웅 반대쪽으로 뒤로 내닫고 (붙어 있으면 먼저 밀치기), 뒤로 내닫기 뒤 영웅이 다가오면 흰 창(0.4초,
## 셈마다 최대 2개, 사이 0.8초)이 열린다. 창이 없는 틀(노량 등)은 지금 규칙 그대로.
## 창 안팎 맞음·잠금·욕심 벌 털기·사람 봇 7번은 test_boss_check_window_hits.

const Rig := preload("res://tests/boss_check_windows_rig.gd")
const BOSS := Rig.BOSS
const FRAME := Rig.FRAME
const SHOVE := Rig.SHOVE

var rig: Rig
var player: Player
## 시계는 rig.now (EnemyAttack.clock이 읽음): 시험 몸통은 그대로 now를 쓴다.
var now: float:
	get:
		return rig.now
	set(v):
		rig.now = v


func before_test() -> void:
	rig = Rig.new()
	rig.setup(self)
	player = rig.player
	OS.set_environment("HH_WAKI_SIMPLE", "0")  # 12-13부터 기본은 무력화 막대 A — 이 묶음은 흰 창 (시험 스위치 '흰 창')을 본다


func after_test() -> void:
	OS.set_environment("HH_WAKI_SIMPLE", "")
	Rig.teardown()


func _boss(d: EnemyData = BOSS) -> Enemy:
	return rig.boss(d)


func _armed(b: Enemy, finish_shove := true) -> BossBigBeat:
	return rig.armed(b, finish_shove)


func _open_by_approach(b: Enemy) -> void:
	rig.open_by_approach(b)


## 창 없는 틀 (노량처럼 데이터가 안 켠 것).
func _plain_frame_boss() -> Enemy:
	var d := BOSS.duplicate() as EnemyData
	d.boss_feel = BOSS.boss_feel.duplicate()
	var f := FRAME.duplicate() as BossFrameData
	f.check_window_count = 0
	f.check_backdash_px = 0.0
	f.check_feint_px = 0.0
	d.boss_feel.frame = f
	return _boss(d)


## 셈 시작 밀치기를 켠 틀 (데이터 고르기).
func _shove_boss() -> Enemy:
	var d := BOSS.duplicate() as EnemyData
	d.boss_feel = BOSS.boss_feel.duplicate()
	var f := FRAME.duplicate() as BossFrameData
	f.check_shove_attack = SHOVE
	d.boss_feel.frame = f
	return _boss(d)


func test_data_on_for_wakizaka_only_and_default_off() -> void:
	assert_bool(BossCheckWindows.on(FRAME)).is_true()
	assert_bool(BossCheckWindows.on(BossFrameData.new())).is_false()  # 스크립트 기본은 지금 규칙
	assert_float(FRAME.check_window_time).is_equal_approx(0.8, 0.001)
	assert_float(FRAME.check_window_cap).is_equal_approx(1.0, 0.001)  # 메인 12-10: 창당 상한 끔 (0.55는 읽는 봇을 더 잃게 함), 사용자 폰 판단
	assert_int(FRAME.check_window_count).is_equal(2)
	assert_float(FRAME.check_window_reach).is_between(150.0, 170.0)
	assert_float(FRAME.check_window_gap).is_greater_equal(0.8)
	assert_float(FRAME.check_backdash_px).is_between(240.0, 300.0)


func test_backdash_away_on_countdown_start() -> void:
	var b := _boss()
	_armed(b)
	assert_bool(BossBreakCheck.checking(b)).is_true()
	assert_bool(b.has_meta(BossFrameStep.STEP)).is_true()
	var s: Dictionary = b.get_meta(BossFrameStep.STEP)
	assert_float(float(s["left"])).is_equal_approx(FRAME.check_backdash_px, 0.5)
	assert_float((s["dir"] as Vector2).dot(Vector2.UP)).is_greater(0.99)  # 영웅(아래) 반대쪽
	assert_bool(BossFrameStep.can_step(b, true)).is_true()  # 체크 중에도 이어짐
	assert_vector(BossFrameStep.velocity_of(b)).is_not_equal(Vector2.INF)


## 사용자 12-10: 셈 시작에 붙어 있으면 먼저 밀쳐 내고 (붉은 충격파 예고), 친 뒤에야 뒤로 내닫는다. 그동안 창은 안 열린다.
func test_countdown_start_shoves_close_hero_then_backdashes() -> void:
	var sh: EnemyAttackData = SHOVE
	assert_object(sh).is_not_null()
	assert_int(sh.kind).is_equal(EnemyAttackData.Kind.SHOCKWAVE)  # 붉은 예고가 있는 충격파
	assert_float(sh.windup).is_greater_equal(0.4)
	assert_float(sh.pull_time).is_less_equal(0.4)  # 짧게 비틀거림 (묶기 없음)
	var b := _shove_boss()
	_armed(b, false)
	assert_bool(BossBreakCheck.checking(b)).is_true()
	assert_object(b.attack.data).is_same(sh)
	assert_int(b.attack.state).is_equal(EnemyAttack.State.WINDUP)
	assert_bool(b.has_meta(BossFrameStep.STEP)).is_false()  # 밀치기 전엔 안 물러남
	now += FRAME.check_window_gap + 1.0
	player.global_position = b.global_position + Vector2(0, 50)
	BossBreakCheck.tick(b)
	assert_int(int(b.get_meta(BossCheckWindows.OPENED, 0))).is_equal(0)  # 밀치는 중엔 창 없음
	Brace.on_strike(b)  # 쳤다
	assert_object(b.attack.data).is_not_same(sh)  # 원래 (필살) 공격으로
	BossBreakCheck.tick(b)
	assert_bool(b.has_meta(BossCheckWindows.BACK_PENDING)).is_false()
	assert_bool(b.has_meta(BossFrameStep.STEP)).is_true()  # 이제 뒤로 내닫기


func test_countdown_start_no_shove_when_hero_far() -> void:
	player.global_position = Vector2(0, SHOVE.trigger_range + 60.0)
	var b := _shove_boss()
	_armed(b, false)
	assert_bool(b.has_meta(BossCheckWindows.BACK_PENDING)).is_false()
	assert_bool(b.has_meta(BossFrameStep.STEP)).is_true()  # 멀면 곧장 뒤로 내닫기만


func test_backdash_bends_into_view() -> void:
	var view := Rect2(-200, -400, 400, 800)
	var off := BossCheckWindows.backdash(Vector2(100, 0), Vector2(0, 0), 270.0, view)  # 곧장 오른쪽은 화면 밖
	var to := Vector2(100, 0) + off
	assert_bool(view.grow(-59.0).has_point(to)).is_true()
	assert_float(to.distance_to(Vector2.ZERO)).is_greater(200.0)


func test_window_opens_on_approach_after_backdash_max_two() -> void:
	var b := _boss()
	_armed(b)
	player.global_position = Vector2(0, 100)  # 가까워도 뒤로 내닫는 중·min_at 전이면 안 열림
	BossBreakCheck.tick(b)
	assert_bool(BossCheckWindows.window_open(b)).is_false()
	b.remove_meta(BossFrameStep.STEP)
	player.global_position = Vector2(0, FRAME.check_window_reach + 80.0)  # 멀면 안 열림
	now += FRAME.check_window_min_at + 0.01
	BossBreakCheck.tick(b)
	assert_bool(BossCheckWindows.window_open(b)).is_false()
	_open_by_approach(b)
	assert_bool(BossCheckWindows.live(b)).is_true()
	assert_int(int(b.get_meta(BossCheckWindows.OPENED, 0))).is_equal(1)
	assert_bool(b.has_meta(BossFrameStep.STEP)).is_true()  # 칼을 드는 헛몸짓
	now += 0.2
	b.remove_meta(BossFrameStep.STEP)
	BossBreakCheck.tick(b)
	assert_int(int(b.get_meta(BossCheckWindows.OPENED, 0))).is_equal(1)  # 사이 0.8초 전
	_open_by_approach(b)
	_open_by_approach(b)
	assert_int(int(b.get_meta(BossCheckWindows.OPENED, 0))).is_equal(2)  # 최대 2


func test_fallback_window_when_hero_stays_away() -> void:
	assert_bool(BossCheckWindows.should_open(FRAME.check_window_fallback_at, INF, 0, 999.0, false, FRAME)).is_true()
	assert_bool(BossCheckWindows.should_open(FRAME.check_window_fallback_at, INF, 1, 999.0, false, FRAME)).is_false()
	assert_bool(BossCheckWindows.should_open(1.0, INF, 0, 100.0, true, FRAME)).is_false()  # 뒤로 내닫는 중


## 원거리 영웅(세종, 칼 없음)은 자기 사거리 + margin이 창 거리: 280px에 서서도 두 창. 사람 봇은 자기 사거리(탭 거리)에서 기다림.
func test_ranged_hero_gets_both_windows_at_standoff() -> void:
	player.hero = load("res://data/heroes/sejong.tres") as HeroData
	var r := BossCheckWindows.reach(player, FRAME)
	assert_float(r).is_equal_approx(player.hero.attack.ranged_range + FRAME.check_window_reach_margin, 0.01)
	player.hero = load("res://data/heroes/yi_sun_sin.tres") as HeroData
	assert_float(BossCheckWindows.reach(player, FRAME)).is_greater_equal(FRAME.check_window_reach)
	player.hero = load("res://data/heroes/sejong.tres") as HeroData
	var b := _boss()
	_armed(b)
	b.remove_meta(BossFrameStep.STEP)
	for k in 2:
		player.global_position = b.global_position + Vector2(0, 280)
		now += FRAME.check_window_gap + 0.01
		BossBreakCheck.tick(b)
		b.remove_meta(BossFrameStep.STEP)
	assert_int(int(b.get_meta(BossCheckWindows.OPENED, 0))).is_equal(2)
	var was := SimHuman.READ_CHECK
	SimHuman.READ_CHECK = true
	b.remove_meta(BossCheckWindows.UNTIL)
	assert_float(SimHuman.hold_dist(b, 280.0, 520.0)).is_equal(520.0)
	SimHuman.READ_CHECK = was


func test_frame_without_windows_keeps_old_rule() -> void:
	var b := _plain_frame_boss()
	_armed(b)
	assert_bool(BossBreakCheck.checking(b)).is_true()
	assert_bool(b.has_meta(BossFrameStep.STEP)).is_false()  # 뒤로 내닫기 없음
	BossBreak.chip(b, 0.001 * b.poise.gauge_max)
	assert_float(b.poise.gauge).is_greater(0.0)  # 셈 내내 깎임
	player.global_position = Vector2(0, 100)
	now += 2.5
	BossBreakCheck.tick(b)
	assert_int(int(b.get_meta(BossCheckWindows.OPENED, 0))).is_equal(0)
	BossFrame.on_hit(b)
	assert_int(int(b.get_meta(Brace.COUNT, 0))).is_equal(0)
