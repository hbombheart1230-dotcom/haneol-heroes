extends GdUnitTestSuite
## FightRhythm.cant_act (boss_sim 막힘 gaps_free에서 빼는 시간): 휘청·넘어짐·멈춤·무대 무적 박자(phase_invuln)면 참, 아니면 거짓.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const TRASH := preload("res://data/enemies/chaser.tres")

var sp: EnemySpawner


func before_test() -> void:
	var player: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	EnemyAttack.active_windups = 0


func _enemy() -> Enemy:
	var e: Enemy = sp.spawn_at(TRASH, Vector2(300, 0))
	e.set_physics_process(false)
	e.phase_invuln = 0.0
	e._stun_left = 0.0
	e._freeze_left = 0.0
	if e.reaction:
		e.reaction.down_left = 0.0
	return e


func test_free_enemy_can_act() -> void:
	assert_bool(FightRhythm.cant_act(_enemy())).is_false()


func test_each_blocking_state_counts() -> void:
	var e := _enemy()
	e._stun_left = 0.5
	assert_bool(FightRhythm.cant_act(e)).override_failure_message("stun").is_true()
	e = _enemy()
	e._freeze_left = 0.5
	assert_bool(FightRhythm.cant_act(e)).override_failure_message("freeze").is_true()
	e = _enemy()
	e.phase_invuln = 7.0  # 광폭 외침·단계 전환 한 박자
	assert_bool(FightRhythm.cant_act(e)).override_failure_message("phase_invuln").is_true()
	e = _enemy()
	assert_object(e.reaction).is_not_null()
	e.reaction.down_left = 0.5
	assert_bool(FightRhythm.cant_act(e)).override_failure_message("down").is_true()


func test_staged_is_invuln_beat_without_hero_cc() -> void:
	var e := _enemy()
	assert_bool(FightRhythm.staged(e)).is_false()
	e.phase_invuln = 7.0  # 광폭 외침: 묶임(맨 간격)에서 뺀다
	assert_bool(FightRhythm.staged(e)).is_true()
	e._stun_left = 0.5  # 영웅이 건 휘청이 겹치면 묶임으로 센다
	assert_bool(FightRhythm.staged(e)).is_false()


func test_add_gap_splits_raw_and_free() -> void:
	var res := {"gaps": [], "gaps_free": []}
	FightRhythm.add_gap(res, 15.8, 10.2, 7.0)
	assert_float(float(res["gaps"][0])).is_equal_approx(8.8, 0.001)
	assert_float(float(res["gaps_free"][0])).is_equal_approx(5.6, 0.001)
