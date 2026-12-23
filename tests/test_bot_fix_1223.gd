extends GdUnitTestSuite
## 12-23 astra 검토(d83edfe2)로 고친 손 봇 행동의 시험: 읽는 손 · 창마다 센 풀이 · 답 풀이의 사람 한계(때 오차) · 필살 피해 이름 ·
## 필살 끊김 까닭(닫힌 순간) · 한 엄지 · 숨죽이기에서 쥔 4번 놓기 · 탭의 사람 길(반격 창에서는 반격).

const YI := "res://data/heroes/yi_sun_sin.tres"
const DT := 1.0 / 60.0


func after_test() -> void:
	BossSim.reset_globals()
	BotAnswer.reset()


func _scene() -> BossSim:
	var sim := BossSim.new(self)
	sim.use_hero(YI, 90.0, 170.0)
	return sim


func _elite() -> EnemyData:
	return ResourceLoader.load("res://data/enemies/waegun_elite.tres", "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData


## 읽는 손: 안내 글이 뜬 창만, 확률 안에서만 읽고 안다. 못 읽어도 사람 손처럼 한 번 당한 뒤엔 안다. 다른 칸은 사람 손과 같다.
func test_reader_knows_by_reading() -> void:
	assert_bool(BotAnswer.knows("read", 0, 0.69, true, 0.7)).is_true()
	assert_bool(BotAnswer.knows("read", 0, 0.71, true, 0.7)).is_false()
	assert_bool(BotAnswer.knows("read", 0, 0.0, false, 0.7)).is_false()  # 안내 글이 안 뜬 창
	assert_bool(BotAnswer.knows("read", 1, 0.99, false, 0.7)).is_true()  # 당한 뒤
	assert_bool(BotAnswer.knows("read", 0, 0.99, true, 1.0)).is_true()  # 범위 재기 (100%)
	assert_bool(BotAnswer.knows("after_fail", 0, 0.0, true, 1.0)).is_false()  # 사람 손은 그대로: 글이 떠도 안 읽음
	assert_bool(BotAnswer.pre_break("read", 0)).is_false()
	var r := BotProfile.of("reader")
	var h := BotProfile.of("human")
	for k: String in h:
		if k != "answer":
			assert_that(r[k]).override_failure_message(k).is_equal(h[k])
	assert_str(r["answer"]).is_equal("read")
	assert_float(BotProfile.READ_SEC).is_equal(1.0)


## 창마다 센 풀이 (astra 6번의 보기): 모르고 깬 창과 알고도 못 푼 창이 한 판에 있어도 '알고 풂'이 되지 않는다.
func test_verdict_per_window() -> void:
	assert_str(BotAnswer.verdict_key(false, true, false)).is_equal("blind_ok")
	assert_str(BotAnswer.verdict_key(true, false, true)).is_equal("known_fail")
	assert_str(BotAnswer.verdict_key(true, true, false)).is_equal("known_ok")
	assert_str(BotAnswer.verdict_key(true, false, false)).is_equal("known_none")  # 판정 없이 닫힌 창
	BotAnswer.reset()
	BotAnswer.seen = {"ok": 1, "fail": 0, "small": 0, "c_ok": 0, "c_miss": 0, "kind": "gauge"}
	BotAnswer._knows_now = false
	BotAnswer._ok0 = 0
	BotAnswer._bad0 = 0
	BotAnswer._close()  # 첫 창: 모르고 깸
	BotAnswer.seen["fail"] = 1
	BotAnswer._knows_now = true
	BotAnswer._ok0 = 1
	BotAnswer._close()  # 둘째 창: 알았지만 못 풂
	assert_int(int(BotAnswer.per["blind_ok"])).is_equal(1)
	assert_int(int(BotAnswer.per["known_fail"])).is_equal(1)
	assert_int(int(BotAnswer.per["known_ok"])).is_equal(0)


## 답 풀이의 때 오차: ±(react 폭 ÷ 2) 안. 잘하는 손 ±0.05초, 사람 손 ±0.1초, 기계 손 0.
func test_answer_timing_error_range() -> void:
	assert_float(BotAnswerMove.err_of(0.0, 0.2, 0.3)).is_equal_approx(-0.05, 0.0001)
	assert_float(BotAnswerMove.err_of(1.0, 0.2, 0.3)).is_equal_approx(0.05, 0.0001)
	assert_float(BotAnswerMove.err_of(0.5, 0.25, 0.45)).is_equal_approx(0.0, 0.0001)
	assert_float(BotAnswerMove.err_of(1.0, 0.25, 0.45)).is_equal_approx(0.1, 0.0001)
	assert_float(BotAnswerMove.err_of(0.9, 0.05, 0.05)).is_equal_approx(0.0, 0.0001)


## 새로 보인 것은 그 손의 react 뒤에 알아챈다 (열쇠마다 한 번 뽑아 그대로).
func test_answer_notice_delay() -> void:
	var was := BotHands.P
	BotHands.P = BotProfile.of("good")
	BotAnswerMove.reset()
	assert_bool(BotAnswerMove.noticed("x", [1, 0], 10.0)).is_false()
	assert_bool(BotAnswerMove.noticed("x", [1, 0], 10.19)).is_false()
	assert_bool(BotAnswerMove.noticed("x", [1, 0], 10.31)).is_true()
	BotHands.P = was


## 필살 피해 이름 (astra 7번): 마지막 타 · 늦은 타 · 침 · 도토리 · 불. 다른 공격·바닥은 아니다.
func test_pilsal_damage_names() -> void:
	for n: String in ["boss:필살", BotAttr.late_name("boss"), "stage:pilsal_lob", "stage:pilsal_acorn", "stage:pilsal_fire"]:
		assert_bool(BotAttr.is_pilsal(n)).override_failure_message(n).is_true()
	for n: String in ["boss:칼 베기", "stage:frenzy_ring", "stage:fire", "?:?+mark"]:
		assert_bool(BotAttr.is_pilsal(n)).override_failure_message(n).is_false()


## 필살 끊김 까닭 (astra 5번의 보기): 창 동안 단계 넘김이 걸려 있었어도 닫힌 순간이 기절이면 기절. 창 길이는 종류마다 제 값.
func test_pilsal_cut_cause_at_close() -> void:
	assert_str(BotPilsalLog.cause(true, "stagger")).is_equal("stagger")
	assert_str(BotPilsalLog.cause(true, "")).is_equal("other")  # 앞서 본 것은 까닭이 아니다
	assert_str(BotPilsalLog.cause(false, "phase")).is_equal("death")
	assert_float(BotPilsalLog.window_len("obj", 6.0, 0.0, 9.0)).is_equal(6.0)
	assert_float(BotPilsalLog.window_len("bar", 0.0, 3.0, 9.0)).is_equal(3.0)
	assert_float(BotPilsalLog.window_len("counter", 0.0, 0.0, 9.0)).is_equal(9.0)


## 한 엄지 (astra 2번): 답을 풀러 걷는 동안만 묶인다 — 피하는 중이면 피하기가 먼저.
func test_one_thumb() -> void:
	assert_bool(BotDecision.one_thumb(true, true, "", false)).is_true()
	assert_bool(BotDecision.one_thumb(true, false, "", false)).is_false()
	assert_bool(BotDecision.one_thumb(true, true, "walk", false)).is_false()
	assert_bool(BotDecision.one_thumb(true, true, "", true)).is_false()
	assert_bool(BotDecision.one_thumb(false, true, "", false)).is_false()


## 답을 풀러 걷기 시작하면 쥐고 있던 4번을 놓고 (danger 길), 그 틱의 이동 입력을 0으로 덮지 않는다. 걷는 동안 새로 모으지도 않는다.
func test_charge_released_and_move_kept_while_answer_moving() -> void:
	var sim := _scene()
	await sim.setup(_elite(), 11)
	sim.player.global_position = sim.boss.global_position + Vector2(0, 80)
	sim.charge._hold_left = -1.0
	var was := SimCharge.ENABLED
	SimCharge.ENABLED = true
	sim.aim = sim.boss
	assert_bool(sim.charge.tick(sim, [sim.boss], false, DT, false)).is_true()
	assert_bool(sim.charge.holding()).is_true()
	sim.player.set_move_input(Vector2.RIGHT)  # 답 자리로 걷기 (BotAnswerMove가 먼저 넣음)
	assert_bool(sim.charge.tick(sim, [sim.boss], false, DT, true)).is_false()
	assert_bool(sim.charge.holding()).is_false()
	assert_vector(sim.player.move_input).is_equal(Vector2.RIGHT)
	assert_bool(sim.charge.tick(sim, [sim.boss], false, DT, true)).is_false()  # 걷는 동안 새로 안 모음
	assert_vector(sim.player.move_input).is_equal(Vector2.RIGHT)
	SimCharge.ENABLED = was
	sim.free_all()


## 숨죽이기 (astra 3번): 4번을 쥔 채 창에 든 것을 세고, 아는 손이 손을 떼면 쥔 4번도 놓는다 — 게임이 '행동 중'으로 보지 않게.
func test_still_releases_held_charge() -> void:
	var sim := _scene()
	await sim.setup(_elite(), 11)
	sim.player.global_position = sim.boss.global_position + Vector2(0, 80)
	sim.charge._hold_left = -1.0
	var was := SimCharge.ENABLED
	SimCharge.ENABLED = true
	sim.aim = sim.boss
	assert_bool(sim.charge.tick(sim, [sim.boss], false, DT, false)).is_true()
	for i in 30:  # 누름 → 모으기로 넘어갈 만큼
		sim.caster.gesture_move(SimCharge.FINGER, Vector2.ZERO, sim._t + DT * (i + 1))
	sim.player.set_move_input(Vector2.ZERO)
	sim.boss.set_meta(&"pilsal_still", true)
	BotAnswer.reset()
	BotAnswer._open = true
	BotAnswer.still_charge(sim.boss, sim.charge, sim, false)  # 아직 알아보는 중: 세기만
	assert_int(BotAnswer.still_hold).is_equal(1)
	assert_int(BotAnswer.still_release).is_equal(0)
	assert_bool(sim.charge.holding()).is_true()
	BotAnswer.still_charge(sim.boss, sim.charge, sim, true)  # 손을 떼는 틱
	assert_int(BotAnswer.still_hold).is_equal(1)  # 창마다 한 번
	assert_int(BotAnswer.still_release).is_equal(1)
	assert_bool(sim.charge.holding()).is_false()
	assert_bool(sim.caster.input.state == SkillInput.State.PRESSED or sim.caster.input.state == SkillInput.State.CHARGING).is_false()
	sim.boss.remove_meta(&"pilsal_still")
	SimCharge.ENABLED = was
	sim.free_all()


## 탭의 사람 길 (astra 4번): 반격 창이 열려 있으면 탭이 반격이 된다 (마구 치는 손도). 닫혀 있으면 평타 연타 그대로.
func test_tap_in_counter_window_is_counter() -> void:
	var sim := _scene()
	await sim.setup(_elite(), 11)
	sim.player.global_position = sim.boss.global_position + Vector2(0, 80)
	assert_bool(sim.caster.is_counter_open()).is_false()
	assert_int(BotDecision.tap_like_player(sim.caster)).is_not_equal(SkillCaster.Slot.COUNTER)
	sim.caster._counter_left = 1.0
	assert_bool(sim.caster.is_counter_open()).is_true()
	assert_int(BotDecision.tap_like_player(sim.caster)).is_equal(SkillCaster.Slot.COUNTER)
	assert_bool(sim.caster.is_counter_open()).is_false()  # 반격이 나가 창이 닫힘
	sim.free_all()


## astra 2차 1번: 엄지는 실제로 걷는 동안만 묶인다. 답 물체로 걷는 길(SimAnswerWalk)도 묶이고, 닿아 서면 풀린다 (평소대로 친다).
func test_thumb_busy_only_while_walking() -> void:
	assert_bool(BotAnswer.thumb(Vector2.ZERO)).is_false()
	assert_bool(BotAnswer.thumb(Vector2.RIGHT)).is_true()
	assert_bool(BotDecision.one_thumb(true, false, "", false)).is_false()  # 푸는 중이어도 서 있으면 안 묶임
	var sim := _scene()
	await sim.setup(_elite(), 11)
	var was := BotHands.P
	BotHands.P = BotProfile.of("good")
	BotAnswer.reset()
	var b := sim.boss
	b.set_meta(BossPilsalAnswer.UNTIL, 99.0)
	b.set_meta(BossPilsalAnswer.TARGETS, [b])  # 답 물체 자리에 대장 몸을 둔다 (걷는 길만 본다)
	sim.player.global_position = b.global_position + Vector2(0, 200)
	BotAnswer.tick(b, sim.player, 0.0, true)  # 창이 열림 (알아보는 중)
	assert_bool(BotAnswer.walking).is_false()
	assert_object(BotAnswer.tick(b, sim.player, 5.0, true)).is_same(b)
	assert_bool(BotAnswer.walking).is_true()  # 답 물체로 걷는 중
	assert_bool(BotAnswer.solving).is_false()
	assert_bool(BotDecision.one_thumb(true, BotAnswer.walking, "", false)).is_true()
	sim.player.global_position = b.global_position + Vector2(0, 50)
	assert_object(BotAnswer.tick(b, sim.player, 5.1, true)).is_same(b)
	assert_bool(BotAnswer.walking).is_false()  # 닿아 섰다: 친다
	b.remove_meta(BossPilsalAnswer.UNTIL)
	b.remove_meta(BossPilsalAnswer.TARGETS)
	BotHands.P = was
	sim.free_all()


## astra 2차 2번: 읽는 손의 창은 글이 1초 떠 있은 뒤에야 안 창. 그 전에 판정이 났으면 모르고 푼 것, 돌진 반격 창은 읽기 효과 없음.
func test_reader_known_only_after_one_second() -> void:
	assert_bool(BotAnswer.read_takes(0.5, 0.7, false, false)).is_true()
	assert_bool(BotAnswer.read_takes(0.8, 0.7, false, false)).is_false()
	assert_bool(BotAnswer.read_takes(0.0, 1.0, true, false)).is_false()  # 읽기 전에 이미 풀림
	assert_bool(BotAnswer.read_takes(0.0, 1.0, false, true)).is_false()  # 돌진 반격
	var sim := _scene()
	await sim.setup(_elite(), 11)
	var was := BotHands.P
	BotHands.P = BotProfile.of("reader")
	OS.set_environment("HH_BOT_READ_P", "1")
	var b := sim.boss
	for early: bool in [false, true]:
		BotAnswer.reset()
		b.set_meta(BossPilsalAnswer.OK, 0)
		BotAnswer.tick(b, sim.player, 1.0, false)  # 창 밖
		b.set_meta(BossPilsalAnswer.UNTIL, 99.0)
		b.set_meta(BossPilsalAnswer.TARGETS, [])
		b.set_meta(BossPilsalAnswer.HINTS, int(b.get_meta(BossPilsalAnswer.HINTS, 0)) + 1)
		BotAnswer.tick(b, sim.player, 5.0, false)
		assert_int(BotAnswer.windows).is_equal(1)
		assert_int(BotAnswer.known).is_equal(0)
		if early:
			b.set_meta(BossPilsalAnswer.OK, 1)  # 0.5초에 우연히 풀림
		BotAnswer.tick(b, sim.player, 5.9, false)
		assert_int(BotAnswer.known).is_equal(0)  # 아직 1초가 안 됨
		BotAnswer.tick(b, sim.player, 6.01, false)
		assert_int(BotAnswer.known).is_equal(0 if early else 1)
		b.remove_meta(BossPilsalAnswer.UNTIL)
		BotAnswer.tick(b, sim.player, 7.0, false)  # 닫힘
		assert_int(int(BotAnswer.per["blind_ok"])).is_equal(1 if early else 0)
		assert_int(int(BotAnswer.per["known_none"])).is_equal(0 if early else 1)
	OS.set_environment("HH_BOT_READ_P", "")
	b.remove_meta(BossPilsalAnswer.TARGETS)
	BotHands.P = was
	sim.free_all()


## 내닫기를 아끼는 손 (dashsave): dashfirst와 내닫아 치기 칸만 다르다 (가득 찼을 때만).
func test_dashsave_is_dashfirst_keeping_dashes() -> void:
	assert_bool(BotProfile.has("dashsave")).is_true()
	var s := BotProfile.of("dashsave")
	var d := BotProfile.of("dashfirst")
	for k: String in d:
		if k != "dash_atk":
			assert_that(s[k]).override_failure_message(k).is_equal(d[k])
	assert_str(s["dash_atk"]).is_equal("full")
	assert_str(d["dash_atk"]).is_equal("spam")


## astra 3차: 답 물체·군기로 걷는 동안에는 내닫아 치기(공격용 내닫기)를 하지 않는다. 서서 치는 동안과 평소에는 한다.
func test_no_dash_attack_while_walking_to_answer() -> void:
	assert_bool(BotDecision.may_dash_attack(false, true, false)).is_false()  # 답 물체로 걷는 중
	assert_bool(BotDecision.may_dash_attack(true, false, false)).is_false()  # 자리 지키는 답
	assert_bool(BotDecision.may_dash_attack(false, false, true)).is_false()  # 고리 밖 기다림
	assert_bool(BotDecision.may_dash_attack(false, false, false)).is_true()


## 무력화의 까닭 (12-23 메인: 기세가 손들에게 얼마나 나오나): 기세가 걸려 있으면 기세, 아니면 가까운 일, 그로기가 아니면 휘청.
func test_groggy_source() -> void:
	assert_str(BotGroggyLog.source(false, true, 0.0, 0.0, 0.0)).is_equal("stagger")
	assert_str(BotGroggyLog.source(true, true, 0.0, 0.0, 0.0)).is_equal("momentum")
	assert_str(BotGroggyLog.source(true, false, 0.5, 9.0, 9.0)).is_equal("answer")
	assert_str(BotGroggyLog.source(true, false, 9.0, 0.2, 9.0)).is_equal("dodge_last")
	assert_str(BotGroggyLog.source(true, false, 9.0, 9.0, 0.9)).is_equal("banner")
	assert_str(BotGroggyLog.source(true, false, 9.0, 9.0, 9.0)).is_equal("other")
	assert_bool(BotGroggyLog.spent(0.1)).is_true()  # 기세가 휘청으로 쓰였으면 다음 그로기는 기세가 아니다 (빌드 24)
	assert_bool(BotGroggyLog.spent(INF)).is_false()
	var sim := _scene()
	await sim.setup(_elite(), 11)
	BotGroggyLog.reset()
	BotGroggyLog.tick(sim.boss, sim.player, 1.0)  # 틀 없는 적에서도 돌아야 한다
	sim.boss.set_meta(BossBreak.COUNT, 1)
	BotGroggyLog.tick(sim.boss, sim.player, 1.1)
	assert_int(int(BotGroggyLog.report(false)["n"]["stagger"])).is_equal(1)
	sim.boss.remove_meta(BossBreak.COUNT)
	sim.free_all()


## astra 2차 작은 것: 단계 넘김이 걸려만 있는 것은 phase가 아니다 (phase_wait), 이름이 그대로 까닭으로 간다.
func test_pilsal_cut_phase_wait() -> void:
	assert_str(BotPilsalLog.cause(true, "phase_wait")).is_equal("phase_wait")
	var sim := _scene()
	await sim.setup(_elite(), 11)
	sim.boss.set_meta(BossPhases.PENDING, true)
	assert_str(BotPilsalLog._now(sim.boss)).is_equal("phase_wait")
	sim.boss.phase_invuln = 0.5
	assert_str(BotPilsalLog._now(sim.boss)).is_equal("phase")
	sim.boss.phase_invuln = 0.0
	sim.boss.remove_meta(BossPhases.PENDING)
	sim.free_all()


func test_reflect_dashes_only_at_a_low_near_arrow() -> void:
	# 오시와케 되받아치기 (빌드 24): 높이 뜬 화살·먼 화살에는 내닫지 않는다 (보이는 높이와 거리만 본다)
	assert_bool(BotAnswerMove.reflect_due(150.0, 0.0, BotAnswerMove.ARROW_NEAR)).is_true()
	assert_bool(BotAnswerMove.reflect_due(150.0, 80.0, BotAnswerMove.ARROW_NEAR)).is_false()  # 아직 머리 위
	assert_bool(BotAnswerMove.reflect_due(260.0, 0.0, BotAnswerMove.ARROW_NEAR)).is_false()  # 아직 멀다
	assert_bool(BotAnswerMove.REFLECT_BACK > BotAnswerMove.ARROW_NEAR).is_true()
