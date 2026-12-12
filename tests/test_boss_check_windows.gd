extends GdUnitTestSuite
## 무력화 체크 받아치기 창 (BossCheckWindows, 사용자·메인 12-10 "3 2 1 동안 붙어서 계속 치면 됨"): 1장 와키자카는
## 셈 시작에 영웅 반대쪽으로 뒤로 내닫고, 셈 동안 평소 맞음은 게이지를 안 깎으며, 뒤로 내닫기 뒤 영웅이 다가오면 흰 창(0.4초,
## 셈마다 최대 2개, 사이 0.8초)이 열려 그 안 맞음만 × k. 창 밖에서 일부러 치면 다음 창이 잠기고 (깎기 0, 먹빛 표시),
## 곧장 욕심 벌 털기 (창 사이 칸마다 한 번, 영웅 무적이면 안 함). 창이 없는 틀(노량 등)은 지금 규칙 그대로.
## 사람 봇 7번 (HH_HUMAN_READ_CHECK): 셈 동안 잠기지 않은 창이 열리고 반응 지연이 지나야 친다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")
const FRAME := preload("res://data/combat/boss_frame.tres")
const SHOVE := preload("res://data/combat/check_shove_attack.tres")  # 셈 시작 밀치기 (기본 틀엔 없음, 19.2 그대로)

var player: Player
var sp: EnemySpawner
var now := 100.0


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 100)
	player.health.max = 200
	player.health.current = 200
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	now = 100.0
	EnemyAttack.clock = func() -> float: return now
	OS.set_environment("HH_WAKI_SIMPLE", "0")  # 12-13부터 기본은 무력화 막대 A — 이 묶음은 흰 창 (시험 스위치 '흰 창')을 본다


func after_test() -> void:
	OS.set_environment("HH_WAKI_SIMPLE", "")
	EnemyAttack.active_windups = 0
	EnemyAttack.clock = Callable()


func _boss(d: EnemyData = BOSS) -> Enemy:
	var b: Enemy = sp.spawn_at(d, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	b.attack.state = EnemyAttack.State.READY
	b.attack.hold_left = 0.0
	b.attack._cooldown = 0.0
	return b


## finish_shove: 셈 시작 밀치기를 친 것으로 끝내고 뒤로 내닫기까지 (밀치기 자체를 보는 시험은 false).
func _armed(b: Enemy, finish_shove := true) -> BossBigBeat:
	var bb := BossBigBeat.attach(b, b.data.boss_feel.big_beat)
	b.health.current = int(b.health.max * 0.69)
	bb.tick(0.05)
	if finish_shove and b.has_meta(BossCheckWindows.BACK_PENDING):
		bb.tick(0.01)  # 밀치기 예고 동안 큰 박자가 한 틱 (게임은 매 틱)
		Brace.on_strike(b)
		b.attack.state = EnemyAttack.State.READY  # 친 뒤 준비로 (물리 없이)
		Brace.restore_if_dropped(b)  # 게임은 매 틱 (BossFrame.tick)
		BossBreakCheck.tick(b)
	return bb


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


## 셈 시작 밀치기를 켠 틀 (데이터 고르기).
func _shove_boss() -> Enemy:
	var d := BOSS.duplicate() as EnemyData
	d.boss_feel = BOSS.boss_feel.duplicate()
	var f := FRAME.duplicate() as BossFrameData
	f.check_shove_attack = SHOVE
	d.boss_feel.frame = f
	return _boss(d)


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


## 뒤로 내닫기가 끝나고 셈 min_at초 뒤, 영웅이 창 거리 안이면 창을 연다.
func _open_by_approach(b: Enemy) -> void:
	b.remove_meta(BossFrameStep.STEP)  # 뒤로 내닫기 끝 (물리 없이)
	player.global_position = b.global_position + Vector2(0, FRAME.check_window_reach - 10.0)
	now += FRAME.check_window_gap + 0.01
	BossBreakCheck.tick(b)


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


func test_hits_outside_window_do_not_drain_inside_drain_by_k() -> void:
	player.hero = load("res://data/heroes/yi_sun_sin.tres") as HeroData
	var b := _boss()
	_armed(b)
	BossBreak.chip(b, 0.001 * b.poise.gauge_max)
	assert_float(b.poise.gauge).is_equal(0.0)
	_open_by_approach(b)
	BossBreak.chip(b, 0.001 * b.poise.gauge_max)
	var gm := BOSS.boss_feel.break_gauge_mult if BOSS.boss_feel.break_gauge_mult > 0.0 else 1.0
	assert_float(b.poise.gauge / b.poise.gauge_max).is_equal_approx(0.001 * FRAME.check_k[&"yi_sun_sin"] * FRAME.check_window_k_mult / gm, 0.0001)
	now += FRAME.check_window_time + 0.01
	var g := b.poise.gauge
	BossBreak.chip(b, 0.001 * b.poise.gauge_max)
	assert_float(b.poise.gauge).is_equal(g)


## 잠금: 창 밖에서 손 탭으로 친 맞음 → 다음 창은 열리지만 깎기 0, 잠긴 창 수 기록. 자동 평타(손 탭 아님)는 잠그지 않음.
func test_outside_deliberate_hit_locks_next_window() -> void:
	var atk := AutoAttack.new()
	atk.name = "AutoAttack"
	player.add_child(atk)
	var b := _boss()
	_armed(b)
	atk._since_manual = INF  # 자동 평타
	player.grant_invulnerability(0.5)  # 털기는 빼고 잠금만 본다
	BossFrame.on_hit(b)
	assert_bool(bool(b.get_meta(BossCheckWindows.LOCK_NEXT, false))).is_false()
	atk._since_manual = 0.1  # 손 탭
	BossFrame.on_hit(b)
	assert_bool(bool(b.get_meta(BossCheckWindows.LOCK_NEXT, false))).is_true()
	_open_by_approach(b)
	assert_bool(BossCheckWindows.window_open(b)).is_true()
	assert_bool(BossCheckWindows.live(b)).is_false()
	assert_int(int(b.get_meta(BossCheckWindows.LOCKS, 0))).is_equal(1)
	BossBreak.chip(b, 0.01 * b.poise.gauge_max)
	assert_float(b.poise.gauge).is_equal(0.0)  # 잠긴 창은 안 깎음
	var fx: FxLayer = auto_free(FxLayer.new())
	add_child(fx)
	BossCheckWindows.lock_mark(b, fx, player, FRAME)
	assert_int(fx.record_count()).is_equal(3)  # 먹빛 고리 + 엇갈린 두 획
	var c := FRAME.check_lock_color
	assert_bool(c.r < 0.5 and c.g < 0.5 and c.b < 0.5).override_failure_message("먹빛 (빨강·금빛·흰빛 아님)").is_true()


## 낸 때로 판단 (12-10 세종 화살): 창 안에서 낸 손 탭이 닫힌 뒤 0.3초에 닿으면 깎고 안 잠금, grace 뒤면 안 깎음,
## 창 열리기 전에 낸 것은 여전히 잠금. 붙어 치는 칼(창 안에 닿음)은 그대로.
func _manual(atk: AutoAttack, at: float) -> void:
	atk._since_manual = now - at


func test_projectile_released_inside_window_counts_after_close() -> void:
	player.hero = load("res://data/heroes/sejong.tres") as HeroData
	var atk := AutoAttack.new()
	atk.name = "AutoAttack"
	player.add_child(atk)
	var b := _boss()
	_armed(b)
	_open_by_approach(b)
	var opened := now
	var shot := opened + 0.2  # 창 안에서 쏨
	now = opened + FRAME.check_window_time + 0.3  # 닫힌 뒤 0.3초에 닿음
	_manual(atk, shot)
	assert_bool(BossCheckWindows.live(b)).is_false()
	assert_bool(BossCheckWindows.drains(b, FRAME)).is_true()
	player.grant_invulnerability(0.1)
	BossFrame.on_hit(b)
	assert_bool(bool(b.get_meta(BossCheckWindows.LOCK_NEXT, false))).is_false()
	assert_int(int(b.get_meta(Brace.COUNT, 0))).is_equal(0)
	BossBreak.chip(b, 0.001 * b.poise.gauge_max)
	assert_float(b.poise.gauge).is_greater(0.0)
	now = opened + FRAME.check_window_time + FRAME.check_window_grace + 0.05  # grace 뒤
	_manual(atk, shot)
	var g := b.poise.gauge
	assert_bool(BossCheckWindows.drains(b, FRAME)).is_false()
	BossBreak.chip(b, 0.001 * b.poise.gauge_max)
	assert_float(b.poise.gauge).is_equal(g)


func test_input_before_window_still_locks_and_melee_unchanged() -> void:
	var atk := AutoAttack.new()
	atk.name = "AutoAttack"
	player.add_child(atk)
	var b := _boss()
	_armed(b)
	_open_by_approach(b)
	var opened := now
	now = opened + FRAME.check_window_time + 0.02
	_manual(atk, opened - 0.05)  # 열리기 전에 낸 것
	var li := FRAME.check_lock_input
	(FRAME as BossFrameData).set("check_lock_input", 1.0)  # 창이 0.8초라 그 뒤에 닿는 것도 '일부러'로 보게 (시험만)
	player.grant_invulnerability(0.1)
	BossFrame.on_hit(b)
	(FRAME as BossFrameData).set("check_lock_input", li)
	assert_bool(bool(b.get_meta(BossCheckWindows.LOCK_NEXT, false))).is_true()
	assert_bool(BossCheckWindows.released(Vector3(1.0, 1.4, 0.0), 1.2, 1.5, 0.5)).is_true()
	assert_bool(BossCheckWindows.released(Vector3(1.0, 1.4, 1.0), 1.2, 1.5, 0.5)).is_false()  # 잠긴 창
	assert_bool(BossCheckWindows.released(Vector3(1.0, 1.4, 0.0), 0.9, 1.2, 0.5)).is_false()  # 열리기 전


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


## 창 하나는 게이지의 check_window_cap까지만 — 두 창을 다 채워야 깸.
func test_one_window_cannot_break_two_can() -> void:
	var b := _boss()
	var fr: BossFrameData = BossFrame.of(b)  # 이 우두머리가 쓰는 틀
	var was := fr.check_window_cap
	fr.check_window_cap = 0.55  # 상한 장치 시험 (1장 데이터는 1.0 = 끔)
	_armed(b)
	_open_by_approach(b)
	BossBreak.chip(b, 10.0 * b.poise.gauge_max)
	assert_bool(BossBreak.broken(b)).is_false()
	assert_float(b.poise.gauge / b.poise.gauge_max).is_equal_approx(0.55, 0.001)
	now += FRAME.check_window_time + FRAME.check_window_grace + 0.01
	_open_by_approach(b)
	assert_bool(BossCheckWindows.live(b)).is_true()
	BossBreak.chip(b, 10.0 * b.poise.gauge_max)
	assert_bool(BossBreak.broken(b)).is_true()
	fr.check_window_cap = was


## 사람 봇 7번: 셈 동안 창 밖엔 안 치고, 잠기지 않은 창이 열려도 반응 지연 뒤에 친다. 끄면 늘 친다.
func test_reading_bot_holds_taps_outside_windows() -> void:
	var was := SimHuman.READ_CHECK
	SimHuman.reset()
	var b := _boss()
	_armed(b)
	SimHuman.READ_CHECK = false
	assert_bool(SimHuman.may_hit(b, now)).is_true()
	SimHuman.READ_CHECK = true
	assert_bool(SimHuman.may_hit(b, now)).is_false()
	assert_float(SimHuman.hold_dist(b, 90.0)).is_equal_approx(FRAME.check_window_reach - SimHuman.READ_IN, 0.01)
	_open_by_approach(b)
	assert_bool(SimHuman.may_hit(b, now)).is_false()  # 막 열림: 아직 못 알아챔
	assert_bool(SimHuman.may_hit(b, now + SimHuman.READ_MAX + 0.01)).is_true()
	assert_float(SimHuman.hold_dist(b, 90.0)).is_equal(90.0)  # 창 동안 다가가 침
	SimHuman.READ_CHECK = was
	SimHuman.reset()


func test_outside_hit_triggers_greed_once_per_gap() -> void:
	var b := _boss()
	var bb := _armed(b)
	var pilsal := b.data.boss_feel.big_beat.attack
	BossFrame.on_hit(b)
	assert_object(b.attack.data).is_same(FRAME.brace.attack)
	assert_int(b.attack.state).is_equal(EnemyAttack.State.WINDUP)
	assert_bool(b.has_meta(Brace.PUNISH)).is_true()
	bb.tick(0.05)
	assert_int(bb.state).is_equal(BossBigBeat.State.RUN)  # 털기는 필살 시작이 아님
	Brace.on_strike(b)  # 친 뒤: 필살 공격·잠금 되돌림
	assert_object(b.attack.data).is_same(pilsal)
	assert_bool(b.attack.has_meta(BossBigBeat.LOCK)).is_true()
	b.attack.state = EnemyAttack.State.READY
	Brace.restore_if_dropped(b)
	assert_bool(b.has_meta(Brace.PUNISH)).is_false()
	var n := int(b.get_meta(Brace.COUNT, 0))
	BossFrame.on_hit(b)  # 같은 칸: 두 번째는 없음
	assert_int(int(b.get_meta(Brace.COUNT, 0))).is_equal(n)
	bb.tick(0.05)
	assert_bool(bb._started).is_false()


func test_inside_window_hit_does_not_punish_and_invulnerable_hero_is_safe() -> void:
	var b := _boss()
	_armed(b)
	b.set_meta(BossCheckWindows.UNTIL, now + 0.4)
	BossFrame.on_hit(b)
	assert_int(int(b.get_meta(Brace.COUNT, 0))).is_equal(0)
	b.remove_meta(BossCheckWindows.UNTIL)
	player.grant_invulnerability(1.0)
	BossFrame.on_hit(b)  # 내닫기 무적: 빠져나갈 수 있다
	assert_int(int(b.get_meta(Brace.COUNT, 0))).is_equal(0)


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
