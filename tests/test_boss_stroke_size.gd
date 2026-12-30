extends GdUnitTestSuite
## 대장 획의 크기 (39 크기 1걸음): 획이 예고를 채우고 영웅 몸 밖으로 나오되 판정의 15%를 넘지 않는다. 판정은 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const OVER := 1.15

var _was: Feedback


func before_test() -> void:
	_was = Feedback.instance
	var f := auto_free(Feedback.new()) as Feedback
	f.fx = auto_free(FxLayer.new())
	add_child(f.fx)
	add_child(f)


func after_test() -> void:
	Feedback.instance = _was
	EnemyAttack.active_windups = 0


func _enemy(id: String) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load("res://data/enemies/%s.tres" % id)
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = Vector2.ZERO
	return e


## 곧은 내려베기: 가운데에서 띠의 양옆을 다 덮고 (한쪽 반이 아니라), 끝은 판정 너머로 조금.
func test_straight_chops_fill_both_sides_of_the_band() -> void:
	for f: String in ["limanju_blade", "galdahap_cut"]:
		var d := (load("res://data/vfx/flow/%s.tres" % f) as BladeCutData).chop
		assert_object(d).override_failure_message(f).is_not_null()
		var w := 100.0 * d.broad
		for i in 21:
			var s := i / 20.0
			var top := BladeCutFx.edge(d, s, w)
			assert_float(top).is_less_equal(50.0 * OVER + 0.01)
			assert_float(top - BladeCutFx.thickness(d, s, w)).is_greater_equal(-50.0 * OVER - 0.01)
		var mid := BladeCutFx.edge(d, 0.5, w)
		assert_float(mid).is_greater(45.0)
		assert_float(mid - BladeCutFx.thickness(d, 0.5, w)).is_less(-35.0)
		assert_float(d.over).is_between(0.05, 0.15)


## 곧은 띠에만 쓰고 가로로 쓰는 띠는 제 획 그대로.
func test_only_the_straight_band_uses_the_chop() -> void:
	var e := _enemy("four_garrisons_chief")
	var blade: BladeCutData = load("res://data/vfx/flow/limanju_blade.tres")
	var seen := {}
	for p: EnemyAttackData in e.data.patterns:
		var d := p
		while d and d.move_name == "칼 베기":
			e.attack.data = d
			e.attack.aim_dir = Vector2.DOWN
			assert_bool(BladeCutFx.strike(e, d)).is_true()
			var fx := Feedback.instance.fx.get_children().filter(func(n: Node) -> bool: return n is BladeCutFx).back() as BladeCutFx
			assert_object(fx.source).is_same(blade.chop if not d.swept() else blade)
			seen[d.swept()] = true
			d = d.follow_up
	assert_bool(seen.has(false)).is_true()


## 붓 그림의 빈 여백을 자른 띠: 폭과 끝이 판정의 15% 안이고, 잘라 쓰는 자리는 그림 안이다.
func test_cropped_bands_stay_near_the_judged_band() -> void:
	for f: String in ["kurushima_typhoon", "galohan_earth", "galdahap_snow"]:
		var s: BossElementSet = load("res://data/vfx/element/%s.tres" % f)
		var d := s.grab_band if s.grab_band else s.own_band
		assert_bool(Rect2(0, 0, 1, 1).encloses(d.band_crop.abs())).override_failure_message(f).is_true()
		assert_float(d.band_crop.size.y).is_less(1.0)
		for tier in 5:
			var fx := ElementStrokeFx.band(Feedback.instance.fx, d, Vector2.ZERO, Vector2.DOWN, 300.0, 100.0, tier, false)
			assert_float(fx.width * maxf(d.grow, 1.0)).is_between(100.0, 100.0 * OVER + 0.01)
			assert_float(fx.global_position.y).is_between(300.0, 300.0 * OVER)
			assert_that(fx.uv).is_equal(d.band_crop)


## 자르지 않은 붓 띠는 예전 그대로 (폭 = 띠 폭, 끝 = 띠 끝, 그림 다).
func test_uncropped_bands_are_unchanged() -> void:
	var d: ElementStrokeData = (load("res://data/vfx/element/limanju_ice.tres") as BossElementSet).own_band
	var fx := ElementStrokeFx.band(Feedback.instance.fx, d, Vector2.ZERO, Vector2.DOWN, 300.0, 100.0)
	assert_float(fx.width * maxf(d.grow, 1.0)).is_equal_approx(100.0, 0.01)
	assert_float(fx.global_position.y).is_equal_approx(300.0, 0.01)
	assert_that(fx.uv).is_equal(Rect2(0, 0, 1, 1))


## 평타 내려베기: 가운데가 옆으로 휘어 나오고 양 끝은 겨눈 줄 위, 판정 밖 15% 안. 굵기는 그대로 (12-23 평타 규칙, test_commander_basic).
func test_the_basic_cut_bows_out_from_behind_the_hero() -> void:
	var d: FlowRibbonData = load("res://data/vfx/flow/shimazu_basic.tres")
	var fx := FlowLineFx.line(Feedback.instance.fx, d, Vector2.ZERO, Vector2.DOWN, 260.0, 100.0, 0, d.tip)
	assert_float(absf(fx.at(0.5, 0.5).y)).is_greater(20.0)
	assert_float(fx.at(1.0, 0.5).y).is_equal_approx(0.0, 0.01)
	for i in 21:
		for v: float in [0.0, 1.0]:
			assert_float(absf(fx.at(i / 20.0, v).y)).is_less_equal(50.0 * OVER + 0.01)
	var plain := FlowLineFx.line(Feedback.instance.fx, d, Vector2.ZERO, Vector2.DOWN, 260.0, 100.0)  # 가로 쓸기는 곧게, 띠 길이 그대로
	assert_float(plain.at(1.0, 0.5).x).is_equal_approx(260.0, 0.01)
	assert_float(plain.at(0.5, 0.5).y).is_equal_approx(0.0, 0.01)


## 붙잡아 던지기: 손을 뻗은 띠에 한 획. 이 디버프가 아닌 기술에는 안 긋는다.
func test_the_grab_draws_one_stroke_over_its_reach() -> void:
	var e := _enemy("jurchen_chieftain")
	var bands := func() -> Array: return Feedback.instance.fx.get_children().filter(func(n: Node) -> bool: return n is ElementStrokeFx)
	e.attack.aim_dir = Vector2.DOWN
	e.attack.data = e.data.patterns[0]
	BossGrabView.reach(e)
	assert_int(bands.call().size()).is_equal(0)
	e.attack.data = load("res://data/enemies/frenzy_skill/galdahap.tres").trade_in
	assert_str(e.attack.data.move_name).is_equal("붙잡아 던지기")
	BossGrabView.reach(e)
	assert_int(bands.call().size()).is_equal(1)
	var fx := bands.call()[0] as ElementStrokeFx
	assert_float(fx.line_len).is_between(e.attack.data.length, e.attack.data.length * OVER)
	assert_float(fx.tip()).is_greater(0.8)  # 맞는 틀에 거의 다 그어져 있다
	assert_float(fx.uv.size.x).is_less(0.0)  # 흩어지는 꼬리가 띠 끝 쪽


## 갈로한 도끼: 획이 맞는 원 안에 꽂힌다 (예전엔 원의 대장 쪽 가장자리).
func test_the_axe_lands_inside_the_circle() -> void:
	var d: AxeSplitData = load("res://data/vfx/hit/galohan_split.tres")
	assert_float(d.swing_in).is_between(0.5, 0.8)
	var old := AxeSplitData.new()
	assert_float(old.swing_in + old.swing_side).is_equal(0.0)


## 오시와케 긴 창 (39): 네 자리(제 차례 · 방패벽 뒤 · 읽기 뒤 · 지옥) 모두 띠를 채우는 쇠빛 한 획을 긋고, 이름은 서로 달라 고르기에 안 섞인다.
func test_the_long_spear_fills_its_band() -> void:
	var e := _enemy("silla_relief_chief")
	var s: BossElementSet = load("res://data/vfx/element/oshiwake_iron.tres")
	var d: BladeCutData = load("res://data/vfx/flow/oshiwake_spear.tres")
	var hell: EnemyAttackData = (load("res://data/enemies/frenzy_skill/oshiwake.tres").attack as EnemyAttackData).debuff.hell_follow
	var seen := {}
	var all: Array = [hell]
	for p: EnemyAttackData in e.data.patterns:
		var a := p
		while a:
			all.append(a)
			a = a.follow_up
	for a: EnemyAttackData in all:
		if not String(a.resource_name).begins_with("long_spear"):
			continue
		seen[String(a.resource_name)] = true
		assert_object(s.cut_for(BossElementFx.move_id(a), a)).is_same(d)
		e.attack.data = a
		e.attack.aim_dir = Vector2.DOWN
		assert_bool(StrikeLead.fits(e, a)).is_true()  # 맞기 0.12초 앞부터 긋는다
		assert_bool(BladeCutFx.strike(e, a)).is_true()
	assert_array(seen.keys()).contains(["long_spear", "long_spear_wall", "long_spear_hell"])
	var fx := Feedback.instance.fx.get_children().filter(func(n: Node) -> bool: return n is PushStrokeFx).back() as PushStrokeFx
	assert_object(fx).is_not_null()  # 벤 자국이 아니라 곧은 찌름
	assert_array(Feedback.instance.fx.get_children().filter(func(n: Node) -> bool: return n is BladeCutFx)).is_empty()
	var last := e.attack.data
	assert_float(fx._len).is_between(last.length, last.length * OVER)
	assert_float(fx._w).is_between(last.width, last.width * OVER)
	assert_float(absf(angle_difference(fx.global_rotation, PI * 0.5))).is_less(0.01)
