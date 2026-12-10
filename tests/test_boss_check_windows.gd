extends GdUnitTestSuite
## 무력화 체크 받아치기 창 (BossCheckWindows, 사용자·메인 12-10 "3 2 1 동안 붙어서 계속 치면 됨"): 1장 와키자카는
## 셈 시작에 영웅 반대쪽으로 뒤로 내닫고, 셈 동안 평소 맞음은 게이지를 안 깎으며, 흰 창(1.0·2.2초, 0.4초) 안 맞음만 × k,
## 창 밖에서 때리면 곧장 욕심 벌 털기 (창 사이 칸마다 한 번, 영웅 무적이면 안 함). 창이 없는 틀(노량 등)은 지금 규칙 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")
const FRAME := preload("res://data/combat/boss_frame.tres")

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


func after_test() -> void:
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


func _armed(b: Enemy) -> BossBigBeat:
	var bb := BossBigBeat.attach(b, b.data.boss_feel.big_beat)
	b.health.current = int(b.health.max * 0.69)
	bb.tick(0.05)
	return bb


## 창 없는 틀 (노량처럼 데이터가 안 켠 것).
func _plain_frame_boss() -> Enemy:
	var d := BOSS.duplicate() as EnemyData
	d.boss_feel = BOSS.boss_feel.duplicate()
	var f := FRAME.duplicate() as BossFrameData
	f.check_windows = PackedFloat32Array()
	f.check_backdash_px = 0.0
	f.check_feint_px = 0.0
	d.boss_feel.frame = f
	return _boss(d)


func test_data_on_for_wakizaka_only_and_default_off() -> void:
	assert_bool(BossCheckWindows.on(FRAME)).is_true()
	assert_bool(BossCheckWindows.on(BossFrameData.new())).is_false()  # 스크립트 기본은 지금 규칙
	assert_float(FRAME.check_window_time).is_equal_approx(0.4, 0.001)
	assert_int(FRAME.check_windows.size()).is_between(1, 2)
	assert_float(FRAME.check_windows[-1] + FRAME.check_window_time).is_less(FRAME.check_time)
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


func test_backdash_bends_into_view() -> void:
	var view := Rect2(-200, -400, 400, 800)
	var off := BossCheckWindows.backdash(Vector2(100, 0), Vector2(0, 0), 270.0, view)  # 곧장 오른쪽은 화면 밖
	var to := Vector2(100, 0) + off
	assert_bool(view.grow(-59.0).has_point(to)).is_true()
	assert_float(to.distance_to(Vector2.ZERO)).is_greater(200.0)


func test_hits_outside_window_do_not_drain_inside_drain_by_k() -> void:
	player.hero = load("res://data/heroes/yi_sun_sin.tres") as HeroData
	var b := _boss()
	_armed(b)
	BossBreak.chip(b, 0.001 * b.poise.gauge_max)
	assert_float(b.poise.gauge).is_equal(0.0)
	now += FRAME.check_windows[0] + 0.01
	BossBreakCheck.tick(b)
	assert_bool(BossCheckWindows.window_open(b)).is_true()
	assert_int(int(b.get_meta(BossCheckWindows.OPENED, 0))).is_equal(1)
	BossBreak.chip(b, 0.001 * b.poise.gauge_max)
	var want := 0.001 * FRAME.check_k[&"yi_sun_sin"] * FRAME.check_window_k_mult / maxf(BOSS.boss_feel.break_gauge_mult, 0.0001) if BOSS.boss_feel.break_gauge_mult > 0.0 else 0.001 * FRAME.check_k[&"yi_sun_sin"] * FRAME.check_window_k_mult
	assert_float(b.poise.gauge / b.poise.gauge_max).is_equal_approx(want, 0.0001)
	now += FRAME.check_window_time + 0.01
	assert_bool(BossCheckWindows.window_open(b)).is_false()
	var g := b.poise.gauge
	BossBreak.chip(b, 0.001 * b.poise.gauge_max)
	assert_float(b.poise.gauge).is_equal(g)
	now = 100.0 + FRAME.check_windows[1] + 0.01
	BossBreakCheck.tick(b)
	assert_int(int(b.get_meta(BossCheckWindows.OPENED, 0))).is_equal(2)  # 둘째 창


func test_outside_hit_triggers_greed_once_per_gap() -> void:
	var b := _boss()
	var bb := _armed(b)
	var pilsal := b.data.boss_feel.big_beat.attack
	BossFrame.on_hit(b)
	assert_object(b.attack.data).is_same(FRAME.greed_attack)
	assert_int(b.attack.state).is_equal(EnemyAttack.State.WINDUP)
	assert_bool(b.has_meta(BossFrameGreed.PUNISH)).is_true()
	bb.tick(0.05)
	assert_int(bb.state).is_equal(BossBigBeat.State.RUN)  # 털기는 필살 시작이 아님
	BossFrameGreed.on_strike(b)  # 친 뒤: 필살 공격·잠금 되돌림
	assert_object(b.attack.data).is_same(pilsal)
	assert_bool(b.attack.has_meta(BossBigBeat.LOCK)).is_true()
	b.attack.state = EnemyAttack.State.READY
	BossFrameGreed.restore_if_dropped(b)
	assert_bool(b.has_meta(BossFrameGreed.PUNISH)).is_false()
	var n := int(b.get_meta(BossFrameGreed.COUNT, 0))
	BossFrame.on_hit(b)  # 같은 칸: 두 번째는 없음
	assert_int(int(b.get_meta(BossFrameGreed.COUNT, 0))).is_equal(n)
	bb.tick(0.05)
	assert_bool(bb._started).is_false()


func test_inside_window_hit_does_not_punish_and_invulnerable_hero_is_safe() -> void:
	var b := _boss()
	_armed(b)
	b.set_meta(BossCheckWindows.UNTIL, now + 0.4)
	BossFrame.on_hit(b)
	assert_int(int(b.get_meta(BossFrameGreed.COUNT, 0))).is_equal(0)
	b.remove_meta(BossCheckWindows.UNTIL)
	player.grant_invulnerability(1.0)
	BossFrame.on_hit(b)  # 내닫기 무적: 빠져나갈 수 있다
	assert_int(int(b.get_meta(BossFrameGreed.COUNT, 0))).is_equal(0)


func test_frame_without_windows_keeps_old_rule() -> void:
	var b := _plain_frame_boss()
	_armed(b)
	assert_bool(BossBreakCheck.checking(b)).is_true()
	assert_bool(b.has_meta(BossFrameStep.STEP)).is_false()  # 뒤로 내닫기 없음
	BossBreak.chip(b, 0.001 * b.poise.gauge_max)
	assert_float(b.poise.gauge).is_greater(0.0)  # 셈 내내 깎임
	now += 1.5
	BossBreakCheck.tick(b)
	assert_int(int(b.get_meta(BossCheckWindows.OPENED, 0))).is_equal(0)
	BossFrame.on_hit(b)
	assert_int(int(b.get_meta(BossFrameGreed.COUNT, 0))).is_equal(0)
