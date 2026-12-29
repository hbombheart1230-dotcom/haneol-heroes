extends GdUnitTestSuite
## 정예·중장의 화살 꼬리 = 전장 원소 (ShotTrailData.streak_of, 33 메인 12-28): 화살이 먼저 보이고, 보라·붉은색은 없다.

const K := EnemyAttackData.Kind


func after_test() -> void:
	EnemyFxSet.stage_now = null


func _shot(id: String) -> Array:
	var data := load("res://data/enemies/%s.tres" % id) as EnemyData
	var e: Enemy = auto_free(Enemy.new())
	e.data = data
	for d: EnemyAttackData in data.patterns + [data.attack]:
		if d and d.kind == K.SHOOT:
			e.attack = EnemyAttack.new(d)
			return [e, d]
	return []


func test_the_streak_takes_the_stage_element() -> void:
	var t := ShotTrailData.default().streak_tint
	for row: Array in [["silla_archer", "oshiwake_iron"], ["yodong_archer", "murongxi_blizzard_troop"], ["tsushima_crossbow", "soda_powder"]]:
		var el := load("res://data/vfx/element/%s.tres" % row[1]) as BossElementSet
		EnemyFxSet.stage_now = el
		var x := _shot(row[0])
		assert_that(ShotTrailData.streak_of(x[0], x[1])).override_failure_message(row[0]).is_equal(t[el.element])
	var gun := _shot("waegun_gunner_captain")
	assert_float(ShotTrailData.streak_of(gun[0], gun[1]).a).is_equal(0.0)
	EnemyFxSet.stage_now = null
	var bare := _shot("silla_archer")
	assert_float(ShotTrailData.streak_of(bare[0], bare[1]).a).is_equal(0.0)


## 전장 원소마다 색이 있고, 보라(사임당)와 붉은색(예고)이 아니다. 불·화약은 주황 쪽.
func test_every_element_has_a_safe_colour() -> void:
	var t := ShotTrailData.default().streak_tint
	for f in DirAccess.get_files_at("res://data/vfx/element"):
		var el := load("res://data/vfx/element/" + f.trim_suffix(".remap")) as BossElementSet
		if el == null or el.element == &"":
			continue
		assert_bool(t.has(el.element)).override_failure_message(f).is_true()
	for key: StringName in t:
		var c: Color = t[key]
		assert_bool(c.s > 0.25 and (c.h < 0.05 or c.h > 0.68)).override_failure_message(String(key)).is_false()


## 화살(120 × 30px)이 먼저: 꼬리 끝까지 화살 길이의 1.5배 안, 굵기는 화살보다 가늘다.
func test_the_arrow_reads_first() -> void:
	var d := ShotTrailData.default()
	assert_float(d.streak_len).is_less_equal(120.0 * 1.5)
	assert_float(d.streak_width).is_less(11.0)  # 그림 30px은 빈 곳이 많다: 보이는 깃은 11px
	assert_float(d.streak_from).is_greater(0.0)
	assert_float(d.under_width).is_less(15.0)  # 몸 밑 붓 획: 촉(20px)보다 가늘어 촉이 나온다


## 타원 대신 밑획은 화살에만 (총알·포탄은 종이빛 번짐 그대로), 답 화살(low_from)에도 없다.
func test_the_stroke_is_for_arrows_only() -> void:
	var d := ShotTrailData.default()
	var l: ShotTrailLayer = auto_free(ShotTrailLayer.new())
	var a: EnemyArrow = auto_free(EnemyArrow.new())
	a.direction = Vector2.RIGHT
	a.traveled = 300.0
	l._paint_shot(a, d)
	assert_int(l._b._stroke.points.size()).is_equal(8)  # 몸 밑 + 촉 밑
	assert_int(l._b._wash.points.size()).is_equal(4)  # 그림자뿐
	a.streak = Color(0.5, 0.8, 0.9, 0.95)
	var hairs := l._b._tail.points.size()
	l._paint_shot(a, d)
	assert_int(l._b._tail.points.size() - hairs).is_equal(hairs + 8)  # 먹 자취 + 원소 털 둘
	var n := l._b._stroke.points.size()
	a.look = ShotLookData.new()
	l._paint_shot(a, d)
	assert_int(l._b._stroke.points.size()).is_equal(n)
	a.look = null
	a.low_from = 1.0
	l._paint_shot(a, d)
	assert_int(l._b._stroke.points.size()).is_equal(n)


## 쏠 때 화살에 전장 원소색이 실린다 (정예 명궁).
func test_firing_puts_the_colour_on_the_arrow() -> void:
	EnemyFxSet.stage_now = load("res://data/vfx/element/oshiwake_iron.tres") as BossElementSet
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	var e: Enemy = preload("res://scenes/enemy.tscn").instantiate()
	e.data = load("res://data/enemies/silla_archer.tres")
	e.set_physics_process(false)
	host.add_child(e)
	for d: EnemyAttackData in e.data.patterns + [e.data.attack]:
		if d and d.kind == K.SHOOT:
			e.attack.data = d
			break
	e.attack.aim_dir = Vector2.DOWN
	EnemyActions.fire_arrow(e)
	var got := host.get_children().filter(func(c: Node) -> bool: return c is EnemyArrow)
	assert_int(got.size()).is_greater(0)
	for a: EnemyArrow in got:
		a.set_physics_process(false)
		assert_that(a.streak).is_equal(ShotTrailData.default().streak_tint[&"iron"])
