extends GdUnitTestSuite
## Hud 그림을 다시 그리는 까닭별 층으로 (HudLayer): 한 연출이 매 틀 돌 때 그 층만 매 틀. 그리는 차례는 전과 같다.


func _hud() -> Hud:
	var hud: Hud = auto_free(Hud.new())
	hud._ready()
	return hud


func test_layers_keep_the_old_draw_order() -> void:
	var hud := _hud()
	var names := hud.get_children().map(func(n: Node) -> String: return String(n.name))
	assert_array(names.slice(1)).contains_exactly(["Badge", "Controls", "Status", "Waves", "Top"])
	for l in hud.layers:
		l._ready()
		assert_int(l.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
		assert_int(l.process_mode).is_equal(Node.PROCESS_MODE_ALWAYS)
	assert_float(hud.layers[2].phase).is_equal(0.4)  # 초당 20번이 층마다 다른 틀에


## 경지 오름·맞음은 영웅 묶음 층만, 물결 알림·번짐은 물결 층만 매 틀.
func test_each_effect_keeps_only_its_layer_busy() -> void:
	var hud := _hud()
	assert_bool(hud._animating()).is_false()
	hud.badge.level_t = 0.5
	assert_bool(hud._badge_busy()).is_true()
	assert_bool(hud._waves_busy()).is_false()
	assert_bool(hud._controls_busy()).is_false()
	assert_bool(hud._animating()).is_true()  # 우두머리 띠는 전처럼 이때 매 틀
	hud.badge.level_t = 0.0
	hud.on_wave_announce(0, false)
	hud._wave_banner.tick(0.1, false)
	assert_bool(hud._waves_busy()).is_true()
	assert_bool(hud._badge_busy()).is_false()
	assert_bool(hud._controls_busy()).is_false()


## 층마다 바로 다시 그리는 값을 합치면 전에 Hud 하나가 보던 값과 같다 (영웅 체력·처치·내닫기 칸·낼 기술·단추·판 상태).
func test_layer_keys_cover_the_old_key() -> void:
	var hud := _hud()
	assert_int(hud._badge_key().size()).is_equal(5)  # + 되찾기 몫 (광개토 G안 12-13) + 막기 수 (12-23)
	assert_int(hud._controls_key().size()).is_equal(5)  # + 내닫기 빈 칸 신호 맥박 (12-24)
	assert_int(hud._status_key().size()).is_equal(2)
	assert_bool(hud._waves_key()).is_false()


func test_layer_draws_through_its_paint_callable() -> void:
	var drawn := []
	var l: HudLayer = auto_free(HudLayer.make("T", func(c: CanvasItem) -> void: drawn.append(c), func() -> int: return 1,
		func() -> bool: return false))
	l._draw()
	assert_array(drawn).has_size(1)
	assert_object(drawn[0]).is_same(l)


## 층의 초당 20번은 처음 한 번 그린 뒤 phase만큼 늦게 시작하고, 그 뒤 간격은 그대로다.
func test_phase_delays_the_first_paced_redraw_only() -> void:
	var l: HudLayer = auto_free(HudLayer.make("T", func(_c: CanvasItem) -> void: pass, func() -> int: return 1,
		func() -> bool: return false))
	l.phase = 0.5
	var at := []
	for f in 30:
		if l._pace.due(1.0 / 60.0, 1, false):
			at.append(f)
			if at.size() == 1:
				l._pace.delay(l._pace.period * l.phase)
	assert_array(at).contains_exactly([0, 5, 8, 11, 14, 17, 20, 23, 26, 29])  # 처음 다음은 3틀 + 반 간격(1.5틀) 뒤, 그 뒤 3틀마다
