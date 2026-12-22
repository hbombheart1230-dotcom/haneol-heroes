extends GdUnitTestSuite
## 와키 군기 고침 셋 (12-22 사용자 '응 고쳐'): ① 미리 다 꺾어도 기꺾 + 그로기 (한 판에 한 번, 정리로 쓰러진 것 있으면 없음),
## ② 막는 배율 남은 수로 1 / .8 / .5 / .2, ③ 와키가 꽂은 군기 둘레 영웅 느려짐 없음 (아군 빨라짐은 그대로).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")
const FLAG := preload("res://data/enemies/waegun_flag.tres")
const VFAST := preload("res://data/combat/boss_frame_vfast.tres")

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
	player.hero = load("res://data/heroes/gwanggaeto.tres") as HeroData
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
	var c := BOSS.duplicate() as EnemyData
	c.boss_feel = BOSS.boss_feel.duplicate() as BossFeelData
	c.boss_feel.frame = VFAST
	var b: Enemy = sp.spawn_at(c, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	b.target = player
	return b


func _plant(b: Enemy, at: Vector2) -> Enemy:
	var w: Enemy = sp.spawn_at(FLAG, at)
	w.set_physics_process(false)
	BossFrame.note_plant(b, w)
	BossFlag.on_plant(b, w)
	return w


func test_guard_tiers_by_flags_left() -> void:
	for p in ["boss_frame", "boss_frame_fast", "boss_frame_vfast"]:
		var f := load("res://data/combat/%s.tres" % p) as BossFrameData
		var want := [1.0, 0.8, 0.5, 0.2]
		for n in 4:
			assert_float(BossFrame.guard_for(n, f)).override_failure_message("%s %d" % [p, n]).is_equal_approx(want[n], 0.001)
		assert_float(BossFrame.guard_for(5, f)).is_equal_approx(0.2, 0.001)


func test_sweep_all_three_gives_one_groggy() -> void:
	var b := _boss()
	var ws := [_plant(b, Vector2(300, 0)), _plant(b, Vector2(-300, 0)), _plant(b, Vector2(0, 300))]
	assert_float(BossFrame.guard(b, VFAST)).is_equal_approx(0.2, 0.001)
	ws[0].health.kill()
	assert_float(BossFrame.guard(b, VFAST)).is_equal_approx(0.5, 0.001)
	ws[1].health.kill()
	assert_float(BossFrame.guard(b, VFAST)).is_equal_approx(0.8, 0.001)
	assert_bool(BossBreak.broken(b)).is_false()
	ws[2].health.kill()
	assert_float(BossFrame.guard(b, VFAST)).is_equal(1.0)
	assert_bool(BossBreak.broken(b)).is_true()  # 필살 모으기 밖에서도 그로기
	assert_int(int(b.get_meta(BossFlagSweep.COUNT, 0))).is_equal(1)


func test_cleanup_kill_spoils_the_sweep() -> void:
	var b := _boss()
	var a := _plant(b, Vector2(300, 0))
	var c := _plant(b, Vector2(-300, 0))
	a.set_meta(BossFlag.NO_CREDIT, true)
	a.health.kill()
	c.health.kill()
	assert_int(int(b.get_meta(BossFlagSweep.COUNT, 0))).is_equal(0)


func test_sweep_waits_while_busy_then_fires_once() -> void:
	var b := _boss()
	var w := _plant(b, Vector2(300, 0))
	b.phase_invuln = 1.0  # 광폭 외침·무적 중
	w.health.kill()
	assert_bool(b.has_meta(BossFlagSweep.DUE)).is_true()
	assert_bool(BossBreak.broken(b)).is_false()
	b.phase_invuln = 0.0
	BossFlagSweep.tick(b)
	assert_bool(BossBreak.broken(b)).is_true()
	assert_bool(b.has_meta(BossFlagSweep.DUE)).is_false()


func test_swept_pure() -> void:
	assert_bool(BossFlagSweep.swept(3, 3, false)).is_true()
	assert_bool(BossFlagSweep.swept(3, 2, false)).is_false()
	assert_bool(BossFlagSweep.swept(3, 3, true)).is_false()
	assert_bool(BossFlagSweep.swept(0, 0, false)).is_false()


func test_old_frame_single_flag_still_cuts_gauge() -> void:
	var b := _boss()
	b.data.boss_feel.frame = (load("res://data/combat/boss_frame.tres") as BossFrameData)
	var w := _plant(b, Vector2(300, 0))
	w.health.kill()
	assert_int(int(b.get_meta(BossFlagSweep.COUNT, 0))).is_equal(0)


func test_boss_flag_does_not_slow_hero() -> void:
	var b := _boss()
	var w := _plant(b, Vector2(0, 0))
	assert_bool(w.has_meta(BossFlag.NO_SLOW)).is_true()
	assert_float(FLAG.aura.ally_speed_mult).is_greater(1.0)  # 아군 빨라짐은 그대로
