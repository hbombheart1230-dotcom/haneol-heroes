extends GdUnitTestSuite
## 큰 글은 한 번에 하나 (12-29): "경지 오름"은 필살 답 글·"광폭 · 무적" 뒤에, 넓은 화면의 등장 그림 동안 위 체력 띠는 비킨다.


func before_test() -> void:
	BigBeatCueView._word = null


func test_level_up_waits_for_the_answer_word() -> void:
	var hud: Hud = auto_free(Hud.new())
	add_child(hud)
	assert_bool(hud._big_text_up()).is_false()
	var b: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	b.data = load("res://data/enemies/myeongnyang_kurushima.tres")
	add_child(b)
	b.set_physics_process(false)
	BigBeatCueView.stagger(b, "내달려라", 2.0, 84, 0.2)
	assert_bool(hud._big_text_up()).is_true()
	BigBeatCueView.stagger(b, "", 2.0, 84, 0.2, "꺾어라!", 1.0)  # 금빛 머리 글만
	assert_bool(hud._big_text_up()).is_true()
	BigBeatCueView.dodged(b)
	assert_bool(hud._big_text_up()).is_true()
	BigBeatCueView.dismiss(b)


func test_level_up_waits_for_the_frenzy_word() -> void:
	var hud: Hud = auto_free(Hud.new())
	add_child(hud)
	var fb: Feedback = auto_free(Feedback.new())
	fb.fx = auto_free(FxLayer.new())
	var old := Feedback.instance
	Feedback.instance = fb
	fb.fx.add_label(Vector2.ZERO, "광폭 · 무적", Color.WHITE, 80, 1.0, BossFrenzyMark.RIM, BossFrenzyMark.TAG)
	assert_bool(hud._big_text_up()).is_true()
	var b: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	assert_bool(EnemyBars.name_rests(b)).is_false()  # 외치지 않는 대장의 이름은 그대로
	b.set_meta(BossFrenzyRoar.ROAR, true)
	assert_bool(EnemyBars.name_rests(b)).is_true()  # 몸 위의 두 글도 하나씩
	fb.fx._process(10.0)
	assert_bool(EnemyBars.name_rests(b)).is_false()
	b.remove_meta(BossFrenzyRoar.ROAR)
	assert_bool(hud._big_text_up()).is_false()
	Feedback.instance = old


## "경지 오름"이 이름 자리에 떠 있는 동안 그 이름표만 쉰다 (대마도 중장).
func test_names_rest_under_the_level_up_word() -> void:
	var e: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	e.data = load("res://data/enemies/myeongnyang_kurushima.tres")
	add_child(e)
	e.set_physics_process(false)
	var badge := HeroBadge.new()
	assert_bool(HeroBadge.level_box().has_area()).is_false()
	badge.on_level_up(2)
	var to_world := e.get_viewport().get_canvas_transform().affine_inverse()
	var mid := HeroBadge.level_box().get_center()
	e.global_position = to_world * mid
	e.global_position += to_world * mid - EnemyNameTag.rect(e).get_center()
	assert_bool(EnemyBars.name_rests(e)).is_true()
	var bars: EnemyBars = auto_free(EnemyBars.new())
	bars._bosses = [e] as Array[Enemy]
	bars._mark_rests()
	assert_bool(e.has_meta(EnemyNameTag.REST)).is_true()  # 성질·변종 글도 함께
	badge.level_wait = true
	bars._mark_rests()
	assert_bool(e.has_meta(EnemyNameTag.REST)).is_false()
	assert_bool(EnemyBars.name_rests(e)).is_false()  # 글이 차례를 기다리는 동안은 이름이 보인다
	badge.level_wait = false
	e.global_position.y += 400.0
	assert_bool(EnemyBars.name_rests(e)).is_false()  # 다른 자리의 이름은 그대로
	e.global_position.y -= 400.0
	badge.level_t = 0.0
	assert_bool(EnemyBars.name_rests(e)).is_false()


## 폴드 비율에서는 그림이 위 체력 띠에 닿고, 카드가 걷히면 띠가 돌아온다.
func test_the_top_bar_steps_aside_only_while_the_picture_covers_it() -> void:
	var list: Array[EnemyData] = [load("res://data/enemies/myeongnyang_kurushima.tres")]
	var feel := BossIntroFeel.get_default()
	var bar := BossBarDrawer.TOP_FREE.y + BossBarDrawer.BAR_H
	assert_float(BossIntroDraw.top_y(list, feel, Vector2(1152, 1280))).is_less(bar)
	assert_float(BossIntroDraw.top_y(list, feel, Vector2(500, 1280))).is_greater(bar)
	var card: BossIntroCard = auto_free(BossIntroCard.new())
	card.feel = feel
	card.entries = list
	card.size = Vector2(1152, 1280)
	assert_bool(card.covers_bar()).is_false()  # 안 떠 있을 때
	card._len = 3.0
	card._start_ms = 0
	assert_bool(card.covers_bar()).is_true()
