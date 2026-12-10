extends GdUnitTestSuite
## 필살이 시험 (12-10, 와키자카 1장): 잡기(붉은 좁은 부채 0.5초) → 붙잡힘 0.8초 → 트인 쪽으로 던짐 → 곧장 마지막 칼,
## 못 잡으면 빠른 두 타(0.4초) → 마지막 칼(0.8초, 늦은 다시 겨눔). 칠 때 − 0.25초 자리가 칼 안이었고 내닫기로 피하면 그로기,
## 맞으면 피해만. 셈 막대·받아치기 창 없음. 다른 틀(피하기 꺼짐)은 그대로. 버티기 하나로 (우두머리·정예), 시뮬 우두머리 기절 칸.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
## 빠름 설정을 건 와키자카 (BossModePick, 12-10 — 원본 파일은 19.2 '지금').
var BOSS: EnemyData = BossModePick.with_mode(preload("res://data/enemies/waegun_commander.tres"), preload("res://data/enemies/waki/mode_fast.tres"))
const ELITE := preload("res://data/enemies/cc2_frog_elite.tres")
const FRAME := preload("res://data/combat/boss_frame_fast.tres")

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
	player._since_dash_start = 99.0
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


func _boss() -> Enemy:
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	b.attack.state = EnemyAttack.State.READY
	b.attack.hold_left = 0.0
	b.attack._cooldown = 0.0
	return b


## 필살을 건다 (체력 0.69, 줄 0.7).
func _armed(b: Enemy) -> BossBigBeat:
	var bb := BossBigBeat.attach(b, b.data.boss_feel.big_beat)
	b.health.current = int(b.health.max * 0.69)
	bb.tick(0.05)
	return bb


func _chain() -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	var x: EnemyAttackData = BOSS.boss_feel.big_beat.attack
	while x:
		out.append(x)
		x = x.follow_up
	return out


## 마지막 칼 예고를 연다 (사슬 다음 타로).
func _final_windup(b: Enemy) -> EnemyAttack:
	var a := b.attack
	AttackSwap.relock(a, _chain()[3], false)
	a.state = EnemyAttack.State.READY
	a._chained = true
	assert_bool(a.begin_windup(b.global_position, player)).is_true()
	EnemyActions.on_windup(b)
	return a


## 예고가 left초 남은 때로 감고 매 틱 일 (다시 겨눔·자리 기록).
func _at(b: Enemy, left: float) -> void:
	b.attack._timer = left
	BossPilsalDodge.tick(b, FRAME)


func test_chain_data_grab_two_quick_final() -> void:
	var c := _chain()
	assert_int(c.size()).is_equal(4)
	assert_int(c[0].kind).is_equal(EnemyAttackData.Kind.CONE)  # 잡기: 좁은 붉은 부채 0.5초
	assert_float(c[0].windup).is_equal_approx(0.5, 0.001)
	assert_float(c[0].angle_degrees).is_less_equal(45.0)
	assert_bool(BossPilsalDodge.grab_like(c[0])).is_true()
	for q in [c[1], c[2]]:
		assert_float(q.windup).is_equal_approx(0.4, 0.001)
		assert_int(BossFrame.hit_damage(_boss(), q, player)).is_equal(16)  # 8%
	assert_object(c[3].follow_up).is_null()
	assert_bool(FRAME.pilsal_dodge).is_true()
	var b := _boss()
	_armed(b)
	assert_int(BossFrame.hit_damage(b, c[0], player)).is_equal(10)  # 잡기 5%
	assert_int(BossFrame.hit_damage(b, c[3], player)).is_equal(roundi(200 * FRAME.pilsal_hit_frac))  # 마지막 칼 35%
	assert_bool(BossPilsalDodge.final(b, c[3])).is_true()
	assert_bool(BossPilsalDodge.final(b, c[1])).is_false()
	var alt := EnemyAttackData.new()
	alt.push_distance = 320.0
	assert_bool(BossPilsalDodge.grab_like(alt)).is_false()


func test_no_countdown_check_or_windows() -> void:
	var b := _boss()
	var bb := _armed(b)
	assert_int(bb.state).is_equal(BossBigBeat.State.RUN)
	assert_object(b.attack.data).is_same(_chain()[0])
	assert_bool(BossBreakCheck.checking(b)).is_false()
	assert_bool(b.has_meta(BossBreakCheck.UNTIL)).is_false()
	assert_float(b.attack.hold_left).is_less_equal(BOSS.boss_feel.big_beat.cue + 0.01)  # 외침 한 박자만 (3초 셈 없음)
	assert_bool(BossCheckWindows.on(BossFrame.of(b))).is_false()  # 받아치기 창은 '지금' 틀만 (데이터로 고름)
	assert_float(float(FRAME.get("check_time"))).is_equal(0.0)
	assert_object(FRAME.get("check_shove_attack")).is_null()


func test_grab_holds_throws_then_final() -> void:
	var b := _boss()
	_armed(b)
	var a := b.attack
	a.state = EnemyAttack.State.RECOVER
	BossPilsalDodge.on_strike(b, EnemyAttack.Result.HIT)
	assert_bool(player.knock.held()).is_true()
	assert_float(a._timer).is_equal_approx(FRAME.pilsal_grab_hold + FRAME.pilsal_throw_time, 0.001)
	var start := player.global_position
	var moved := Vector2.ZERO
	for i in 7:  # 0.7초: 붙잡힘 — 안 움직이고 내닫기 안 됨
		moved += player.compute_velocity(0.1) * 0.1
	assert_float(moved.length()).is_less(0.5)
	assert_bool(player.request_dash(Vector2.RIGHT)).is_false()
	for i in 50:  # 남은 붙잡힘 + 던짐
		if not player.knock.active():
			break
		moved += player.compute_velocity(0.01) * 0.01
	assert_float(moved.length()).is_equal_approx(FRAME.pilsal_throw_px, 12.0)
	assert_float(moved.normalized().dot((start - b.global_position).normalized())).is_greater(0.6)  # 우두머리 반대쪽 (트인 곳)
	player.compute_velocity(0.016)
	assert_bool(player.knock.active()).is_false()  # 발로 내려섬: 곧장 내닫기 가능
	a._next_pattern(INF)
	assert_object(a.data).is_same(_chain()[3])  # 빠른 두 타 건너뛰고 마지막 칼
	assert_int(int(b.get_meta(BossPilsalDodge.GRABS))).is_equal(1)


func test_missed_grab_goes_to_quick_strikes() -> void:
	var b := _boss()
	_armed(b)
	var a := b.attack
	a.state = EnemyAttack.State.RECOVER
	BossPilsalDodge.on_strike(b, EnemyAttack.Result.MISSED)
	assert_bool(player.knock.active()).is_false()
	a._next_pattern(INF)
	assert_object(a.data).is_same(_chain()[1])


func test_final_keeps_windup_and_reaims_late() -> void:
	var b := _boss()
	_armed(b)
	player._since_dash_start = 0.1  # 막 내닫음: 내닫기 읽기도 마지막 칼 예고는 줄이지 않는다
	var a := _final_windup(b)
	player._since_dash_start = 99.0
	assert_float(a._timer).is_equal_approx(FRAME.pilsal_final_windup, 0.001)
	player.global_position = Vector2(250, 100)  # 일찍 비켜 섬
	_at(b, FRAME.pilsal_reaim_at + 0.05)
	assert_bool(a.contains(player.global_position)).is_false()
	_at(b, FRAME.pilsal_reaim_at - 0.01)
	assert_bool(a.contains(player.global_position)).is_true()  # 늦게 다시 겨눔
	assert_float(a.aim_dir.dot(Vector2(250, 100).normalized())).is_greater(0.99)


func test_dodge_opens_groggy() -> void:
	var b := _boss()
	_armed(b)
	var a := _final_windup(b)
	_at(b, FRAME.pilsal_reaim_at - 0.01)
	_at(b, FRAME.pilsal_dodge_lookback - 0.01)
	assert_bool(b.has_meta(BossPilsalDodge.SNAP)).is_true()
	player._dash_time_left = 0.15  # 칠 때 내닫는 중 (무적)
	var r := EnemyAttackHit.strike(a, player)
	assert_int(r).is_equal(EnemyAttack.Result.EVADED)
	a.state = EnemyAttack.State.RECOVER
	BossPilsalDodge.on_strike(b, r)
	assert_bool(BossBreak.broken(b)).is_true()
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_true()
	assert_float(b._stun_left).is_equal_approx(FRAME.groggy_time, 0.01)
	assert_int(int(b.get_meta(BossPilsalDodge.OKS))).is_equal(1)
	assert_int(player.health.current).is_equal(200)


func test_hit_or_standing_still_no_groggy() -> void:
	var b := _boss()
	_armed(b)
	var a := _final_windup(b)
	_at(b, FRAME.pilsal_reaim_at - 0.01)
	_at(b, FRAME.pilsal_dodge_lookback - 0.01)
	var r := EnemyAttackHit.strike(a, player)  # 서 있음
	assert_int(r).is_equal(EnemyAttack.Result.HIT)
	a.state = EnemyAttack.State.RECOVER
	BossPilsalDodge.on_strike(b, r)
	assert_bool(BossBreak.broken(b)).is_false()
	assert_int(player.health.current).is_equal(200 - roundi(200 * FRAME.pilsal_hit_frac))
	assert_int(int(b.get_meta(BossPilsalDodge.FAILS))).is_equal(1)


func test_early_dash_out_is_reaimed_and_hit() -> void:
	var b := _boss()
	_armed(b)
	var a := _final_windup(b)
	a._evaded = true  # 다시 겨눔 전에 내닫아 빠져나감
	player.global_position = Vector2(250, 100)
	_at(b, FRAME.pilsal_reaim_at - 0.01)
	assert_bool(a._evaded).is_false()
	_at(b, FRAME.pilsal_dodge_lookback - 0.01)
	var r := EnemyAttackHit.strike(a, player)
	assert_int(r).is_equal(EnemyAttack.Result.HIT)
	assert_bool(BossPilsalDodge.dodged(r, true)).is_false()
	assert_bool(BossPilsalDodge.dodged(EnemyAttack.Result.EVADED, false)).is_false()  # 그때 칼 밖: 피한 것 아님
	assert_bool(BossPilsalDodge.dodged(EnemyAttack.Result.EVADED, true)).is_true()
	assert_bool(BossPilsalDodge.dodged(EnemyAttack.Result.MISSED, true)).is_true()  # 다시 겨눈 뒤 칼 길에서 벗어남도 피함 (측정 12-10)
	assert_bool(BossPilsalDodge.dodged(EnemyAttack.Result.MISSED, false)).is_false()  # 처음부터 닿지 않던 자리


## 피하기가 꺼진 틀 (노량처럼): 사슬은 그냥 필살 피해, 마지막 칼 판정·잡기 없음 (지금 규칙 그대로).
func test_dodge_off_frame_unchanged() -> void:
	FRAME.set("pilsal_dodge", false)
	var b := _boss()
	_armed(b)
	var c := _chain()
	assert_bool(BossPilsalDodge.final(b, c[3])).is_false()
	assert_int(BossFrame.hit_damage(b, c[1], player)).is_equal(roundi(200 * FRAME.pilsal_hit_frac))
	b.attack.state = EnemyAttack.State.RECOVER
	BossPilsalDodge.on_strike(b, EnemyAttack.Result.HIT)
	assert_bool(player.knock.active()).is_false()
	FRAME.set("pilsal_dodge", true)


func test_brace_one_system_boss_and_elite() -> void:
	var b := _boss()
	assert_object(Brace.data_of(b)).is_same(FRAME.brace)
	var el: Enemy = sp.spawn_at(ELITE, Vector2(0, 40))
	el.set_physics_process(false)
	assert_bool(Brace.elite(el)).is_true()
	var ed := Brace.data_of(el)
	assert_object(ed).is_same(CommanderKit.data().brace)
	assert_object(ed.attack).is_not_null()
	assert_bool(FRAME.brace.dash_resets and not ed.dash_resets).is_true()  # 다른 것은 데이터뿐
	el.attack.state = EnemyAttack.State.READY
	el.attack._cooldown = 0.0
	el.attack.last_kind = -1
	var t := 0.0
	while t <= ed.streak_time + 0.3:  # 마지막 맞음이 streak_time을 넘게
		Brace.on_hit(el)
		now += 0.3
		t += 0.3
	assert_object(el.attack.data).is_same(ed.attack)
	assert_int(int(el.get_meta(Brace.COUNT))).is_equal(1)


func test_sim_counters_boss_cc_columns() -> void:
	var b := _boss()
	var ctr := SimCounters.new()
	b._stun_left = 1.0
	ctr.tick_boss(b, 0.5)
	ctr.tick_boss(b, 0.5)
	b._stun_left = 0.0
	ctr.tick_boss(b, 0.5)
	b._stun_left = 1.0
	ctr.tick_boss(b, 0.25)
	var res := {}
	ctr.write(res)
	assert_float(float(res["boss_cc_t"])).is_equal_approx(1.25, 0.001)
	assert_float(float(res["boss_cc_max"])).is_equal_approx(1.0, 0.001)


## 실제 틱으로 사슬 전체 (적 물리 틱 → 예고·친 결과, BossBreak.tick → 틀 틱, 영웅 날기): dodge면 마지막 칼 끝 무렵 내닫는다.
func _run_chain(dodge: bool) -> Enemy:
	var b := _boss()
	var bb := _armed(b)
	var dt := 0.02
	var t := 0.0
	while t < 8.0 and bb.state == BossBigBeat.State.RUN:
		var a := b.attack
		if dodge and a.state == EnemyAttack.State.WINDUP and BossPilsalDodge.final(b, a.data) and a._timer <= 0.15 and not player.is_dashing():
			player._dash_time_left = 0.2
		b._physics_process(dt)
		BossBreak.tick(b, dt)
		bb.tick(dt)
		player.global_position += player.compute_velocity(dt) * dt
		player._dash_time_left = maxf(player._dash_time_left - dt, 0.0)
		player._hurt_cd = maxf(player._hurt_cd - dt, 0.0)  # 영웅 물리 틱이 꺼져 있어 맞은 뒤 무적을 여기서 줄임
		now += dt
		t += dt
	return b


func test_full_chain_standing_grabbed_then_hit() -> void:
	var b := _run_chain(false)
	assert_int(int(b.get_meta(BossPilsalDodge.GRABS, 0))).is_equal(1)
	assert_int(int(b.get_meta(BossPilsalDodge.FAILS, 0))).is_equal(1)
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_false()
	assert_int(player.health.current).is_less_equal(200 - 10 - roundi(200 * FRAME.pilsal_hit_frac))


func test_full_chain_late_dash_opens_groggy() -> void:
	var b := _run_chain(true)
	assert_int(int(b.get_meta(BossPilsalDodge.OKS, 0))).is_equal(1)
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_true()


## 메인 12-11: 마지막 칼을 맞으면 휘청 없이 fail_recover초(0.6)만, 피했으면 휘청(down_time) + 그로기.
func test_failed_final_short_recover() -> void:
	assert_float(BOSS.boss_feel.big_beat.fail_recover).is_equal_approx(0.6, 0.001)
	var b := _run_chain(false)
	var bb := BossBigBeat.of(b)
	assert_int(bb.state).is_equal(BossBigBeat.State.DOWN)
	assert_float(bb.left).is_less_equal(0.6)
	assert_float(b._stun_left).is_equal(0.0)  # 휘청 없음
	assert_float(b.attack.hold_left).is_less_equal(0.6)


func test_dodged_final_reels() -> void:
	var c := _run_chain(true)
	assert_int(int(c.get_meta(BossPilsalDodge.OKS, 0))).is_equal(1)
	var cb := BossBigBeat.of(c)
	assert_int(cb.state).is_equal(BossBigBeat.State.DOWN)
	assert_float(cb.left).is_greater(2.0)  # down_time 휘청 창
	assert_float(c._stun_left).is_greater(2.0)
