extends PilsalWindowRig
## 모용희 기꺾 당위성 (사용자 12-23): 도장 하나마다 발밑 금, 다 깨면 허리까지 빠진 채 기꺾. 판정·시간은 그대로.


func _murong() -> Enemy:
	return _open(load("res://data/enemies/yodong_murongxi.tres") as EnemyData)


func _break_seal(b: Enemy) -> void:
	var w: Enemy = (b.get_meta(BossPilsalAnswer.TARGETS) as Array)[0]
	w.health.current = 0
	w.health.died.emit(w)


func test_each_seal_cracks_the_ice_and_the_last_one_drops_him() -> void:
	var b := _murong()
	assert_object(PilsalIceSink.of(b)).is_null()
	_break_seal(b)
	var n := PilsalIceSink.of(b)
	assert_int(n.stages.size()).is_equal(1)
	assert_float(PilsalIceSink.depth(b)).is_equal(0.0)
	_step(b, 3)
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_false()
	_break_seal(b)
	assert_int(n.stages.size()).is_equal(2)
	_step(b, 2)
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_true()  # 예전과 같은 순간
	assert_float(n.fell_at).is_greater_equal(0.0)
	n._t = n.fell_at + 0.5
	assert_float(PilsalIceSink.depth(b)).is_greater(25.0)
	n.free()
	assert_float(PilsalIceSink.depth(b)).is_equal(0.0)  # 남지 않는다
	_drop()


func test_it_drops_fast_bobs_and_comes_out() -> void:
	assert_float(PilsalIceSink.sink_k(-1.0, -1.0)).is_equal(0.0)
	assert_float(PilsalIceSink.sink_k(PilsalIceSink.DROP * 0.5, -1.0)).is_less(0.35)
	assert_float(PilsalIceSink.sink_k(PilsalIceSink.DROP, -1.0)).is_greater(1.0)
	assert_float(PilsalIceSink.sink_k(2.5, -1.0)).is_between(0.95, 1.05)
	assert_float(PilsalIceSink.sink_k(3.2, PilsalIceSink.RISE)).is_equal(0.0)


## 다른 대장의 답 물체는 얼음과 상관없다.
func test_only_his_answer_has_ice() -> void:
	for f in DirAccess.get_files_at("res://data/combat/pilsal_answer"):
		if f.ends_with(".tres"):
			var d := load("res://data/combat/pilsal_answer/" + f) as PilsalAnswerData
			assert_bool(d.ice_sink > 0.0).override_failure_message(f).is_equal(f == "murongxi_seals.tres")
