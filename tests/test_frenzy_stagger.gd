extends PilsalWindowRig
## 광폭 휘청 규칙 (사용자 12-23 '추천'): 외침이 끝난 뒤 게이지 1.5배, 휘청 1.0 → 0.6초. 열두 대장 모두. 필살 답으로 얻은 그로기는 그대로.


func after_test() -> void:
	super()
	BossSim.reset_globals()


func _all() -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	for sid: String in DodgeBuild.STAGES:
		out.append(DodgeBuild.stage(sid).boss)
	return out


func test_one_value_for_all_twelve() -> void:
	var base := BossFrameData.new()
	assert_float(base.frenzy_gauge_mult).is_equal(1.5)
	assert_float(base.frenzy_break_time).is_equal(0.6)
	assert_int(_all().size()).is_equal(12)
	for d in _all():
		var f := d.boss_feel.frame
		assert_object(f).override_failure_message(String(d.id)).is_not_null()
		assert_float(f.frenzy_gauge_mult).override_failure_message(String(d.id)).is_equal(base.frenzy_gauge_mult)
		assert_float(f.frenzy_break_time).override_failure_message(String(d.id)).is_equal(base.frenzy_break_time)
		assert_float(f.plain_break_time).is_equal(1.0)


## 같은 피해로 깎이는 몫이 1/1.5, 군기 꺾기 몫도 같다.
func test_the_gauge_is_half_as_big_again() -> void:
	for d in _all():
		var b := _open(d, false, false)
		var cut: Array[float] = []
		for hot in [false, true]:
			b.poise.gauge = 0.0
			if hot:
				b.set_meta(BossFrame.RETURNED, true)
			BossBreak.chip(b, b.poise.gauge_max * 0.2)
			cut.append(b.poise.gauge)
			b.poise.gauge = 0.0
			BossBreak.cut_share(b, 0.3)
			cut.append(b.poise.gauge)
		assert_float(cut[0]).override_failure_message(String(d.id)).is_greater(0.0)
		assert_float(cut[2]).override_failure_message(String(d.id)).is_equal_approx(cut[0] / 1.5, 0.01)
		assert_float(cut[3]).override_failure_message(String(d.id)).is_equal_approx(cut[1] / 1.5, 0.01)
		_drop()


func test_plain_stagger_is_shorter_and_groggy_is_not() -> void:
	for d in _all():
		var b := _open(d, false, false)
		var f := BossFrame.of(b)
		assert_float(BossFrame.open_break(b, f)).is_equal(1.0)
		b.set_meta(BossFrame.RETURNED, true)
		assert_float(BossFrame.open_break(b, f)).override_failure_message(String(d.id)).is_equal(0.6)
		b.set_meta(BossMomentum.GROGGY_NEXT, true)  # 필살 답·기세로 얻은 그로기
		assert_float(BossFrame.open_break(b, f)).override_failure_message(String(d.id)).is_equal(f.groggy_time)
		assert_bool(b.has_meta(BossFrame.GROGGY)).is_true()
		_drop()
