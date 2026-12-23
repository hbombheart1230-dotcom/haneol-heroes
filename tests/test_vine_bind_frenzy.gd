extends PilsalWindowRig
## 덩굴을 다 그은 뒤 휘감는 1.1초 사이에 광폭·단계 문턱을 넘어도 기꺾이 날아가지 않는다 (메인 12-23, 필살이 끝날 때까지 미룸 f125c913).


func test_frenzy_during_the_bind_still_breaks_him() -> void:
	for low: float in [0.6, 0.08]:  # 단계 문턱 · 광폭 문턱
		var b := _open(load("res://data/enemies/mukpodo_squirrel.tres"))
		assert_bool(_waiting(b)).is_true()
		_step(b, 12)
		var run := PilsalVineAnswer.of(b)
		for i in range(1, run.cells.size()):
			run.walk(run.cells[i - 1], run.cells[i])
		player.global_position = run.cells[-1]
		_step(b, 2)
		assert_bool(run.bind_at < INF).is_true()
		assert_bool(run.won).is_false()
		_step(b, 20)  # 휘감는 중간
		_hurt_to(b, low)
		var groggy := false
		for i in 120:
			_step(b)
			if BossFrenzyRoar.roaring(b) and not groggy:
				fail("휘감는 중에 광폭이 외침 %.2f" % low)
				break
			if b.has_meta(BossFrame.GROGGY):
				groggy = true
				break
		assert_bool(groggy).override_failure_message("기꺾 없음 %.2f" % low).is_true()
		assert_int(int(b.get_meta(BossPilsalAnswer.OK, 0))).is_equal(1)
		_drop()
