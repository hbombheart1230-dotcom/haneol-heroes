extends GdUnitTestSuite
## 12-23 사용자 "기꺾이 왜 걸리는지 모르겠다": 열두 대장 모두 — 큰 수를 세 번 아슬하게 피하면 짧은 휘청 (그로기 아님),
## 필살의 답을 풀면 (BossPilsalAnswer.break_now) 그로기. 그로기가 열리는 다른 길(셈 막대)은 꺼져 있고 답이 있다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")

var player: Player
var sp: EnemySpawner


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


func after_test() -> void:
	BossSim.reset_globals()


func _data(sid: String) -> EnemyData:
	var st := DodgeBuild.stage(sid)
	return DodgeBuild.boss(st, DodgeBuild.home_of(st.id), 0)


func _spawn(d: EnemyData) -> Enemy:
	var b: Enemy = sp.spawn_at(d, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	return b


## 이 대장의 기세 칸이 차는 큰 수 하나 (목록·이어치기·뽑기 주머니).
func _big(b: Enemy, d: EnemyData) -> EnemyAttackData:
	var all: Array = d.patterns.duplicate()
	if d.boss_feel and d.boss_feel.draw_pool:
		all.append_array(d.boss_feel.draw_pool.skills)
	for a: EnemyAttackData in all:
		var x := a
		for i in 8:
			if x == null:
				break
			if BossMomentum.big(b, x):
				return x
			x = x.follow_up
	return null


func test_three_near_misses_stagger_on_all_twelve() -> void:
	var none: Array = []
	for sid: String in DodgeBuild.STAGES:
		var d := _data(sid)
		var b := _spawn(d)
		var f := BossFrame.of(b)
		assert_object(f).override_failure_message(sid).is_not_null()
		var big := _big(b, d)
		if big == null:
			none.append(sid)  # 기세 칸이 차는 수가 없는 대장: 기세로는 아무것도 안 열림
			b.queue_free()
			continue
		for i in f.momentum_stacks:
			b.attack.last_struck = big
			b.attack.state = EnemyAttack.State.RECOVER
			player._since_dash_start = 0.3
			BossMomentum.on_strike(b, EnemyAttack.Result.EVADED)
		assert_bool(BossBreak.broken(b)).override_failure_message(sid + " 휘청").is_true()
		assert_bool(b.has_meta(BossFrame.GROGGY)).override_failure_message(sid + " 그로기 아님").is_false()
		assert_float(float(b.get_meta(BossBreak.UNTIL)) - EnemyAttack.now_sec()).override_failure_message(sid).is_less_equal(f.plain_break_time + 0.01)
		assert_float(BossFrame.hp_mult(b, f)).override_failure_message(sid + " 피해 배율").is_less(f.groggy_mult)
		BigBeatCueView.dismiss(b)
		b.queue_free()
	print("[momentum] 큰 수 없는 대장: ", none)


func test_answer_opens_groggy_on_all_twelve() -> void:
	for sid: String in DodgeBuild.STAGES:
		var b := _spawn(_data(sid))
		var f := BossFrame.of(b)
		BossPilsalAnswer.break_now(b)
		assert_bool(BossBreak.broken(b)).override_failure_message(sid).is_true()
		assert_bool(b.has_meta(BossFrame.GROGGY)).override_failure_message(sid + " 그로기").is_true()
		assert_float(float(b.get_meta(BossBreak.UNTIL)) - EnemyAttack.now_sec()).override_failure_message(sid).is_greater(f.plain_break_time)
		BigBeatCueView.dismiss(b)
		b.queue_free()


## 그로기가 열리는 길은 답뿐: 셈 막대(check_time)는 꺼져 있고, 답이 있으며, 답 못 한 필살은 피해도 살기만 (pilsal_must_hit).
func test_groggy_routes_are_answers_only() -> void:
	for sid: String in DodgeBuild.STAGES:
		var f := _data(sid).boss_feel.frame
		assert_float(f.check_time).override_failure_message(sid + " 셈 막대").is_equal(0.0)
		assert_object(f.pilsal_answer).override_failure_message(sid + " 답").is_not_null()
		assert_bool(f.pilsal_must_hit).override_failure_message(sid + " 반드시 맞음").is_true()
