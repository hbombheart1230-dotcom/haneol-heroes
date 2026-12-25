extends GdUnitTestSuite
## 필살 원소 길막기 (12-22 사용자 승인, docs/design/boss_pilsal_hindrance.md): 구루시마 태풍 시범.
## 박자·바람 쪽·공정 규칙, 영웅 쪽 값이 반드시 풀림 (창 끝·끊김·쓰러짐·구역 넘기), 길막기 없는 대장은 그대로.

const YI := preload("res://data/heroes/yi_sun_sin.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const KURU := "res://data/combat/pilsal_answer/kurushima_hook.tres"

var player: Player


func before_test() -> void:
	GameTime.reset()
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = YI
	add_child(player)
	player.global_position = Vector2.ZERO


func after_test() -> void:
	GameTime.reset()


func _kuru() -> PilsalHindranceData:
	return (load(KURU) as PilsalAnswerData).hindrance


func test_kurushima_typhoon_values() -> void:
	var h := _kuru()
	assert_object(h).is_not_null()
	assert_object(h.look).is_not_null()
	assert_object(h.look.spray).is_not_null()  # 돌풍 물보라 (12-22 2차)
	assert_int(h.look.streams).is_greater(h.calm_streams)  # 돌풍에 더 몰아친다
	assert_float(h.tell_at).is_equal_approx(1.0, 0.001)
	assert_float(h.gust_at[0]).is_equal_approx(2.35, 0.001)  # 12-22 큰 밀기 뒤 달려가는 길에 (예전 1.55·2.85)
	assert_float(h.gust_at[1]).is_equal_approx(3.5, 0.001)
	assert_float(h.push_px).is_equal_approx(280.0, 0.001)
	assert_float(h.dash_k).is_equal_approx(0.5, 0.001)
	assert_bool(h.block_walk).is_true()
	assert_int(h.follow_level).is_equal(1)  # 어려움·지옥만 따라 돎


## 설계 공통 규칙: 맥 ≤ 0.9 · 틈 ≥ 0.5 · 마지막 틈 ≥ 1.0 · 창 끝 0.3초 전 걷힘 — 난이도마다 창 길이로.
func test_typhoon_is_fair_on_every_difficulty() -> void:
	var a := load(KURU) as PilsalAnswerData
	for lv in 3:
		assert_bool(PilsalHindrance.fair(a.hindrance, a.time_for(lv))).override_failure_message("level %d" % lv).is_true()
	assert_float(a.time_for(0)).is_equal(7.0)  # 메인 12-22 승인: 보통 7.0 · 어려움 6.5 · 지옥 6.0 (고른 난이도로)
	assert_float(a.time_for(1)).is_equal(6.5)
	assert_float(a.time_for(2)).is_equal(6.0)
	assert_bool(a.time_by_mode).is_true()
	assert_float(a.hindrance.blast_at).is_equal_approx(a.hook_at + a.hook_flight, 0.001)  # 박히는 순간
	assert_float(a.hindrance.blast_time).is_less_equal(0.35)  # 조작 뺏는 시간
	var bad: PilsalHindranceData = a.hindrance.duplicate()
	bad.blast_time = 0.5
	assert_bool(PilsalHindrance.fair(bad, a.time)).is_false()


func test_phase_timeline() -> void:
	var h := _kuru()
	var P := PilsalHindrance.Phase
	assert_int(PilsalHindrance.phase(h, 0.5)).is_equal(P.NONE)
	assert_int(PilsalHindrance.phase(h, 1.2)).is_equal(P.GATHER)  # 던지는 동안 바람이 모임
	assert_int(PilsalHindrance.phase(h, 1.6)).is_equal(P.BLAST)  # 박히며 큰 밀기
	assert_int(PilsalHindrance.phase(h, 1.95)).is_equal(P.LULL)
	assert_int(PilsalHindrance.phase(h, 2.15)).is_equal(P.TELL)  # 돌풍 0.3초 전 다시 감김
	assert_int(PilsalHindrance.phase(h, 2.6)).is_equal(P.GUST)
	assert_int(PilsalHindrance.phase(h, 3.0)).is_equal(P.LULL)
	assert_int(PilsalHindrance.phase(h, 3.3)).is_equal(P.TELL)
	assert_int(PilsalHindrance.phase(h, 3.7)).is_equal(P.GUST)
	assert_int(PilsalHindrance.phase(h, 4.0)).is_equal(P.NONE)  # 마지막 틈: 걷힘
	assert_int(PilsalHindrance.gust_index(h, 3.7)).is_equal(1)


## 바람은 사슬 → 영웅 (영웅을 사슬에서 떼어 냄). 보통은 내닫기를 안 따르고, 어려움부터 내닫는 쪽을 거슬러 최대 35도.
func test_wind_blows_from_chain_and_follows_dash_on_hard() -> void:
	var h := _kuru()
	var chain := Vector2(0, 300)
	var hero := Vector2.ZERO
	var base := PilsalHindrance.wind_dir(h, chain, hero, Vector2.ZERO, 0)
	assert_vector(base).is_equal_approx(Vector2.UP, Vector2(0.001, 0.001))
	assert_vector(PilsalHindrance.wind_dir(h, chain, hero, Vector2.RIGHT, 0)).is_equal_approx(Vector2.UP, Vector2(0.001, 0.001))
	var hard := PilsalHindrance.wind_dir(h, chain, hero, Vector2.RIGHT, 1)  # 오른쪽으로 내달음 → 바람이 왼쪽으로 돎
	assert_float(rad_to_deg(absf(base.angle_to(hard)))).is_equal_approx(35.0, 0.01)
	assert_float(hard.x).is_less(0.0)


func test_hinder_holds_then_lets_go_by_itself() -> void:
	var k := HeroHinder.new()
	k.hold(Vector2(160, 0), true, 0.5, 0.12)
	assert_bool(k.walk_blocked()).is_true()
	assert_vector(k.drift()).is_equal(Vector2(160, 0))
	assert_float(k.dash_mult()).is_equal(0.5)
	k.tick(0.1)
	assert_bool(k.active()).is_true()
	k.tick(0.05)  # 다시 걸 이가 없으면 (대장 쓰러짐·구역 넘기로 tick 멈춤) 풀림
	assert_bool(k.active()).is_false()
	assert_bool(k.walk_blocked()).is_false()
	assert_vector(k.drift()).is_equal(Vector2.ZERO)
	assert_float(k.dash_mult()).is_equal(1.0)


func test_gust_stops_walk_pushes_and_halves_dash() -> void:
	player.move_input = Vector2.RIGHT
	assert_float(PlayerMove.walk(player, 0.1).length()).is_greater(0.0)  # 길막기 없음 = 지금 그대로
	player.hinder.hold(Vector2(0, -160), true, 0.5, 0.12)
	assert_vector(PlayerMove.walk(player, 0.1)).is_equal(Vector2.ZERO)
	assert_vector(PlayerMove.step(player, 1.0 / 60.0)).is_equal_approx(Vector2(0, -160), Vector2(0.01, 0.01))
	assert_bool(player.request_dash(Vector2.RIGHT)).is_true()
	assert_float(player._dash_dk).is_equal_approx(0.5, 0.001)
	assert_float(PlayerDash.reach_now(player)).is_less(player.dash_distance * 0.6)


func test_dash_and_walk_back_to_normal_after_gust() -> void:
	player.hinder.hold(Vector2(0, -160), true, 0.5, 0.12)
	player.hinder.tick(0.2)
	player.move_input = Vector2.RIGHT
	assert_float(PlayerMove.walk(player, 0.1).length()).is_greater(0.0)
	assert_bool(player.request_dash(Vector2.RIGHT)).is_true()
	assert_float(player._dash_dk).is_equal_approx(1.0, 0.001)


func _boss() -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	add_child(e)
	e.target = player
	return auto_free(e)


## 필살이 끊기면 (답 창 메타가 없어짐 — BossBigBeat._abort → clear) 다음 틱에 바로 풀림.
func test_aborted_pilsal_releases_hero_now() -> void:
	var e := _boss()
	e.set_meta(PilsalHindranceRun.OPEN, 0.0)
	player.hinder.hold(Vector2(0, -160), true, 0.5, 5.0)
	PilsalHindranceRun.tick(e)  # 답 창 아님 (UNTIL 없음) → 걷음
	assert_bool(player.hinder.active()).is_false()
	assert_bool(e.has_meta(PilsalHindranceRun.OPEN)).is_false()


func test_clear_releases_hero_now() -> void:
	var e := _boss()
	e.set_meta(PilsalHindranceRun.OPEN, 0.0)
	player.hinder.hold(Vector2(0, -160), true, 0.5, 5.0)
	PilsalHindranceRun.clear(e)
	assert_bool(player.hinder.active()).is_false()


## 영웅이 쓰러지면 걷음.
func test_dead_hero_releases() -> void:
	var e := _boss()
	e.set_meta(PilsalHindranceRun.OPEN, 0.0)
	e.set_meta(BossPilsalAnswer.UNTIL, 99.0)
	player.hinder.hold(Vector2(0, -160), true, 0.5, 5.0)
	player.health.kill()
	PilsalHindranceRun.tick(e)
	assert_bool(player.hinder.active()).is_false()


## 길막기 없는 대장: 답 자료에 길막기가 없고, 창을 열어도 아무 표시도 걸리지 않음.
func test_other_bosses_have_no_hindrance() -> void:
	for f: String in DirAccess.get_files_at("res://data/combat/pilsal_answer"):
		if not f.ends_with(".tres") or f == "kurushima_hook.tres":
			continue
		var a := load("res://data/combat/pilsal_answer/" + f) as PilsalAnswerData
		assert_object(a.hindrance).override_failure_message(f).is_null()
	var e := _boss()
	PilsalHindranceRun.start(e)  # 틀 없는 적
	assert_bool(e.has_meta(PilsalHindranceRun.OPEN)).is_false()
	assert_bool(player.hinder.active()).is_false()


## 바람 다발은 사슬 → 영웅 줄 가운데를 비우고 (사슬이 주인공), 곧은 막대가 아니라 휜다 (12-25).
func test_the_wind_bends_and_keeps_the_chain_clear() -> void:
	var h := _kuru()
	for i in h.look.streams:
		var off := PackedFloat32Array()
		for k in 21:
			var p := PilsalTyphoonView.at(h, Vector2.ZERO, Vector2.DOWN, 700.0, k / 20.0, i, 1.0)
			off.append(absf(p.x))
			assert_float(absf(p.x)).is_between(h.lane_min - 0.1, h.lane_max + h.look.bend + 0.1)
		var sorted := Array(off)
		sorted.sort()
		assert_float(sorted[-1] - sorted[0]).is_greater(h.look.bend * 0.6)


func test_view_alpha_by_phase() -> void:
	var P := PilsalHindrance.Phase
	assert_float(PilsalTyphoonView.target_alpha(P.GUST)).is_equal(1.0)
	assert_float(PilsalTyphoonView.target_alpha(P.BLAST)).is_equal(1.0)
	assert_float(PilsalTyphoonView.target_alpha(P.LULL)).is_less(PilsalTyphoonView.target_alpha(P.TELL))
	assert_float(PilsalTyphoonView.target_alpha(P.NONE)).is_equal(0.0)
	var h := _kuru()
	assert_float(PilsalTyphoonView.target_alpha(P.LULL, h)).is_less_equal(0.1)  # 틈은 거의 빔 ('지금 가라', 12-22 2차)


func test_wind_lean_only_while_held() -> void:
	var hh := HeroHinder.new()
	assert_vector(hh.lean()).is_equal(Vector2.ZERO)
	hh.hold(Vector2(160, 0), true, 0.5, 0.12, Vector2(9.0, 0.8))
	assert_vector(hh.lean()).is_equal(Vector2(9.0, 0.8))
	hh.tick(0.2)
	assert_vector(hh.lean()).is_equal(Vector2.ZERO)


func test_answer_walk_bot_is_off_by_default() -> void:
	assert_bool(SimAnswerWalk.ON).is_equal(OS.get_environment("HH_AP_ANSWER") == "1")
	if not SimAnswerWalk.ON:
		assert_object(SimAnswerWalk.tick(_boss(), player)).is_null()
