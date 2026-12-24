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


func test_answer_window_is_not_a_stall() -> void:
	var e := _enemy()
	e.set_meta(BossPilsalAnswer.UNTIL, 1.0e9)
	assert_bool(FightRhythm.cant_act(e)).override_failure_message("필살을 걸지 않은 답 표시만").is_false()
	var bb := BossBigBeat.new()
	e.set_meta(BossBigBeat.META, bb)
	bb.state = BossBigBeat.State.RUN  # 기를 모으며 답을 기다림 (묵포공 덩굴·이만주 덫)
	assert_bool(FightRhythm.cant_act(e)).is_true()
	bb.state = BossBigBeat.State.FIGHT  # 창 동안 평소대로 싸움 (와키 군기): 멈추면 막힘
	assert_bool(FightRhythm.cant_act(e)).is_false()
	bb.state = BossBigBeat.State.RUN
	e.remove_meta(BossPilsalAnswer.UNTIL)  # 창이 닫힌 뒤에도 서 있으면 막힘
	assert_bool(FightRhythm.cant_act(e)).is_false()


func _hit(kind: int, pick_kind: int = -1, leap: bool = false) -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = kind as EnemyAttackData.Kind
	d.pick_kind = pick_kind
	d.leap = leap
	return d


func test_same_attack_uses_the_shape_the_game_picks_by() -> void:
	var slam := EnemyAttackData.Kind.SLAM
	var spit := _hit(slam)
	assert_bool(FightRhythm.same_attack(spit, spit)).is_true()
	assert_bool(FightRhythm.same_attack(spit, _hit(slam))).is_true()
	assert_bool(FightRhythm.same_attack(spit, _hit(slam, 3))).override_failure_message("침 → 앞발 연타").is_false()
	assert_bool(FightRhythm.same_attack(spit, _hit(slam, -1, true))).override_failure_message("침 → 뛰어들기").is_false()
	var fan := _hit(EnemyAttackData.Kind.CONE)
	fan.move_name = "부채바람"
	var cut := _hit(EnemyAttackData.Kind.CONE)
	cut.move_name = "사슬 베기"
	assert_bool(FightRhythm.same_attack(fan, cut)).override_failure_message("같은 꼴, 다른 기술 (와키)").is_false()
	cut.kind = EnemyAttackData.Kind.CHARGE
	cut.move_name = "부채바람"
	assert_bool(FightRhythm.same_attack(cut, fan)).override_failure_message("이름은 같아도 꼴이 다름 (갈로한 활 ↔ 도끼)").is_false()
	var chain := _hit(slam)
	chain.follow_up = spit
	assert_bool(FightRhythm.same_attack(chain, spit)).override_failure_message("이어치기").is_false()
