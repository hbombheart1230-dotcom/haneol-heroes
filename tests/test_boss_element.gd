extends GdUnitTestSuite
## 대장 원소 (12-20 와키 바람): 스위치 '대장 원소' 지금(기본)/새로, 부채꼴 획은 판정 호 안에서 그어지고(사임당 틀) 등급만큼 획·가루가 는다.


func after_test() -> void:
	VfxRng.reset()


func _wind() -> BossElementSet:
	return load("res://data/vfx/element/waki_wind.tres") as BossElementSet


func _kind(k: int) -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = k
	return d


func test_switch_default_now() -> void:
	var t := load("res://data/feel/test_toggles.tres") as TestTogglesData
	var found := false
	for it in t.items:
		if String(it.get("id", "")) == "boss_element":
			found = true
			assert_int(int(it["default"])).is_equal(0)
			assert_array(it["values"]).is_equal([false, true])
	assert_bool(found).is_false()  # 12-22 사용자: '대장 원소' 스위치 없앰 (늘 새로)
	assert_bool(ResourceLoader.exists("res://data/vfx/element/boss_element_switch.tres")).is_false()


## 12-22 부채 칼바람 (사용자 승인 23, 12-20 '부채꼴은 지금 그림만'을 갈음): 부채꼴도 바람 한 획 (test_waki_fan_wind).
func test_waki_set_wind_strokes() -> void:
	var fx := load("res://data/vfx/enemy/waki_fx.tres") as EnemyFxSet
	assert_object(fx.element).is_not_null()
	assert_str(String(fx.element.element)).is_equal("wind")
	assert_object(fx.element.strike_for(EnemyAttackData.Kind.CONE)).is_not_null()
	assert_object(fx.element.strike_for(EnemyAttackData.Kind.SHOCKWAVE)).is_not_null()
	assert_object(fx.element.strike_for(EnemyAttackData.Kind.SLAM)).is_not_null()  # 군기 꽂기: 깃발 그림 + 바람
	assert_object(fx.element.strike_for(EnemyAttackData.Kind.PULL)).is_not_null()  # 갈고리 당기기: 갈고리 그림 + 바람
	assert_object(fx.element.gather).is_not_null()
	assert_bool(BossElementFx.replaces_art(_kind(EnemyAttackData.Kind.CONE))).is_true()
	assert_bool(BossElementFx.replaces_art(_kind(EnemyAttackData.Kind.PULL))).is_false()
	assert_bool(BossElementFx.replaces_art(_kind(EnemyAttackData.Kind.SLAM))).is_false()


## 사임당 틀 값: 0.24초 그어짐, 그어짐 곡선 1-(1-k)².
func test_saimdang_timing() -> void:
	var c := _wind().ring
	assert_float(c.draw_on).is_equal_approx(0.24, 0.001)
	assert_float(StrokeReveal.progress(0.12, c.draw_on)).is_equal_approx(0.75, 0.001)


## 등급: 보통(3) < 어려움·지옥(4) — 획 수·가루 수로만.
func test_tier_adds_strokes_and_dust() -> void:
	var c := _wind().ring
	assert_int(c.strokes(4)).is_greater(c.strokes(3))
	assert_int(c.dust(4)).is_greater(c.dust(3))


## 획은 부채 반지름 안 (판정 밖 영웅을 덮지 않게): 길 위 모든 점이 반지름 × 1.1 안, 반각 × sweep_k 안.
func test_cone_stroke_stays_in_fan() -> void:
	var c := _wind().ring.duplicate() as ElementStrokeData  # 부채꼴 틀은 다른 대장도 쓴다: 와키 획 값으로 시험
	var parent := Node2D.new()
	add_child(parent)
	var strokes := ElementStrokeFx.cone(parent, c, Vector2.ZERO, Vector2.DOWN, 190.0, 100.0, 1.0, 4)
	assert_int(strokes.size()).is_equal(c.strokes(4) + FxWeightData.data().again(4))  # 4단계는 한 획 더 (33)
	for k in strokes.size():  # 바람 줄(뒤따르는 획)은 앞질러 나가니 각은 본 획만
		var s := strokes[k]
		for i in 11:
			var p := s.point(i / 10.0)
			assert_float(p.length()).is_less_equal(190.0 * (1.07 + c.echo_flare))  # 바람 줄은 바깥으로 벌어짐 (echo_flare)
			if k == 0:
				assert_float(absf(p.angle_to(Vector2.DOWN))).is_less_equal(deg_to_rad(50.0) * c.sweep_k + 0.01)
	parent.free()


## 번갈아 쓸림 (3연 베기).
func test_side_alternates() -> void:
	var n := Node.new()
	var a := BossElementFx.next_side(n)
	var b := BossElementFx.next_side(n)
	assert_float(a).is_equal(-b)
	n.free()


## 원소 없는 우두머리는 예전 그림 그대로: 원소 획·붓 칠함·그림 갈아 끼움 모두 없음 (12-22 스위치 없앰).
func test_no_element_draws_nothing() -> void:
	var fx := EnemyFxSet.new()
	assert_bool(BossElementFx.on(fx)).is_false()
	assert_bool(BossBrush.on(fx)).is_false()
	assert_bool(BossElementFx.strike(null, EnemyAttackData.new(), fx, Vector2.ZERO, 3, 1.0)).is_false()
	var v := SkillVfxData.new()
	v.decal = load("res://assets/vfx/scorch.png") as Texture2D
	assert_object(BossElementFx.swap_any(fx, v)).is_same(v)
	assert_object(BossBrush.adopt(v, fx)).is_same(v)
	assert_bool(StrokeReveal.owns(v)).is_false()


## 칼바람 쓸기 (둘레): 갈래가 고루 나뉘고 판정 고리(안 140 ~ 밖 380) 안에서 나선.
func test_ring_blades_spiral_in_ring() -> void:
	var c := _wind().ring
	assert_object(c).is_not_null()
	var parent := Node2D.new()
	add_child(parent)
	var blades := ElementStrokeFx.ring(parent, c, Vector2.ZERO, Vector2.DOWN, 380.0, 140.0, 3)
	assert_int(blades.size()).is_equal(c.strokes(3))
	for b in blades:
		assert_float(b.point(0.0).length()).is_less(b.point(1.0).length())  # 안에서 밖으로
		for i in 11:
			assert_float(b.point(i / 10.0).length()).is_between(130.0, 390.0)
	parent.free()


## 12-20 사용자: 와키 판 바닥 자국 = 회청빛 바람 먼지 (불씨 자국은 시마즈 불), 지금이면 그대로.
func test_mark_wind_dust_only_when_on() -> void:
	var fx := load("res://data/vfx/enemy/waki_fx.tres") as EnemyFxSet
	var fr := fx.frame
	var now := fr.mark_vfx(fx) if fr else null
	var new := BossElementFx.mark(fx, fr)
	if now == null:
		assert_object(new).is_null()
		return
	assert_object(now.ground_art).is_equal(fx.mark_art)
	assert_object(new.ground_art).is_equal(fx.element.mark_art)
	assert_float(new.ground_time).is_equal(now.ground_time)


## 갈고리 당기기: 꼬인 줄은 판정 띠(길이 480, 폭 70) 안 — 몸에서 끝으로, 옆으로는 띠 반폭 안.
func test_twist_stays_in_band() -> void:
	var c := _wind().pull
	var parent := Node2D.new()
	add_child(parent)
	var lines := ElementStrokePaths.twist(parent, c, Vector2.ZERO, Vector2.RIGHT, 480.0, 70.0, 4)
	assert_int(lines.size()).is_equal(c.strokes(4) + FxWeightData.data().again(4))
	for l in lines:
		for i in 11:
			var p := l.point(i / 10.0)
			assert_float(p.x).is_between(-0.1, 480.1)
			assert_float(absf(p.y)).is_less_equal(35.0)
	parent.free()


## 예고 기운: 바람 줄은 밖에서 몸으로 모인다.
func test_gather_flows_inward() -> void:
	var c := _wind().gather
	var parent := Node2D.new()
	add_child(parent)
	var lines := ElementStrokeFx.ring(parent, c, Vector2.ZERO, Vector2.DOWN, 190.0, 45.0, 3)
	for l in lines:
		assert_float(l.point(0.0).length()).is_greater(l.point(1.0).length())
	parent.free()


## 12-21 slam_art: 내려찍기 원소 그림은 slam_art (없으면 null = 획만), 부채꼴은 cone_art, 둘레는 ring_art. 내려찍기는 지금 그림을 갈지 않는다.
func test_slam_art_picked_for_slam_only() -> void:
	var set := BossElementSet.new()
	set.slam_art = SkillVfxData.new()
	set.cone_art = SkillVfxData.new()
	var fx := EnemyFxSet.new()
	fx.element = set
	assert_object(BossElementFx.art(fx, _kind(EnemyAttackData.Kind.SLAM))).is_same(set.slam_art)
	assert_object(BossElementFx.art(fx, _kind(EnemyAttackData.Kind.CONE))).is_same(set.cone_art)
	assert_object(BossElementFx.art(fx, _kind(EnemyAttackData.Kind.PULL))).is_null()
	assert_bool(BossElementFx.replaces_art(_kind(EnemyAttackData.Kind.SLAM))).is_false()
	set.slam_art = null
	assert_object(BossElementFx.art(fx, _kind(EnemyAttackData.Kind.SLAM))).is_null()


## 12-21: decal_layers·ink_shadow는 세트가 art_layers를 켰을 때만 본 값으로 — 끄면 원래 값 그대로 (기존 세트 영향 없음).
func test_swap_layers_only_when_asked() -> void:
	var old_art := SkillVfxData.new()
	old_art.decal = PlaceholderTexture2D.new()
	old_art.decal_layers = 0
	old_art.ink_shadow = Color(0, 0, 0, 0.6)
	old_art.piece_count = 6
	var to := SkillVfxData.new()
	to.decal = PlaceholderTexture2D.new()
	var set_a := BossElementSet.new()
	set_a.art_swap = {old_art.decal: to}
	var a := set_a.swap_art(old_art)
	assert_int(a.decal_layers).is_equal(0)
	assert_float(a.ink_shadow.a).is_equal_approx(0.6, 0.001)
	var set_b := BossElementSet.new()
	set_b.art_swap = {old_art.decal: to}
	set_b.art_layers = true
	var b := set_b.swap_art(old_art)
	assert_int(b.decal_layers).is_equal(1)
	assert_float(b.ink_shadow.a).is_equal_approx(0.0, 0.001)
	assert_int(b.piece_count).is_equal(0)
	assert_int(a.piece_count).is_equal(6)
	assert_int(old_art.decal_layers).is_equal(0)


## 12-22 late: 비면 아무것도 안 하고, 반지름 0·그 밖 모양(THRUST)도 안 함 (바닥 층이 없는 시험 장면에서도 터지지 않음).
func test_late_does_nothing_without_data_or_radius() -> void:
	var fx := EnemyFxSet.new()
	fx.element = BossElementSet.new()
	var d := _kind(EnemyAttackData.Kind.SLAM)
	d.radius = 100.0
	BossLateMark.lay(fx, d, Vector2.ZERO, Vector2(50, 0), Vector2.RIGHT)  # late 비어 있음
	fx.element.late = VfxStackData.new()
	BossLateMark.lay(fx, _kind(EnemyAttackData.Kind.THRUST), Vector2.ZERO, Vector2.ZERO, Vector2.RIGHT)
	d.radius = 0.0
	BossLateMark.lay(fx, d, Vector2.ZERO, Vector2.ZERO, Vector2.RIGHT)
	assert_float(fx.element.late_k).is_equal(1.0)


## 12-22 late_moves·온 둘레: 고른 기술만, 360° 부채꼴은 몸 자리 (그 밖 부채꼴은 부채 가운데 그대로).
func test_late_pos_moves_and_full_circle() -> void:
	var set := BossElementSet.new()
	var d := _kind(EnemyAttackData.Kind.CONE)
	d.radius = 200.0
	d.angle_degrees = 120.0
	d.move_name = "낫 2연 베기"
	var fan: Variant = BossLateMark.spot(set, d, Vector2.ZERO, Vector2.ZERO, Vector2.RIGHT)
	assert_float((fan as Vector2).x).is_equal_approx(200.0 * EnemyAttackFx.FAN_CENTER_K, 0.01)
	set.late_moves = PackedStringArray(["대숲 낫질"])
	assert_object(BossLateMark.spot(set, d, Vector2.ZERO, Vector2.ZERO, Vector2.RIGHT)).is_null()
	d.move_name = "대숲 낫질"
	d.angle_degrees = 360.0
	assert_vector(BossLateMark.spot(set, d, Vector2(5, 7), Vector2.ZERO, Vector2.RIGHT)).is_equal(Vector2(5, 7))


## 12-22 당기기 띠 late: 고른 당기기만, 띠를 따라 띠 폭 간격, 띠 안에.
func test_late_band_points() -> void:
	var set := BossElementSet.new()
	var d := _kind(EnemyAttackData.Kind.PULL)
	d.length = 480.0
	d.width = 90.0
	d.move_name = "갈고리 당기기"
	var pts := BossLateMark.band_points(set, d, Vector2.ZERO, Vector2.RIGHT)
	assert_int(pts.size()).is_equal(5)
	for p in pts:
		assert_float(p.y).is_equal_approx(0.0, 0.01)
		assert_bool(p.x > 0.0 and p.x < 480.0).is_true()
	set.late_moves = PackedStringArray(["군기 꽂기"])
	assert_int(BossLateMark.band_points(set, d, Vector2.ZERO, Vector2.RIGHT).size()).is_equal(0)
	set.late_moves = PackedStringArray(["갈고리 당기기"])
	assert_int(BossLateMark.band_points(set, d, Vector2.ZERO, Vector2.RIGHT).size()).is_equal(5)
	d.kind = EnemyAttackData.Kind.SLAM
	assert_int(BossLateMark.band_points(set, d, Vector2.ZERO, Vector2.RIGHT).size()).is_equal(0)


## 12-22 갈고리 영웅 둘레 비움: clear_r 안은 clear_k, 1.5배 밖은 그대로, 끄면(0) 늘 1.
func test_twist_clears_around_hero() -> void:
	var fx := ElementStrokeFx.new()
	fx.data = ElementStrokeData.new()
	fx.data.clear_r = 40.0
	fx.data.clear_k = 0.25
	assert_float(fx.clear_mul(Vector2(10, 0), Vector2.ZERO)).is_equal_approx(0.25, 0.001)
	assert_float(fx.clear_mul(Vector2(100, 0), Vector2.ZERO)).is_equal_approx(1.0, 0.001)
	assert_float(fx.clear_mul(Vector2(10, 0), Vector2.INF)).is_equal_approx(1.0, 0.001)
	fx.data.clear_r = 0.0
	assert_float(fx.clear_mul(Vector2(10, 0), Vector2.ZERO)).is_equal_approx(1.0, 0.001)
	fx.free()
	var w := load("res://data/vfx/element/waki_wind.tres") as BossElementSet
	assert_float(w.pull.clear_r).is_greater(0.0)
