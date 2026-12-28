extends GdUnitTestSuite
## 오시와케 되받기 (사용자 23 "화살 두세 개 정도 받아치기 하면 기꺾"): 네 발 가운데 보통 둘, 어려움·지옥 셋을 되받아 맞혀야 풀린다. 남은 수 글.

const DATA := "res://data/combat/pilsal_answer/oshiwake_fire_arrow.tres"


func after_test() -> void:
	Loc.apply(Loc.KO)


func _d() -> PilsalAnswerData:
	return load(DATA) as PilsalAnswerData


func _boss_with_hero() -> Array:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/gwanggaeto.tres")
	add_child(p)
	p.set_physics_process(false)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = p
	add_child(sp)
	sp.set_physics_process(false)
	var e := sp.spawn_at(load("res://data/enemies/silla_relief_chief.tres"), Vector2(0, -260))
	e.set_physics_process(false)
	return [p, sp, e]


func test_two_on_normal_three_on_hard_and_hell() -> void:
	var need := [2, 3, 3]
	for level in 3:
		var e: Enemy = _boss_with_hero()[2]
		e.difficulty_mode = level
		e.set_meta(BossPilsalAnswer.UNTIL, EnemyAttack.now_sec() + 6.0)
		PilsalReflectAnswer.start(e, _d())
		for i in need[level]:
			assert_int(BossPilsalAnswer.left(e)).override_failure_message("난이도 %d, %d번" % [level, i]).is_equal(1)
			PilsalReflectAnswer.hit(e)
		assert_int(BossPilsalAnswer.left(e)).is_equal(0)
		BossPilsalAnswer.clear(e)
		assert_bool(e.has_meta(PilsalReflectAnswer.HITS)).is_false()


func test_a_hit_outside_the_window_does_not_count() -> void:
	var e: Enemy = _boss_with_hero()[2]
	PilsalReflectAnswer.hit(e)
	assert_bool(e.has_meta(PilsalReflectAnswer.HITS)).is_false()


## 글: 처음엔 푸는 법, 이어서 되받은 수. 맞힐 때마다 바뀐다.
func test_the_count_is_shown() -> void:
	var e: Enemy = _boss_with_hero()[2]
	var d := _d()
	e.set_meta(BossPilsalAnswer.UNTIL, EnemyAttack.now_sec() + 6.0)
	PilsalReflectAnswer.start(e, d)
	assert_str(BigBeatCueView.of(e).stagger_word).is_equal("되받아쳐라 0/2")
	PilsalReflectAnswer.hit(e)
	assert_str(BigBeatCueView.of(e).stagger_word).is_equal("되받아쳐라 1/2")
	BossPilsalAnswer.clear(e)
	e.set_meta(BossPilsalAnswer.UNTIL, EnemyAttack.now_sec() + 6.0)
	e.set_meta(BossPilsalAnswer.HINT_NOW, true)
	BigBeatCueView.stagger(e, d.hint, 6.0, 52, 0.2)
	PilsalReflectAnswer.start(e, d)
	assert_str(BigBeatCueView.of(e).stagger_word).is_equal(d.hint)  # 처음 몇 번은 푸는 법 먼저
	e.set_meta(PilsalReflectAnswer.COUNT_AT, EnemyAttack.now_sec() - 0.01)
	e.set_meta(BossPilsalAnswer.NEXT_SHOT, INF)
	PilsalReflectAnswer.tick(e)
	assert_str(BigBeatCueView.of(e).stagger_word).is_equal(d.hint + "\n되받아쳐라 0/2")  # 푸는 법은 창 끝까지 (12-24)
	BigBeatCueView.dismiss(e)


## 대장 곁에서 내달으면 불화살은 높이 지나가고 (못 되받음), 물러난 자리에서 내달으면 불화살을 대장 코앞에서 만나도 되받아진다.
func test_where_the_dash_starts_decides() -> void:
	var far := _d().reflect_min_px + 5.0
	for start: float in [60.0, _d().reflect_min_px - 5.0, far]:
		var r := _boss_with_hero()
		var p: Player = r[0]
		var e: Enemy = r[2]
		e.global_position = Vector2.ZERO
		p.global_position = Vector2(0, start)
		var a := EnemyArrow.new()
		a.direction = Vector2.DOWN
		a.setup(p, Vector2(0, 50), _d().shot)
		a.shooter = e
		a.low_from = _d().reflect_min_px
		a.set_meta(BossPilsalAnswer.SHOT, true)
		r[1].add_child(a)
		a.set_physics_process(false)
		p.dash = DashCharges.new(2, 1.0)
		p.request_dash(Vector2.UP)
		p.global_position = Vector2(0, 60)  # 내달아 대장 코앞
		a.step(1.0 / 60.0)
		assert_bool(a.evaded).override_failure_message("%d px에서 시작" % start).is_equal(start == far)
		assert_bool(a.lift() > 0.0).is_equal(start != far)
		a.free()


## 곁에서 바깥으로 튀어 나간 내닫기는 (물러난 자리에서 불화살을 만나도) 되받기가 아니다 — 아무 쪽으로나 내닫는 손이 저절로 풀지 않게.
func test_dashing_out_from_beside_him_does_not_count() -> void:
	var r := _boss_with_hero()
	var p: Player = r[0]
	var e: Enemy = r[2]
	e.global_position = Vector2.ZERO
	p.global_position = Vector2(0, 120)
	p.dash = DashCharges.new(2, 1.0)
	p.request_dash(Vector2.DOWN)
	p.global_position = Vector2(0, 300)
	assert_bool(PilsalReflectAnswer.in_place(e, p, _d().reflect_min_px)).is_false()
	p.request_dash(Vector2.DOWN)  # 이어서 한 번 더: 이번엔 물러난 자리에서 시작
	assert_bool(PilsalReflectAnswer.in_place(e, p, _d().reflect_min_px)).is_true()


## 바닥 금빛과 판정은 같은 식: 금빛이면 되받아지고, 아니면 안 된다.
func test_gold_means_it_can_be_returned() -> void:
	var r := _boss_with_hero()
	var p: Player = r[0]
	var e: Enemy = r[2]
	e.global_position = Vector2.ZERO
	e.set_meta(BossPilsalAnswer.UNTIL, EnemyAttack.now_sec() + 6.0)
	var v := PilsalReflectView.make(e, _d().reflect_min_px)
	assert_float(v.radius).is_equal(_d().reflect_min_px)
	for at: float in [80.0, 195.0, 201.0, 320.0]:
		p.global_position = Vector2(0, at)
		v._process(1.0)
		assert_bool(v._ok >= 1.0).override_failure_message("%d px" % at).is_equal(PilsalReflectAnswer.in_place(e, p, _d().reflect_min_px))
		assert_bool(v._ok >= 1.0).is_equal(at >= 200.0)
	BossPilsalAnswer.clear(e)
	v.free()


## 필살이 거듭돼도 화살마다 열쇠가 다르다 (같으면 되받기 상한 둘에 걸려 셋째 필살부터 안 튕김).
func test_later_finishers_can_still_be_returned() -> void:
	var r := _boss_with_hero()
	var e: Enemy = r[2]
	var t := [100.0]
	EnemyAttack.clock = func() -> float: return t[0]
	var keys := {}
	var shots := 0
	for k in 4:
		e.set_meta(BossPilsalAnswer.UNTIL, t[0] + 6.0)
		PilsalReflectAnswer.start(e, _d())
		for i in 60:
			t[0] += 0.1
			PilsalReflectAnswer.tick(e)
		for c in r[1].get_children():
			if c is EnemyArrow:
				keys[(c as EnemyArrow).volley_key] = true
				shots += 1
				c.free()
		BossPilsalAnswer.clear(e)
	EnemyAttack.clock = Callable()
	assert_int(shots).is_equal(16)
	assert_int(keys.size()).is_equal(16)


## 넷째 화살도 창 안에 닿아 되돌아간다 (400px 날아옴), 필요한 수보다 늘 하나 넘게 쏜다.
func test_every_arrow_fits_in_the_window() -> void:
	var d := _d()
	assert_int(d.kind).is_equal(PilsalAnswerData.Kind.REFLECT)
	assert_int(d.count).is_equal(4)
	var back := 400.0 / ArrowDeflect.get_default().speed
	assert_float(d.shot_first + d.shot_every * (d.count - 1) + 400.0 / d.shot.projectile_speed + back).is_less(d.time)
	for level in 3:
		assert_int(d.reflect_need(level)).is_less(d.count)


## 답 창 동안 휘청해도 푸는 법 글은 남는다 ('휘청!'이 같은 자리에서 지우던 것, 12-23). 창 밖이면 '휘청!'.
func test_stagger_word_keeps_the_hint() -> void:
	var e: Enemy = _boss_with_hero()[2]
	e.set_meta(BossPilsalAnswer.UNTIL, EnemyAttack.now_sec() + 5.0)
	BigBeatCueView.stagger(e, _d().hint, 5.0, 60, 0.2)
	BreakSlump.opened(e, 0.8, false)
	assert_str(BigBeatCueView.of(e).stagger_word).is_equal(_d().hint)
	e.remove_meta(BossPilsalAnswer.UNTIL)
	BreakSlump.opened(e, 0.8, false)
	assert_str(BigBeatCueView.of(e).stagger_word).is_equal(BreakSlump.DATA.plain_word)
	BigBeatCueView.dismiss(e)


## 타격 멈춤이 시작되는 틀에도 글 시간은 한 틀만큼만 준다.
func test_text_time_survives_hit_stop() -> void:
	assert_float(BigBeatCueView.real_step(1.0 / 60.0, 1.0)).is_equal_approx(1.0 / 60.0, 0.0001)
	assert_float(BigBeatCueView.real_step(0.05 / 60.0, 0.05)).is_equal_approx(1.0 / 60.0, 0.0001)
	assert_float(BigBeatCueView.real_step(1.0 / 60.0, 0.05)).is_less_equal(0.05)


## 멈춤이 길게 이어져도 (배율 1·0.3·0.05·0.0005·0) 1초 글은 2초 남짓 안에 사라진다.
func test_text_always_goes_away() -> void:
	for scale: float in [1.0, 0.3, 0.05, 0.0005, 0.0]:
		var left := 1.0
		var frames := 0
		while left > 0.0 and frames < 600:
			left -= BigBeatCueView.real_step(scale / 60.0, scale)
			frames += 1
		assert_int(frames).override_failure_message("배율 %s: %d틀" % [scale, frames]).is_less(130)


## 날아가는 불화살 하나를 세운다 (영웅에게서 dy 아래 = 이미 지나감, 위 = 오는 중).
func _shot(r: Array, dy: float) -> EnemyArrow:
	var a := EnemyArrow.new()
	a.direction = Vector2.DOWN
	a.setup(r[0], (r[0] as Player).global_position + Vector2(0, dy), _d().shot)
	a.shooter = r[2]
	a.set_meta(BossPilsalAnswer.SHOT, true)
	a.add_to_group(BossPilsalAnswer.GROUP)
	r[1].add_child(a)
	a.set_physics_process(false)
	return a


## 셀 수 없게 되면 '되받아쳐라'가 화면에서 걷힌다 (37): 불화살이 더 오면 '내달려라', 다 지나갔으면 글 없음, 뒤쫓아 되받아 다시 되면 수가 돌아온다.
## 지옥(푸는 법을 안 말하는 판)은 '내달려라' 없이 수만 걷고, 아직 안 쏜 꺼진 발은 셀 수 있는 발로 치지 않는다.
func test_the_words_change_when_the_count_is_out_of_reach() -> void:
	for level: int in [0, 2]:
		var r := _boss_with_hero()
		var e: Enemy = r[2]
		e.difficulty_mode = level
		e.set_meta(BossPilsalAnswer.UNTIL, EnemyAttack.now_sec() + 6.0)
		PilsalReflectAnswer.start(e, _d())
		e.set_meta(BossPilsalAnswer.NEXT_SHOT, INF)
		e.remove_meta(PilsalReflectAnswer.DUD_NTH)
		e.remove_meta(PilsalReflectAnswer.COUNT_AT)
		var need := _d().reflect_need(level)
		var count := ("되받아쳐라 0/%d" if level == 0 else "0/%d") % need
		e.set_meta(BossPilsalAnswer.SHOTS_LEFT, need - 1)
		var a := _shot(r, -100.0)
		PilsalReflectAnswer.tick(e)
		assert_str(BigBeatCueView.of(e).stagger_word).is_equal(count)  # 오는 것까지 받으면 된다
		a.global_position.y += 300.0  # 지나갔다
		PilsalReflectAnswer.tick(e)
		if level == 0:
			assert_str(BigBeatCueView.of(e).stagger_word).is_equal("내달려라")
		else:
			assert_object(BigBeatCueView.of(e)).is_null()
		a.global_position.y -= 300.0
		PilsalReflectAnswer.tick(e)
		assert_str(BigBeatCueView.of(e).stagger_word).is_equal(count)  # 다시 된다
		a.free()
		e.set_meta(BossPilsalAnswer.SHOTS_LEFT, 0)
		PilsalReflectAnswer.tick(e)
		assert_object(BigBeatCueView.of(e)).is_null()  # 올 것이 없다
		var all := BossPilsalAnswer.data_of(e).count
		e.set_meta(BossPilsalAnswer.SHOTS_LEFT, need)
		assert_int(PilsalReflectAnswer.late(e)).is_equal(PilsalReflectAnswer.Late.NO)
		e.set_meta(PilsalReflectAnswer.DUD_NTH, all - 1)
		assert_int(PilsalReflectAnswer.late(e)).is_equal(PilsalReflectAnswer.Late.SHOTS)
		BossPilsalAnswer.clear(e)
		assert_bool(e.has_meta(PilsalReflectAnswer.LATE)).is_false()


func test_the_late_word_is_warmed() -> void:
	var stage: StageTheme = null
	for file in DirAccess.get_files_at("res://data/stages"):
		var s := load("res://data/stages/" + file.trim_suffix(".remap")) as StageTheme if file.trim_suffix(".remap").ends_with(".tres") else null
		if s and s.boss and s.boss.id == &"silla_relief_chief":
			stage = s
	assert_object(stage).is_not_null()
	var px := 0
	for t: Array in BossTextWarm.texts(TextWarm.bosses(stage)):
		if int(t[2]) == PilsalReflectAnswer.LATE_PX and "내" in String(t[1]) and "달" in String(t[1]) and "려" in String(t[1]):
			px = int(t[2])
	assert_int(px).is_equal(PilsalReflectAnswer.LATE_PX)
