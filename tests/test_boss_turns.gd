extends PilsalWindowRig
## 대장 둘의 차례 (적장 사냥, 메인 12-24): 필살은 한꺼번에 하나 — 한 대장이 필살 중이면 다른 대장은 새 예고도, 제 필살도 미룬다.
## 대장이 하나면 아무것도 안 바뀐다.


func _second(path: String) -> Enemy:
	var kit: EnemyData = load(path)
	var e := sp.spawn_at(kit, Vector2(260, 0))
	e.set_physics_process(false)
	BossStaging.attach(sp, e)
	e.attack.state = EnemyAttack.State.READY
	e.attack.hold_left = 0.0
	e.attack._cooldown = 0.0
	return e


func test_one_boss_alone_never_waits() -> void:
	var a := _open(load("res://data/enemies/boss_general.tres"), false, false)
	assert_array(BossTurns.others(a)).is_empty()
	assert_bool(BossTurns.pilsal_elsewhere(a)).is_false()
	assert_bool(BossTurns.big_waits(a)).is_false()
	assert_bool(a.attack.hush_hold.is_valid() and bool(a.attack.hush_hold.call())).is_false()
	_drop()


func test_second_boss_waits_while_the_first_is_in_its_pilsal() -> void:
	var a := _open(load("res://data/enemies/boss_general.tres"), false, false)
	var b := _second("res://data/enemies/silla_relief_chief.tres")
	assert_array(BossTurns.others(a)).is_equal([b])
	assert_array(BossTurns.others(b)).is_equal([a])
	assert_bool(BossTurns.pilsal_elsewhere(b)).is_false()
	assert_object(BossBigBeat.of(a)).is_not_null()
	assert_object(BossBigBeat.of(b)).is_not_null()
	_arm(a)
	assert_bool(BossBigBeat.active(a) or BossPilsalAnswer.answering(a)).is_true()
	assert_bool(BossTurns.pilsal_elsewhere(b)).is_true()
	assert_bool(BossTurns.big_waits(b)).is_true()
	assert_bool(bool(b.attack.hush_hold.call())).override_failure_message("다른 대장이 필살 중이면 새 예고 없음").is_true()
	assert_bool(BossTurns.pilsal_elsewhere(a)).override_failure_message("필살 중인 대장 자신은 안 기다린다").is_false()
	assert_bool(BossBigBeat.of(b)._can_start(b.attack)).override_failure_message("둘째 대장의 필살은 미뤄진다").is_false()
	a.health.kill()  # 필살 중인 대장이 쓰러지면 풀린다
	assert_bool(BossTurns.pilsal_elsewhere(b)).is_false()
	_drop()


## 모용희 눈보라 (화면을 가리는 수)는 혼자일 때만: 다른 대장이 같이 있으면 그 수를 미루고 다른 수로 바꾼다.
func test_whiteout_only_when_alone() -> void:
	var gust: EnemyAttackData = load("res://data/enemies/frenzy_skill/murongxi.tres").attack
	assert_bool(gust.debuff != null and gust.debuff.alone_only).is_true()
	var a := _open(load("res://data/enemies/yodong_murongxi.tres"), false, false)
	a.attack.data = gust
	assert_bool(BossDebuff.defers(a)).override_failure_message("혼자면 그대로 쓴다").is_false()
	assert_object(a.attack.data).is_same(gust)
	var b := _second("res://data/enemies/silla_relief_chief.tres")
	a.attack.data = gust
	assert_bool(BossDebuff.defers(a)).override_failure_message("둘이면 눈보라 없음").is_true()
	assert_object(a.attack.data.debuff).is_null()
	b.health.kill()
	a.attack.data = gust
	assert_bool(BossDebuff.defers(a)).override_failure_message("다른 대장이 쓰러지면 다시 쓴다").is_false()
	_drop()
