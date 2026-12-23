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


## 높이 뜬 동안은 붙어 있는 영웅 위로 지나가고 (내닫아도 못 되받음), 낮아지면 되받아진다. 제 방패·졸병은 답 탄을 막지 않는다.
func test_the_arrow_passes_over_a_hero_beside_the_boss() -> void:
	var r := _boss_with_hero()
	var p: Player = r[0]
	var a := EnemyArrow.new()
	a.setup(p, p.global_position, _d().shot)
	a.shooter = r[2]
	a.low_from = _d().reflect_min_px
	a.set_meta(BossPilsalAnswer.SHOT, true)
	r[1].add_child(a)
	a.set_physics_process(false)
	a.direction = Vector2.DOWN
	p.dash = DashCharges.new(2, 1.0)
	p.request_dash(Vector2.DOWN)
	assert_float(a.lift()).is_equal_approx(EnemyArrow.HIGH_PX, 0.1)
	assert_bool(a.step(1.0 / 60.0)).is_false()
	assert_bool(a.evaded).is_false()
	a.traveled = _d().reflect_min_px
	a.global_position = p.global_position
	assert_float(a.lift()).is_equal(0.0)  # 이때부터 종이빛 테두리도 켜진다 (ShotTrailLayer)
	a.step(1.0 / 60.0)
	assert_bool(a.evaded).is_true()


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
