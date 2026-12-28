extends GdUnitTestSuite
## 시마즈 돌진 반격 (12-20 메인, PilsalCounterAnswer): 닿기 직전 창 안에 반격을 내면 받아침 (기꺾 + 그로기),
## 창 앞 = 헛나감 (이 돌진엔 창 없음), 창 뒤 = 이미 침, 반격을 못 내면 내닫기로 길 밖 = 피했다. 어려움 페인트·지옥 꺾임. 네 영웅.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const DT := 1.0 / 60.0

var player: Player
var sp: EnemySpawner
var caster: SkillCaster
var t := 0.0


func before_test() -> void:
	t = 0.0
	EnemyAttack.clock = func() -> float: return t
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 320)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyAttack.clock = Callable()
	OS.set_environment("HH_BOSS_MODE", "")


func _hero(id: String) -> void:
	caster = SkillCaster.new()
	caster.name = "SkillCaster"
	caster.kit = (load("res://data/heroes/%s.tres" % id) as Resource).kit
	caster.player = player
	player.add_child(caster)
	caster.set_process(false)
	caster.set_physics_process(false)


## 반격 판 시마즈를 세우고 마지막 칼(돌진) 예고 1.8초를 건다.
func _boss(level: int = 0) -> Enemy:
	OS.set_environment("HH_BOSS_MODE", "counter")
	var c := BossModePick.apply(load("res://data/enemies/noryang_shimazu.tres") as EnemyData)
	var b: Enemy = sp.spawn_at(c, Vector2.ZERO)
	b.set_physics_process(false)
	b.difficulty_mode = level
	BossBigBeat.attach(b, c.boss_feel.big_beat)
	var d := BossPilsalAnswer.data_of(b)
	assert_float(PilsalCounterAnswer.start(b, d)).is_equal(d.time)
	b.attack.data = c.boss_feel.big_beat.attack.follow_up  # 마지막 칼: 일직선 돌진
	b.attack.state = EnemyAttack.State.WINDUP
	b.attack.windup_serial += 1
	b.attack.aim_dir = Vector2.DOWN
	b.attack._timer = 1.8
	b.attack._windup_total = 1.8
	return b


## 예고를 secs초 흘린다 (반격 답 tick 포함).
func _run(b: Enemy, secs: float) -> void:
	var n := int(round(secs / DT))
	for i in n:
		t += DT
		b.attack._timer -= DT
		if caster:
			caster._counter_left = maxf(caster._counter_left - DT, 0.0)
		PilsalCounterAnswer.tick(b)


func test_pure_legs_and_window() -> void:
	var d := PilsalAnswerData.new()
	assert_array(Array(PilsalCounterAnswer.legs_for(0, d))).is_equal([PilsalCounterAnswer.Leg.REAL])
	assert_array(Array(PilsalCounterAnswer.legs_for(1, d))).is_equal([PilsalCounterAnswer.Leg.FEINT, PilsalCounterAnswer.Leg.REAL])
	assert_array(Array(PilsalCounterAnswer.legs_for(2, d))).is_equal([PilsalCounterAnswer.Leg.FEINT, PilsalCounterAnswer.Leg.BEND, PilsalCounterAnswer.Leg.REAL])
	assert_bool(PilsalCounterAnswer.opens(PilsalCounterAnswer.Leg.REAL, false, false)).is_true()
	assert_bool(PilsalCounterAnswer.opens(PilsalCounterAnswer.Leg.REAL, true, false)).is_false()  # 속았음
	assert_bool(PilsalCounterAnswer.opens(PilsalCounterAnswer.Leg.REAL, false, true)).is_false()  # 헛나감
	assert_bool(PilsalCounterAnswer.opens(PilsalCounterAnswer.Leg.BEND, false, false)).is_false()
	assert_bool(PilsalCounterAnswer.opens(PilsalCounterAnswer.Leg.FEINT, false, false)).is_true()
	assert_float(d.counter_window(0)).is_equal_approx(0.5, 0.001)  # 12-20 넓힘
	assert_float(d.counter_window(1)).is_equal_approx(0.45, 0.001)
	assert_float(d.counter_window(2)).is_equal_approx(0.4, 0.001)
	assert_float(PilsalCounterAnswer.open_before(0.55, 1.8, 0.2)).is_equal_approx(0.55, 0.001)
	assert_float(PilsalCounterAnswer.open_before(0.55, 0.7, 0.2)).is_equal_approx(0.5, 0.001)  # 짧은 다리: 띠 0.2초는 차게
	assert_float(PilsalCounterAnswer.fill_k(0.0, 0.0, 1.0, 1.0)).is_equal(0.0)
	assert_float(PilsalCounterAnswer.fill_k(1.0, 0.0, 1.0, 1.0)).is_equal(1.0)
	assert_float(PilsalCounterAnswer.fill_k(0.5, 0.0, 1.0, 1.0)).is_equal_approx(0.5, 0.001)  # 고르게 (12-24)
	assert_float(PilsalCounterAnswer.fill_k(1.0, 0.0, 1.0, 0.55)).is_equal(0.55)  # 가짜: 멎음
	assert_bool(PilsalCounterAnswer.in_window(1.0, 0.9, 1.0)).is_true()
	assert_bool(PilsalCounterAnswer.in_window(1.01, 0.9, 1.0)).is_false()


func test_counter_mode_frame_and_default() -> void:
	var f := load("res://data/combat/boss_frame_shimazu_counter.tres") as BossFrameData
	assert_float(f.check_time).is_equal(0.0)
	assert_bool(f.pilsal_must_hit).is_true()
	assert_int(f.pilsal_range_kind).is_equal(PilsalRange.Kind.CHARGE)
	assert_int(f.pilsal_answer.kind).is_equal(PilsalAnswerData.Kind.COUNTER)
	assert_str(f.pilsal_answer.hint).is_not_empty()
	var set := load("res://data/enemies/boss_modes/noryang_shimazu.tres") as BossModeSet
	assert_int(set.modes.size()).is_equal(1)
	assert_str(String(set.pick.id)).is_equal("counter")  # 12-22 사용자: 반격으로 굳힘
	assert_str(String(set.toggle_id)).is_empty()  # 스위치 없음
	var c := BossModePick.apply(load("res://data/enemies/noryang_shimazu.tres") as EnemyData)
	assert_object(c.boss_feel.frame).is_same(f)  # HH_BOSS_MODE 없이도 반격 틀


## 네 영웅 다 반격이 있고 쿨 0: 창이 열리면 반격 단추가 나가고, 그 안에 내면 받아침.
func test_counter_in_window_breaks_for_all_four_heroes() -> void:
	for id: String in HEROES:
		_hero(id)
		assert_float(caster.kit.counter.cooldown).override_failure_message(id).is_equal(0.0)
		var b := _boss()
		_run(b, 1.8 - 0.65)
		assert_bool(caster.is_counter_open()).override_failure_message(id + " 아직 창 전").is_false()
		assert_float(PilsalCounterAnswer.fill_k(t, float(b.get_meta(PilsalCounterAnswer.FILL_FROM)), float(b.get_meta(PilsalCounterAnswer.FILL_TO)), 1.0)).is_less(1.0)
		_run(b, 0.1)  # 칠 때 0.55초 앞 (창 0.55 + 손 여유 0.05)
		assert_bool(caster.is_counter_open()).override_failure_message(id + " 창 열림").is_true()
		assert_float(PilsalCounterAnswer.fill_k(t, float(b.get_meta(PilsalCounterAnswer.FILL_FROM)), float(b.get_meta(PilsalCounterAnswer.FILL_TO)), 1.0)) \
			.override_failure_message(id + " 띠 다 참 = 창").is_equal(1.0)
		assert_int(caster.counter_beat_until_ms).override_failure_message(id + " 단추 불빛").is_greater(0)
		PilsalCounterAnswer.on_counter_cast([b])
		assert_int(int(b.get_meta(PilsalCounterAnswer.OKS, 0))).override_failure_message(id).is_equal(1)
		assert_bool(PilsalCounterAnswer.on(b)).is_false()
		assert_bool(b.has_meta(BossPilsalAnswer.MUST_HIT)).is_false()
		assert_bool(BossBreak.broken(b)).override_failure_message(id + " 그로기").is_true()
		caster.queue_free()
		player.remove_child(caster)
		caster = null
		b.queue_free()


func test_early_counter_is_spent_and_no_window_opens() -> void:
	_hero("yi_sun_sin")
	var b := _boss()
	_run(b, 0.8)
	PilsalCounterAnswer.on_counter_cast([b])  # 창 전 (내닫기 반격 창으로 낸 것)
	assert_int(int(b.get_meta(PilsalCounterAnswer.MISSES, 0))).is_equal(1)
	assert_float(float(b.get_meta(PilsalCounterAnswer.FILL_STOP))).is_less(1.0)  # 헛나감: 띠가 멎음
	_run(b, 0.95)
	assert_bool(caster.is_counter_open()).is_false()
	PilsalCounterAnswer.on_counter_cast([b])
	assert_int(int(b.get_meta(PilsalCounterAnswer.OKS, 0))).is_equal(0)
	assert_bool(b.has_meta(BossPilsalAnswer.MUST_HIT)).is_true()  # 반드시 맞음 그대로 — 내닫기만 살 길


func test_late_counter_after_strike_does_nothing() -> void:
	_hero("sejong")
	var b := _boss()
	_run(b, 1.8)
	b.attack.state = EnemyAttack.State.RECOVER  # 이미 침
	PilsalCounterAnswer.on_counter_cast([b])
	assert_int(int(b.get_meta(PilsalCounterAnswer.OKS, 0))).is_equal(0)


## 반격을 못 냄 (쓰러짐 등): 굳은 돌진 띠 밖으로 내달았으면 피했다, 안이면 맞음.
func test_no_counter_dash_out_of_path_is_dodged() -> void:
	var b := _boss()
	assert_bool(PilsalRange.active(b)).is_true()
	b.attack.set_meta(BossPilsalAnswer.ATTACK_MUST, b.get_instance_id())
	player.global_position = Vector2(400, 320)  # 길 옆으로 내달아 나감
	assert_int(int(PilsalAnswerMiss.forced(b.attack, player))).is_equal(EnemyAttack.Result.EVADED)


func test_hard_feint_fools_and_real_charge_has_no_window() -> void:
	_hero("gwanggaeto")
	var b := _boss(1)
	var d := BossPilsalAnswer.data_of(b)
	_run(b, 1.8 - 0.45)  # 페인트 창 (0.45 + 0.05)
	assert_bool(caster.is_counter_open()).is_true()
	assert_float(float(b.get_meta(PilsalCounterAnswer.FILL_STOP))).is_equal_approx(d.fill_feint_stop, 0.001)  # 가짜: 다 안 참
	assert_int(caster.counter_beat_until_ms).override_failure_message("페인트엔 단추 불빛 없음").is_equal(0)
	PilsalCounterAnswer.on_counter_cast([b])
	assert_bool(b.has_meta(PilsalCounterAnswer.FOOLED)).is_true()
	assert_int(int(b.get_meta(PilsalCounterAnswer.OKS, 0))).is_equal(0)
	caster._counter_left = 0.0  # 낸 반격은 창을 닫는다 (SkillFlow)
	_run(b, 0.45 + d.feint_time + 0.05)  # 페인트 내딛음 끝 → 새 길
	assert_int(int(b.get_meta(PilsalCounterAnswer.LEG, 0))).is_equal(1)
	_run(b, d.feint_gap - 0.1)
	assert_bool(caster.is_counter_open()).override_failure_message("속았으면 진짜 돌진엔 창 없음").is_false()
	assert_bool(b.has_meta(BossPilsalAnswer.MUST_HIT)).is_true()


func test_hard_without_bite_real_window_breaks() -> void:
	_hero("shin_saimdang")
	var b := _boss(1)
	var d := BossPilsalAnswer.data_of(b)
	_run(b, 1.8 + d.feint_time + 0.06)  # 페인트를 참고 기다림
	assert_int(int(b.get_meta(PilsalCounterAnswer.LEG, 0))).is_equal(1)
	_run(b, d.feint_gap - 0.49)  # 띠 0.3초 차고 창 0.45 + 0.05
	assert_bool(caster.is_counter_open()).is_true()
	PilsalCounterAnswer.on_counter_cast([b])
	assert_int(int(b.get_meta(PilsalCounterAnswer.OKS, 0))).is_equal(1)


func test_hell_bend_leg_has_no_window_and_last_leg_does() -> void:
	_hero("yi_sun_sin")
	var b := _boss(2)
	var d := BossPilsalAnswer.data_of(b)
	_run(b, 1.8 + d.feint_time + 0.06)  # 페인트 지남
	caster._counter_left = 0.0  # 페인트 창은 안 씀
	_run(b, d.feint_gap + d.bend_time + 0.04)  # 꺾임 다리 지남
	assert_int(int(b.get_meta(PilsalCounterAnswer.LEG, 0))).is_equal(2)
	assert_bool(caster.is_counter_open()).override_failure_message("꺾임 다리엔 창 없음").is_false()
	var y := b.global_position
	_run(b, d.bend_pause - 0.44)  # 띠 0.3초 차고 창 0.4 + 0.05
	assert_bool(caster.is_counter_open()).is_true()
	PilsalCounterAnswer.on_counter_cast([b])
	assert_int(int(b.get_meta(PilsalCounterAnswer.OKS, 0))).is_equal(1)
	assert_object(y).is_not_null()


## 12-23 '참았다 한 번': 창이 열리기 직전 구간에 막 나간 손만 서두른 것. 그 앞에 치던 손·창이 열린 뒤는 괜찮다.
func test_hasty_only_right_before_the_window() -> void:
	assert_bool(PilsalCounterAnswer.hasty(0.3, 0.4, 0.02)).is_true()
	assert_bool(PilsalCounterAnswer.hasty(0.3, 0.4, 0.3)).is_false()  # 구간 전에 친 것
	assert_bool(PilsalCounterAnswer.hasty(0.39, 0.4, 0.05)).is_false()  # 구간에 막 들어섰는데 그 앞에 친 것
	assert_bool(PilsalCounterAnswer.hasty(0.6, 0.4, 0.0)).is_false()  # 아직 구간 밖
	assert_bool(PilsalCounterAnswer.hasty(0.0, 0.4, 0.0)).is_false()  # 창이 열림
	assert_bool(PilsalCounterAnswer.hasty(0.2, 0.0, 0.0)).is_false()  # 규칙 끔


## 쉬지 않고 두드리는 손 (가장 느린 광개토도 0.65초 안에 한 번)은 구간을 못 지나간다: 구간이 평타 간격보다 짧아도 창 안 첫 손까지 비면 창이 남는다.
func test_shimazu_values() -> void:
	var d := load("res://data/combat/pilsal_answer/shimazu_counter.tres") as PilsalAnswerData
	assert_float(d.hasty_sec).is_between(0.3, 0.5)
	assert_float(PilsalAnswerData.new().hasty_sec).is_equal(0.0)
	assert_float(d.counter_window(0)).is_equal_approx(0.55, 0.001)  # 보통만 넓힘 (사용자 23 "살짝 빡센데")
	assert_float(d.counter_window(1)).is_equal_approx(0.45, 0.001)
	assert_float(d.counter_window(2)).is_equal_approx(0.4, 0.001)
	assert_float(d.hasty(0)).is_equal_approx(0.2, 0.001)
	assert_float(d.hasty(1)).is_equal_approx(0.4, 0.001)
	assert_float(d.hasty(2)).is_equal_approx(0.4, 0.001)


## 저절로 나간 기술은 손이 아니다: cast_at이 막 찍혀도 서두른 것이 아니다 (자동 4타·내닫기 기술, 12-23 검토).
func test_automatic_casts_are_not_hands() -> void:
	_hero("yi_sun_sin")
	t = 5.0
	caster.cast_at = 5.0
	assert_float(PilsalCounterAnswer.since_hand(player, t)).is_greater(100.0)
	caster.combo_tap()
	assert_float(PilsalCounterAnswer.since_hand(player, t)).is_equal(0.0)


## 굳을 때 글이 답과 같은 말을 한다: 받아칠 수 있으면 글 없음 (창이 열릴 때 open_text, 12-25), 서둘렀으면 그 까닭까지, 다른 대장이면 '내달려라'.
func test_lock_text_matches_the_answer() -> void:
	var e := sp.spawn_at(BossModePick.apply(load("res://data/enemies/noryang_shimazu.tres") as EnemyData), Vector2.ZERO)
	e.set_physics_process(false)
	assert_str(PilsalCounterAnswer.lock_text(e)).is_equal("내달려라")
	e.set_meta(PilsalCounterAnswer.ON, true)
	assert_str(PilsalCounterAnswer.lock_text(e)).is_equal("")
	e.set_meta(PilsalCounterAnswer.LEGS, PackedInt32Array([PilsalCounterAnswer.Leg.FEINT, PilsalCounterAnswer.Leg.REAL]))
	assert_str(PilsalCounterAnswer.lock_text(e)).is_equal("")  # 치지 않는 가짜 다리에 내닫기를 쓰게 하지 않는다 (12-28)
	e.remove_meta(PilsalCounterAnswer.LEGS)
	e.set_meta(PilsalCounterAnswer.SPENT, true)
	assert_str(PilsalCounterAnswer.lock_text(e)).is_equal("서둘렀다 — 내달려라")


## 안내 글은 필살이 걸릴 때가 아니라 마지막 칼 예고에서 센다 (걸릴 때는 이름 외침이 지움).
func test_hint_waits_for_the_last_blade() -> void:
	_hero("yi_sun_sin")
	var e := _boss()
	assert_int(int(e.get_meta(BossPilsalAnswer.HINTS, 0))).is_equal(0)
	PilsalCounterAnswer.tick(e)
	assert_int(int(e.get_meta(BossPilsalAnswer.HINTS, 0))).is_equal(1)
	PilsalCounterAnswer.tick(e)
	assert_int(int(e.get_meta(BossPilsalAnswer.HINTS, 0))).is_equal(1)


## 피하기만 하면 "피했다" 아래 한마디 (사용자 12-25 "피해도 기꺾이 안 걸려"): 한 판에 두 번, 지옥은 없음, 답이 걸리지 않은 돌진은 없음.
func test_dodged_word_twice_and_never_on_hell() -> void:
	_hero("yi_sun_sin")
	var e := _boss()
	assert_bool(PilsalCounterAnswer.on(e)).is_true()
	e.difficulty_mode = 2
	assert_str(PilsalCounterAnswer.dodged_word(e)).is_equal("")
	e.difficulty_mode = 1
	assert_str(PilsalCounterAnswer.dodged_word(e)).is_equal("반격하면 기세가 꺾인다")
	e.difficulty_mode = 0
	assert_str(PilsalCounterAnswer.dodged_word(e)).is_equal("반격하면 기세가 꺾인다")
	assert_str(PilsalCounterAnswer.dodged_word(e)).is_equal("")
	e.remove_meta(PilsalCounterAnswer.TOLD)
	e.remove_meta(PilsalCounterAnswer.ON)
	assert_str(PilsalCounterAnswer.dodged_word(e)).is_equal("")


## 돌진 예고 동안 반격은 창이 열릴 때까지 잠긴다 (12-25: 앞서 피해 열린 반격을 예고 중에 써 버려 창을 잃던 것). 잠긴 탭은 창을 안 없앤다.
func test_counter_is_shut_until_the_window() -> void:
	_hero("yi_sun_sin")
	caster.open_counter(3.0)
	assert_bool(caster.is_counter_open()).is_true()
	var b := _boss()
	_run(b, 0.8)
	assert_bool(caster.is_counter_shut()).is_true()
	assert_int(caster.preview_slot()).is_not_equal(SkillCaster.Slot.COUNTER)
	caster.on_evade()  # 예고 중에 다른 적을 피해도
	assert_bool(caster.is_counter_open()).is_false()
	_run(b, 0.45)
	assert_bool(caster.is_counter_open()).is_true()  # 창
	assert_bool(b.has_meta(PilsalCounterAnswer.SPENT)).is_false()


## 필살이 접히거나, 돌진이 끝나거나, 부르던 대장이 갑자기 사라져도 잠금은 풀린다.
func test_shut_always_lets_go() -> void:
	_hero("yi_sun_sin")
	for how: String in ["clear", "strike", "gone"]:
		var b := _boss()
		_run(b, 0.5)
		assert_bool(caster.is_counter_shut()).override_failure_message(how).is_true()
		match how:
			"clear":
				PilsalCounterAnswer.clear(b)
			"strike":
				b.attack.state = EnemyAttack.State.RECOVER
				PilsalCounterAnswer.tick(b)
			"gone":
				t += PilsalCounterAnswer.SHUT_KEEP + 0.01
		assert_bool(caster.is_counter_shut()).override_failure_message(how).is_false()
		b.free()


## 이 답의 글들은 720 너비 화면에 잘리지 않고 들어간다 (12-25 사진: "지금 반격하거나 내달"에서 잘림).
func test_words_fit_the_screen() -> void:
	var d := load("res://data/combat/pilsal_answer/shimazu_counter.tres") as PilsalAnswerData
	for row: Array in [[d.hint, PilsalCounterAnswer.LONG_PX], [d.open_text, PilsalCounterAnswer.open_px(d.open_text)], [d.hasty_text, PilsalCounterAnswer.LONG_PX], [d.dodged_text, BigBeatCueView.TIP_PX]]:
		var w := UiStyle.TITLE_FONT.get_string_size(row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, row[1]).x
		assert_float(w).override_failure_message("%s %.0f" % [row[0], w]).is_less(720.0 * BigBeatCueView.FIT)
