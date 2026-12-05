extends GdUnitTestSuite
## 맞음·죽음 연결 (16.1 "맞은지도 모르겠는데 그냥 죽어", 안 '다' 2026-12-05):
## 가. 불길·독 늪은 가벼운 맞음 (알림 신호, 무적·밀쳐내기 없음), 나. 낮은 체력 심장 소리·한지 금빛 가장자리,
## 다. 쓰러지는 순간 한 박자 (Feedback 없으면 예전처럼 바로 끝 — 시뮬·봇 난이도 그대로), 결과창 '마지막 한 방'.

var player: Player


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	h.max = 100
	h.current = 100
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)


func test_light_hurt_signals_without_invulnerability() -> void:
	var lights := [0]
	var hurts := [0]
	player.light_hurt.connect(func(_a: int) -> void: lights[0] += 1)
	player.hurt.connect(func(_a: int) -> void: hurts[0] += 1)
	assert_bool(PlayerHurt.light(player, 2, &"fire")).is_true()
	assert_int(player.health.current).is_equal(98)
	assert_int(lights[0]).is_equal(1)
	assert_int(hurts[0]).is_equal(0)  # 보통 맞음 경로(무적·숨 돌릴 틈)는 안 탄다
	assert_bool(player.is_invulnerable()).is_false()  # 불 속에 서서 무적이 되지 않게
	assert_bool(PlayerHurt.light(player, 2, &"fire")).is_true()  # 바로 다음 틱도 데인다
	assert_int(player.health.current).is_equal(96)
	assert_str(String(player.hit_log.final_cause)).is_equal("fire")
	assert_int(player.hit_log.total).is_equal(0)  # 세기는 부르는 쪽(HitLog.note) 몫


func test_final_cause_is_the_killing_hit() -> void:
	player.hit_log.note(&"arrow")
	player.hit_log.note(&"arrow")
	player.hit_log.mark(&"fire")
	assert_str(DefeatHint.final_line(player.hit_log)).is_equal("마지막 한 방: 불길")
	assert_str(DefeatHint.cause_line(player.hit_log)).contains("날아온 화살")
	var empty := HitLog.new()
	assert_str(DefeatHint.final_line(empty)).is_empty()


func test_heartbeat_only_when_low_and_alive() -> void:
	assert_bool(LowHpVignette.want_heartbeat(player, 0.3)).is_false()
	player.health.current = 25
	assert_bool(LowHpVignette.want_heartbeat(player, 0.3)).is_true()
	assert_bool(LowHpVignette.want_heartbeat(player, 0.0)).is_false()  # 끔
	player.health.current = 0
	assert_bool(LowHpVignette.want_heartbeat(player, 0.3)).is_false()


func test_death_beat_without_feedback_ends_at_once() -> void:
	var st := GameState.new()
	assert_bool(st.is_playing()).is_true()
	var saved := Feedback.instance
	Feedback.instance = null
	DeathBeat.start(self, st, player)
	Feedback.instance = saved
	assert_bool(st.is_playing()).is_false()  # 시뮬·자동 조작 판정은 예전 그대로


func test_colors_are_not_red_and_beat_is_short() -> void:
	var d := DeathBeatData.get_default()
	for c in [d.light_flash_color, d.mark_color, HeroHpViewData.get_default().edge_color, Feedback.feel_data().reaction_data().edge_color()]:
		var k := c as Color
		assert_bool(k.r > k.g * 1.6 and k.r > 0.4).override_failure_message(str(k)).is_false()
	assert_float(d.slow_time).is_between(0.3, 1.2)
	assert_float(d.zoom).is_between(1.0, 1.3)
	assert_float(d.light_vignette_mult).is_less(1.0)
