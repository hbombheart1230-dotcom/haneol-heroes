extends GdUnitTestSuite
## 필살이 사슬 전체를 실제 틱으로 (test_boss_pilsal_dodge에서 나눔, 12-11): 서 있으면 잡혀 맞고 0.6초만 쉼, 늦게 내닫으면 그로기·휘청.
## 대장 크기 1배 사본에서도 마지막 칼을 알아보고 피하면 그로기.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
## 빠름 설정을 건 와키자카 (BossModePick, 12-10 — 원본 파일은 19.2 '지금').
var BOSS: EnemyData = BossModePick.with_mode(preload("res://data/enemies/waegun_commander.tres"), preload("res://data/enemies/waki/mode_fast.tres"))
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


func _boss(d: EnemyData = null) -> Enemy:
	var b: Enemy = sp.spawn_at(d if d else BOSS, Vector2.ZERO)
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


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyAttack.clock = Callable()
	HitRecordLog.force = false
	GameSettings.test_toggles.erase("commander_size")
	TestToggles.restore_all()
	CommanderSize._data = null


## 실제 틱으로 사슬 전체 (적 물리 틱 → 예고·친 결과, BossBreak.tick → 틀 틱, 영웅 날기): dodge면 마지막 칼 끝 무렵 내닫는다.
func _run_chain(dodge: bool, d: EnemyData = null) -> Enemy:
	var b := _boss(d)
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


## 사슬이 끝날 때 이미 더 긴 멈춤(광폭 외침·단계 무적)이 걸려 있으면 0.6초가 줄이지 않는다.
func test_fail_recover_keeps_longer_hold() -> void:
	var b := _boss()
	var bb := _armed(b)
	b.set_meta(BossPilsalDodge.LAST_OK, false)
	b.attack.hold_left = 2.0
	bb._finish(b.attack)
	assert_float(bb.left).is_equal_approx(0.6, 0.001)
	assert_float(b.attack.hold_left).is_equal_approx(2.0, 0.001)
	assert_float(b._stun_left).is_equal(0.0)


## 대장 크기 1배 (CommanderSize.shape 사본): 잡기·빠른 두 타만 그림을 따라 줄고, 마지막 칼(돌진꼴)·시작 거리 그대로,
## 마지막 칼을 그대로 알아보고(in_chain) 피하면 그로기.
func test_one_x_chain_keeps_final_and_dodge_groggy() -> void:
	HitRecordLog.force = true
	GameSettings.test_toggles["commander_size"] = 2  # 1.1배 (기본은 12-13부터 기준표 = 판정 그대로)
	TestToggles.apply()
	var k := CommanderSize.art(BOSS)
	assert_float(k).is_less(1.0)
	var d := CommanderSize.shape(BOSS)
	var src := BOSS.boss_feel.big_beat.attack
	var x := d.boss_feel.big_beat.attack
	while src:
		assert_float(x.trigger_range).is_equal(src.trigger_range)
		if src.follow_up == null:
			assert_float(x.length).is_equal(src.length)  # 마지막 칼 (돌진꼴): 데이터 길이 그대로
		elif src.kind == EnemyAttackData.Kind.CONE:
			assert_float(x.radius).is_equal_approx(src.radius * k, 0.01)
		src = src.follow_up
		x = x.follow_up
	var b := _run_chain(true, d)
	assert_int(int(b.get_meta(BossPilsalDodge.OKS, 0))).is_equal(1)
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_true()


## 아주 빠름 사본도 1배에서 마지막 칼 길이 = 데이터 길이 (검토 12-11: 마지막 칼은 칼 종류(blade_kinds)가 아님).
func test_one_x_vfast_final_blade_keeps_length() -> void:
	HitRecordLog.force = true
	TestToggles.apply()
	var vf := BossModePick.with_mode(preload("res://data/enemies/waegun_commander.tres"), preload("res://data/enemies/waki/mode_vfast.tres"))
	var src := vf.boss_feel.big_beat.attack
	var x := CommanderSize.shape(vf).boss_feel.big_beat.attack
	while src.follow_up:
		src = src.follow_up
		x = x.follow_up
	assert_bool(int(src.kind) in (load(CommanderSize.PATH) as CommanderSize).blade_kinds).is_false()
	assert_float(x.length).is_equal(src.length)
	assert_float(x.trigger_range).is_equal(src.trigger_range)
