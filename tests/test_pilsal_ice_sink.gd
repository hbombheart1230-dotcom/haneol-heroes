extends PilsalWindowRig
## 모용희 기꺾 당위성 (사용자 12-23): 도장 하나마다 발밑 금, 다 깨면 허리까지 빠진 채 기꺾. 판정·시간은 그대로.


const ICE := preload("res://data/fx/murongxi_ice_sink.tres")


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
	_rig(b)
	var deep := PilsalIceSink.depth(b)
	assert_float(deep).is_greater(12.0)
	b.art_mult *= 1.5
	assert_float(PilsalIceSink.depth(b)).is_equal_approx(deep * 1.5, 0.5)  # 거대해져도 허리까지
	b.art_mult /= 1.5
	n.free()
	assert_float(PilsalIceSink.depth(b)).is_equal(0.0)  # 남지 않는다
	_drop()


func test_it_drops_fast_bobs_and_comes_out() -> void:
	assert_float(PilsalIceSink.sink_k(ICE, -1.0, -1.0)).is_equal(0.0)
	assert_float(PilsalIceSink.sink_k(ICE, ICE.drop_time * 0.5, -1.0)).is_less(0.35)
	assert_float(PilsalIceSink.sink_k(ICE, ICE.drop_time, -1.0)).is_greater(1.0)
	assert_float(PilsalIceSink.sink_k(ICE, 2.5, -1.0)).is_between(0.95, 1.05)
	assert_float(PilsalIceSink.sink_k(ICE, 3.2, ICE.rise_time)).is_equal(0.0)


## 다른 대장의 답 물체는 얼음과 상관없다.
func test_only_his_answer_has_ice() -> void:
	for f in DirAccess.get_files_at("res://data/combat/pilsal_answer"):
		if f.ends_with(".tres"):
			var d := load("res://data/combat/pilsal_answer/" + f) as PilsalAnswerData
			assert_bool(d.ice_sink != null).override_failure_message(f).is_equal(f == "murongxi_seals.tres")


## 3D 그림이 없는 시험 환경에서도 빠지게.
func _rig(b: Enemy) -> void:
	if EnemySprite3D.rig_of(b) == null:
		b.set_meta(EnemySprite3D.META, auto_free(Node.new()))


## 빠진 채 쓰러지면 내렸던 몸을 되돌린다 (물러나는 동안 자세를 더 안 고침).
func test_dying_in_the_water_puts_the_body_back() -> void:
	var b := _murong()
	_break_seal(b)
	_step(b, 3)
	_break_seal(b)
	_step(b, 2)
	var n := PilsalIceSink.of(b)
	n._t = n.fell_at + 0.5
	_rig(b)
	b.sprite.position.y = 100.0 + PilsalIceSink.depth(b)
	b.health.current = 0
	n._process(0.016)
	assert_float(b.sprite.position.y).is_equal_approx(100.0, 0.01)
	assert_bool(n.is_queued_for_deletion()).is_true()
	_drop()


## 빠진 동안만 덜 숙인다 (상반신이 다 물 밖, 사용자 12-24). 얼음이 꺼지기 전·다른 기꺾은 그대로고, 기꺾 길이도 그대로.
func test_he_stoops_less_only_while_in_the_ice() -> void:
	var b := _murong()
	var clip := {"from": 1.0, "hold": 2.0}
	_break_seal(b)
	assert_float(PilsalIceSink.pose(b)).is_equal(1.0)
	_step(b, 3)
	_break_seal(b)
	_step(b, 2)
	assert_float(PilsalIceSink.pose(b)).is_equal(ICE.pose)
	assert_float(ICE.pose).is_between(0.3, 0.7)
	var secs := float(b.get_meta(BreakSlump.SECS))
	now = float(b.get_meta(BreakSlump.FROM)) + secs * 0.5
	assert_float(BreakSlump.time(b, clip)).is_less_equal(1.0 + ICE.pose + 0.001)
	PilsalIceSink.of(b).free()
	assert_float(BreakSlump.time(b, clip)).is_greater(1.0 + ICE.pose)
	assert_float(float(b.get_meta(BreakSlump.SECS))).is_equal(secs)
	_drop()
