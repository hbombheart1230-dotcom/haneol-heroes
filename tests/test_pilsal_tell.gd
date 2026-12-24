extends PilsalWindowRig
## 필살의 두 얼굴 (PilsalTell, 사용자 12-24 "그냥 필살하고 기꺾 필살하고 어떻게 구분하는거야?"): 꺾을 수 있는 것만 몸 금빛·어두워짐,
## 그냥 것은 사슬이 끝날 때까지 '그냥'으로 남는다. 열두 대장 모두 게임 길로.


func test_break_word_leads_the_task_text() -> void:
	var d := PilsalTell.DATA
	assert_str(PilsalTell.lines(PackedStringArray())).is_equal("")  # 머리 글은 따로 (0.7초 혼자 크게)
	assert_str(PilsalTell.lines(PackedStringArray(["길이 다 차오르면 쳐라", ""]))).is_equal("길이 다 차오르면 쳐라")
	assert_float(d.head_secs).is_between(0.5, 1.0)
	assert_str(d.break_word).is_not_equal(d.dodge_word)


func test_gold_pulses_faster_near_the_end_then_breaks_or_goes_out() -> void:
	var d := PilsalTell.DATA
	assert_float(PilsalBodyGold.pulse_hz(5.0, d)).is_equal_approx(d.pulse_hz, 0.001)
	assert_float(PilsalBodyGold.pulse_hz(0.0, d)).is_equal_approx(d.pulse_fast_hz, 0.001)
	assert_float(PilsalBodyGold.pulse_hz(INF, d)).is_equal_approx(d.pulse_hz, 0.001)  # 제 박자의 답: 마지막 칼 전
	assert_float(PilsalBodyGold.glow(0.0, 0.0, d)).is_equal(0.0)
	assert_float(PilsalBodyGold.glow(1.0, 0.5, d)).is_equal_approx(1.0, 0.001)
	assert_float(PilsalBodyGold.glow(1.0, 1.0, d)).is_equal_approx(d.gold_low, 0.001)  # 숨의 낮은 쪽에도 남는다
	assert_bool(d.gold_low >= 0.3).is_true()
	assert_vector(PilsalBodyGold.after(1.0, true)).is_equal(Vector2(1.0, 1.0))  # 풀면 깨져 흩어짐
	assert_vector(PilsalBodyGold.after(1.0, false)).is_equal(Vector2(0.0, 0.0))  # 놓치면 그냥 꺼짐


## 금빛은 바깥 윤곽 값만 바꾸고, 꺼지면 원래 먹 테두리로 돌아간다.
func test_gold_only_touches_the_outline_and_gives_it_back() -> void:
	var d := PilsalTell.DATA
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/enemy_live.gdshader")
	m.set_shader_parameter(&"ink_outline_px", 3.0)
	m.set_shader_parameter(&"ink_outline_alpha", 0.9)
	m.set_shader_parameter(&"ink_outline_color", Color(0.07, 0.06, 0.07))
	m.set_shader_parameter(&"body_sat", 1.25)
	var was := {}
	for k in PilsalBodyGold.KEYS:
		was[k] = m.get_shader_parameter(k)
	PilsalBodyGold.paint(m, was, d, 1.0, 1.0, 0.0)
	assert_float(float(m.get_shader_parameter(&"ink_outline_px"))).is_equal_approx(d.line_px, 0.001)
	assert_bool((m.get_shader_parameter(&"ink_outline_color") as Color).is_equal_approx(d.color)).is_true()
	assert_float(float(m.get_shader_parameter(&"body_sat"))).is_equal_approx(1.25, 0.001)  # 몸 색 값은 그대로
	assert_bool(d.line_px >= 5.0).is_true()  # 폰에서 한눈에
	PilsalBodyGold.paint(m, was, d, 1.0, 1.0, 1.0)  # 다 깨졌다
	assert_float(float(m.get_shader_parameter(&"ink_outline_alpha"))).is_equal_approx(0.0, 0.001)
	PilsalBodyGold.paint(m, was, d, 0.0, 0.0, 0.0)  # 꺼짐 = 원래 값
	assert_float(float(m.get_shader_parameter(&"ink_outline_px"))).is_equal_approx(3.0, 0.001)
	assert_float(float(m.get_shader_parameter(&"ink_outline_alpha"))).is_equal_approx(0.9, 0.001)


## 연달아 두 번 걸어도 (앞 빛이 꺼지는 중 · 지워지기를 기다리는 중) 원래 먹 테두리를 잃지 않는다 (통합 검토 12-24).
func test_gold_twice_in_a_row_still_gives_the_ink_outline_back() -> void:
	var b := _open(load("res://data/enemies/noryang_shimazu.tres"), false, false)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/enemy_live.gdshader")
	m.set_shader_parameter(&"ink_outline_px", 3.0)
	m.set_shader_parameter(&"ink_outline_color", Color(0.07, 0.06, 0.07))
	b.sprite.material = m
	var g := PilsalBodyGold.make(b)
	PilsalBodyGold.paint(m, g._was, g.d, 1.0, 1.0, 0.0)
	g._won = true
	g._phase = 3.0
	g._end = 0.2
	assert_object(PilsalBodyGold.make(b)).is_same(g)  # 꺼지는 중: 같은 노드로 처음부터
	assert_bool(g._won).is_false()
	assert_float(g._phase).is_equal(0.0)
	assert_float(g._end).is_equal(-1.0)
	assert_float(float(g._was[&"ink_outline_px"])).is_equal_approx(3.0, 0.001)
	g.queue_free()  # 지워지기를 기다리는 중에 다음 필살
	var g2 := PilsalBodyGold.make(b)
	assert_object(g2).is_not_same(g)
	assert_float(float(g2._was[&"ink_outline_px"])).is_equal_approx(3.0, 0.001)  # 금빛 값이 아니라 원래 값
	g2.set_process(false)  # 제 맥박은 세워 두고 앞 노드가 지워지는 것만 본다
	PilsalBodyGold.paint(m, g2._was, g2.d, 1.0, 1.0, 0.0)
	await get_tree().process_frame  # 앞 노드가 지워져도 새 빛은 그대로
	assert_object(MetaRef.live(b, PilsalBodyGold.META)).is_same(g2)
	assert_float(float(m.get_shader_parameter(&"ink_outline_px"))).is_equal_approx(g2.d.line_px, 0.001)
	g2.free()
	assert_float(float(m.get_shader_parameter(&"ink_outline_px"))).is_equal_approx(3.0, 0.001)
	assert_bool((m.get_shader_parameter(&"ink_outline_color") as Color).is_equal_approx(Color(0.07, 0.06, 0.07))).is_true()
	_drop()


func test_every_boss_marks_only_the_breakable_pilsal() -> void:
	var bad := PackedStringArray()
	var bigs := 0
	var smalls := 0
	for d in _bosses():
		var b := _open(d, true)
		if not _waiting(b):
			bad.append("%s 큰 필살 창이 안 열림" % d.id)
		else:
			bigs += 1
			if PilsalTell.plain(b):
				bad.append("%s 큰 것인데 그냥 필살로 표시" % d.id)
			if not PilsalBodyGold.on(b):
				bad.append("%s 큰 것인데 몸 금빛 없음" % d.id)
		_drop()
		b = _open(d, true, false)
		var ad := BossPilsalAnswer.data_of(b)
		b.set_meta(BossBigBeat.COUNT, ad.big_count if ad.big_first else 0)  # 큰 것을 다 쓴 뒤 (소다는 처음부터 작은 것)
		_arm(b)
		if b.has_meta(BossPilsalAnswer.SMALL):
			smalls += 1
			if not PilsalTell.plain(b):
				bad.append("%s 작은 것인데 그냥 표시가 없음" % d.id)
			if PilsalBodyGold.on(b):
				bad.append("%s 작은 것인데 몸 금빛" % d.id)
			BossPilsalAnswer._clear(b)  # 창만 닫힘: 마지막 칼까지 그냥 필살
			if not PilsalTell.plain(b):
				bad.append("%s 창이 닫히자 그냥 표시가 지워짐" % d.id)
			BossPilsalAnswer.clear(b)  # 사슬 끝
			if PilsalTell.plain(b):
				bad.append("%s 사슬이 끝났는데 그냥 표시가 남음" % d.id)
		_drop()
	assert_int(bigs).is_greater_equal(10)
	assert_int(smalls).is_greater_equal(8)
	assert_array(bad).override_failure_message(", ".join(bad)).is_empty()
