extends GdUnitTestSuite
## 끝까지 휘두름 (12-11 "공격하다 마는 게 많다"): 틀 우두머리 예고 중 무력화·휘청은 친 뒤에 걸린다 (SwingThrough).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
var BOSS: EnemyData = BossModePick.with_mode(preload("res://data/enemies/waegun_commander.tres"), preload("res://data/enemies/waki/mode_vfast.tres"))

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


func _winding() -> Enemy:
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	var a := b.attack
	a.data = BOSS.patterns[0]
	a.state = EnemyAttack.State.READY
	a.hold_left = 0.0
	assert_bool(a.begin_windup(b.global_position, player)).is_true()
	return b


func test_reel_and_break_wait_for_the_strike() -> void:
	var b := _winding()
	assert_bool(BossReel.reel(b, 1.0)).is_true()
	BossBreak.open(b)
	assert_int(b.attack.state).is_equal(EnemyAttack.State.WINDUP)  # 끊기지 않음
	assert_float(b._stun_left).is_equal(0.0)
	assert_bool(BossBreak.broken(b)).is_false()
	BossBreak.tick(b, 0.02)
	assert_float(b._stun_left).is_equal(0.0)  # 아직 예고 중
	b.attack._timer = 0.0
	b.attack.late_hold = 0.0
	b.attack.tick(0.02, b.global_position, player)
	assert_int(b.attack.state).is_equal(EnemyAttack.State.RECOVER)  # 쳤다
	BossBreak.tick(b, 0.02)
	assert_bool(BossBreak.broken(b)).is_true()
	assert_float(b._stun_left).is_greater(0.9)


func test_off_frame_still_cancels() -> void:
	var b := _winding()
	b.data.boss_feel.frame.swing_through = false
	BossReel.reel(b, 1.0)
	b.data.boss_feel.frame.swing_through = true
	assert_int(b.attack.state).is_equal(EnemyAttack.State.READY)


## 검토 12-11: 무력화와 휘청이 둘 다 밀려 있으면 무력화만 (휘청이 그로기를 덮지 않게, 넣은 차례와 무관).
func test_break_wins_over_pending_reel() -> void:
	for reel_first in [true, false]:
		var b := _winding()
		if reel_first:
			BossReel.reel(b, 9.0)
		BossBreak.open(b)
		if not reel_first:
			BossReel.reel(b, 9.0)
		b.attack._timer = 0.0
		b.attack.late_hold = 0.0
		b.attack.tick(0.02, b.global_position, player)
		SwingThrough.tick(b)
		assert_bool(BossBreak.broken(b)).is_true()
		assert_float(b._stun_left).is_less(9.0)  # 휘청 9초는 버림
		b.free()


## 검토 12-11: 밀린 무력화는 그새 다른 길로 깨졌으면 다시 열지 않음 (횟수·그로기 부르기가 겹치지 않게).
func test_deferred_break_skips_when_already_broken() -> void:
	var b := _winding()
	BossBreak.open(b)  # 밀림
	b.set_meta(BossPilsalDodge.OPEN, true)
	BossBreak.open(b)  # 필살 피하기 길: 바로 깸
	b.remove_meta(BossPilsalDodge.OPEN)
	assert_int(int(b.get_meta(BossBreak.COUNT, 0))).is_equal(1)
	b.attack.state = EnemyAttack.State.RECOVER
	SwingThrough.tick(b)
	assert_int(int(b.get_meta(BossBreak.COUNT, 0))).is_equal(1)
