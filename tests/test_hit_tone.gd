extends GdUnitTestSuite
## 정예·중장이 친 순간의 붓 호 (36): 전장 원소의 색, 때린 쪽에서 들어온다. 개머리판은 한쪽으로 미는 한 획.

const L := PaintFlashLayer.Layer
const K := EnemyAttackData.Kind
const SETS := ["waki_dry_troop", "kurushima_typhoon_troop", "shimazu_fire", "limanju_ice_troop", "galdahap_snow_troop", "murongxi_blizzard_troop",
	"oshiwake_iron", "galohan_earth", "soda_powder", "oidang_moss", "jungnim_leaves", "mukpo_bees"]


func _el(id: String) -> BossElementSet:
	return load("res://data/vfx/element/%s.tres" % id) as BossElementSet


func _enemy(elite: bool, el: BossElementSet) -> Enemy:
	var e: Enemy = auto_free(Enemy.new())
	e.data = EnemyData.new()
	e.data.is_elite = elite
	e.data.attack_fx = EnemyFxSet.new()
	e.data.attack_fx.element = el
	e.body_radius = 40.0
	var a := EnemyAttackData.new()
	a.kind = K.CONE
	a.radius = 200.0
	e.attack = EnemyAttack.new(a)
	e.attack.aim_dir = Vector2.DOWN
	e.attack.target_point = Vector2(0, 150)
	return e


## 붓 호 한 조각의 번호.
func _arc(l: PaintFlashLayer) -> int:
	var t: int = l._tex_index[TroopHitData.get_default().arc_art]
	for i in l._t.size():
		if l._t[i] >= 0.0 and l._tex[i] == t:
			return i
	return -1


func _hue_far(a: float, b: float) -> float:
	return absf(wrapf(a - b, -0.5, 0.5))


## 열두 전장 모두 색이 있고, 예고의 빨강·사임당의 보라가 아니다.
func test_every_stage_has_a_tone_not_red_or_purple() -> void:
	var d := TroopHitData.get_default()
	for id: String in SETS:
		var c := TroopHitFx.arc_tone(d, _el(id))
		assert_object(_el(id).hit_tone).override_failure_message(id).is_not_null()
		assert_bool(c.is_equal_approx(d.arc_color)).override_failure_message(id).is_false()
		assert_float(c.a).is_equal_approx(TroopHitFx.arc_alpha(d, _el(id)), 0.001)
		if c.s > 0.25:
			assert_float(_hue_far(c.h, 0.0)).override_failure_message(id + " 빨강").is_greater(0.04)
			assert_float(_hue_far(c.h, 0.79)).override_failure_message(id + " 보라").is_greater(0.1)
	assert_that(TroopHitFx.arc_tone(d, null)).is_equal(d.arc_color)


func test_only_commanders_wear_it() -> void:
	var d := TroopHitData.get_default()
	var el := _el("shimazu_fire")
	var l: PaintFlashLayer = auto_free(PaintFlashLayer.new())
	TroopHitFx.play(l, _enemy(true, el))
	assert_that(l._color[_arc(l)]).is_equal(TroopHitFx.arc_tone(d, el))
	assert_float(l._life[_arc(l)]).is_equal_approx(d.arc_time, 0.001)
	var l2: PaintFlashLayer = auto_free(PaintFlashLayer.new())
	TroopHitFx.play(l2, _enemy(false, el))
	assert_that(l2._color[_arc(l2)]).is_equal(Color(d.arc_color, d.hit_alpha))  # 졸병: 공용 색, 막 위의 짧은 획 (39)
	assert_float(l2._life[_arc(l2)]).is_equal_approx(d.hit_time, 0.001)


## 앞머리가 때린 쪽에서 떠나, 다 컸을 때 맞닿는 자리 바로 앞에서 멈춘다.
func test_arc_comes_from_the_hitter() -> void:
	var d := TroopHitData.get_default()
	var r := 60.0
	var w := TroopHitFx.arc_way(d, r)
	var half := r * d.arc_k * 0.5
	assert_float(d.arc_to).is_greater(d.arc_from)  # 앞머리가 영웅 쪽으로 (그림이 커지는 몫까지 셈해서)
	assert_float(d.arc_to).is_less(0.0)  # 영웅 몸 앞에서 멈춤
	assert_float(w.x + half).is_equal_approx(r * d.arc_from, 0.01)
	assert_float(w.x + w.y * d.arc_time + half * (1.0 + TroopHitFx.ARC_GROW)).is_equal_approx(r * d.arc_to, 0.01)


## 졸병까지 전장 색을 입는 것은 한산뿐이고 (hit_small), 정예·중장만 제 획으로 긋는다 (39).
func test_only_hansan_grunts_wear_silver() -> void:
	var d := TroopHitData.get_default()
	for id: String in SETS:
		var el := _el(id)
		var mine := id == "waki_dry_troop"
		assert_object(TroopHitFx.own_stroke(el, false)).override_failure_message(id).is_null()
		assert_bool(TroopHitFx.own_stroke(el, true) != null).override_failure_message(id).is_equal(mine)
		var l: PaintFlashLayer = auto_free(PaintFlashLayer.new())
		TroopHitFx.play(l, _enemy(false, el))
		assert_that(l._color[_arc(l)]).override_failure_message(id).is_equal(Color(TroopHitFx.arc_tone(d, el) if mine else d.arc_color, d.hit_alpha))
	assert_object(TroopHitFx.own_stroke(null, true)).is_null()


## 한산 (39): 호는 제 휜 획으로 몸 아래에. 크기·다가오는 길은 공용 호와 같다.
func test_hansan_arc_is_its_own_stroke_at_the_same_size() -> void:
	var d := TroopHitData.get_default()
	var s := _el("waki_dry_troop").hit_stroke
	assert_object(s).is_not_null()
	assert_float(s.life()).is_between(d.arc_time * 0.8, d.arc_time * 1.2)
	for id: String in SETS:
		assert_bool(_el(id).hit_stroke != null).override_failure_message(id).is_equal(id == "waki_dry_troop")
	var root: Node2D = auto_free(Node2D.new())
	add_child(root)
	var wide := 300.0
	var way := TroopHitFx.arc_way(d, wide / d.arc_k)
	var fx := HitArcFx.play(root, s, Vector2(40, 60), Vector2.DOWN, wide, way)
	assert_bool(fx.z_as_relative).is_false()
	fx._t = s.draw_on
	fx._build(0.0, 1.0)
	var box := Rect2(fx.to_global(fx._pts[0]), Vector2.ZERO)
	for p in fx._pts:
		box = box.expand(fx.to_global(p))
	assert_float(box.size.y).is_between(wide * 0.9, wide * 1.15)  # 겨눈 쪽(아래)으로 긴 변
	assert_float(box.size.x).is_between(wide * 0.45, wide * 0.6)
	assert_float(box.end.y).is_between(60.0 + way.x + wide * 0.4, 60.0 + way.x + wide * 0.6)  # 앞머리 = 공용 호의 앞머리


func _butt() -> EnemyAttackData:
	return load("res://data/enemies/draw/hansan_mid/gun_butt.tres") as EnemyAttackData


## 실제 기술이 걸리고, 맞는 틀에 둘레를 다 덮어 판정 끝에 닿으며, 겨눈 쪽이 등 뒤보다 훨씬 굵다.
func test_gun_butt_leans_but_reaches_all_round() -> void:
	var b := _el("waki_dry_troop").elite
	var d := _butt()
	assert_bool(EliteBrush.shoves(b, d)).is_true()
	assert_object(EliteBrush.led(b, d)).is_same(b.shove)
	var root: Node2D = auto_free(Node2D.new())
	add_child(root)
	var fx := ElementStrokeFx.cone(root, b.shove, Vector2.ZERO, Vector2.DOWN, d.radius, 360.0, 1.0, 1)[0]
	fx._t = b.shove.draw_on * 0.25
	fx._build(0.0, fx.tip())
	var early := _reach(fx)
	fx._t = b.shove.draw_on
	fx._build(0.0, fx.tip())
	assert_float(early).is_less(d.radius * 0.8)
	assert_float(_reach(fx)).is_between(d.radius * 0.9, d.radius * 1.15)
	var n := ElementStrokeFx.SEGS
	var front := fx._pts[n].distance_to(fx._pts[n + 1])
	var back := fx._pts[2].distance_to(fx._pts[3])
	assert_float(front).is_greater(back * 3.0)
	assert_vector((fx._pts[n] + fx._pts[n + 1]).normalized()).is_equal_approx(Vector2.DOWN, Vector2.ONE * 0.05)
	assert_float((fx._pts[0] + fx._pts[1]).normalized().dot(Vector2.UP)).is_greater(0.95)


func _reach(fx: ElementStrokeFx) -> float:
	var r := 0.0
	for p in fx._pts:
		r = maxf(r, p.length())
	return r


## 미는 획만 달라진다: 다른 획의 길은 그대로.
func test_other_strokes_do_not_push() -> void:
	var b := _el("waki_dry_troop").elite
	for s: ElementStrokeData in [b.cone, b.push, b.charge, b.cut]:
		assert_float(s.push_from).is_equal(0.0)


## 빗나가면 정예도 졸병도 아무것도 없다. 피해 0인 기술은 맞든 아니든 아무것도 없다.
func test_nothing_says_hit_when_nobody_was_hit() -> void:
	var el := _el("mukpo_bees")
	var l: PaintFlashLayer = auto_free(PaintFlashLayer.new())
	TroopHitFx.play(l, _enemy(true, el), false)
	assert_int(l.live_count()).is_equal(0)
	var l2: PaintFlashLayer = auto_free(PaintFlashLayer.new())
	TroopHitFx.play(l2, _enemy(false, el), false)
	assert_int(l2.live_count()).is_equal(0)
	for elite in [true, false]:
		var e := _enemy(elite, el)
		e.attack.data.damage = 0
		var l3: PaintFlashLayer = auto_free(PaintFlashLayer.new())
		TroopHitFx.play(l3, e)
		assert_int(l3.live_count()).is_equal(0)


## 총구·손끝 번쩍은 쏜 것이지 맞은 것이 아니라 그대로.
func test_muzzle_does_not_need_a_hit() -> void:
	var e := _enemy(false, null)
	e.attack.data.kind = K.SHOOT
	e.attack.data.shot_look = ShotLookData.new()
	var l: PaintFlashLayer = auto_free(PaintFlashLayer.new())
	TroopHitFx.play(l, e, false)
	assert_int(l.live_count()).is_equal(3)


## 실제 '먹비 장막': 피해가 없고 제 그림(장막)이 있다.
func test_ink_rain_curtain_is_no_hit() -> void:
	var found := false
	for a: EnemyAttackData in _curtains():
		found = true
		assert_int(a.damage).is_equal(0)
		assert_float(a.curtain_radius).is_greater(0.0)
	assert_bool(found).is_true()


func _curtains() -> Array:
	var d := load("res://data/enemies/mk_frog.tres") as EnemyData
	return d.patterns.filter(func(a: EnemyAttackData) -> bool: return a.curtain_px > 0.0)
