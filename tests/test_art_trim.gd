extends GdUnitTestSuite
## 지금 그림 손질 (12-23, ArtTrim): 갈다합 도끼 — 판정 밖 옅게, 같은 그림 한 장, 영웅 뒤, 남는 뭉치 없음. 판정·시간은 그대로.


func _fx() -> EnemyFxSet:
	return load("res://data/vfx/enemy/galdahap_fx.tres") as EnemyFxSet


func _move(kind: EnemyAttackData.Kind, name: String, r: float = 220.0) -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = kind
	d.move_name = name
	d.radius = r
	d.angle_degrees = 110.0
	return d


func test_only_listed_moves_are_trimmed() -> void:
	var t := ArtTrim.trims(_fx(), _move(EnemyAttackData.Kind.CONE, "도끼 휘두르기"))
	assert_object(t).is_not_null()
	assert_float(t.outside).is_equal_approx(0.35, 0.001)
	assert_object(ArtTrim.trims(_fx(), _move(EnemyAttackData.Kind.SLAM, "사냥 고리"))).is_null()
	assert_object(ArtTrim.trims(load("res://data/vfx/enemy/tsushima_fx.tres") as EnemyFxSet, _move(EnemyAttackData.Kind.CONE, "도끼 휘두르기"))).is_null()


func test_area_is_the_hit_area() -> void:
	var a := ArtTrim.area(_move(EnemyAttackData.Kind.CONE, "x"), Vector2(10, 20), Vector2(99, 99), Vector2.DOWN)
	assert_vector(a["at"]).is_equal(Vector2(10, 20))
	assert_float(a["r"]).is_equal(220.0)
	assert_float(rad_to_deg(a["half"])).is_equal_approx(55.0, 0.01)
	assert_vector(ArtTrim.area(_move(EnemyAttackData.Kind.SLAM, "x"), Vector2.ZERO, Vector2(99, 99), Vector2.DOWN)["at"]).is_equal(Vector2(99, 99))
	assert_float(ArtTrim.area(_move(EnemyAttackData.Kind.PULL, "x"), Vector2.ZERO, Vector2.ZERO, Vector2.DOWN)["r"]).is_equal(0.0)


func _feedback() -> Feedback:
	var fb := auto_free(Feedback.new()) as Feedback
	fb.fx = auto_free(FxLayer.new())
	add_child(fb.fx)
	add_child(fb)
	return fb


func _picture() -> SkillVfxData:
	var v := SkillVfxData.new()
	v.decal = load("res://assets/vfx/enemy/galdahap_hero/swing.png")
	v.decal_time = 0.85
	v.gold_ring = false
	return v


## r 반지름의 도끼 한 번. 그린 층을 돌려준다.
func _swing(base: VfxDecals, r: float, draw: bool = true) -> VfxDecals:
	var atk := EnemyAttack.new(_move(EnemyAttackData.Kind.CONE, "도끼 휘두르기", r))
	atk.aim_dir = Vector2.RIGHT
	var got: Array = []
	ArtTrim.wrap(_fx(), atk.data, Vector2(5, 6), atk, func() -> void:
		var dec := ArtTrim.layer_or(base)
		got.append(dec)
		if draw:
			dec.burst(_picture(), Vector2.ZERO, Vector2.RIGHT, 0, r))
	return got[0]


func _radius(dec: VfxDecals) -> float:
	var r := -1.0
	for m in ArtTrim.materials(dec):
		var a: Vector4 = m.get_shader_parameter("area")
		if r >= 0.0:
			assert_float(a.z).is_equal(r)  # 한 층의 재질은 모두 같은 판정
		r = a.z
	return r


## 감싼 동안만 제 층에 그리고, 끝나면 늘 쓰던 층으로. 다른 그림의 재질은 건드리지 않는다. 재질은 첫 그리기 전에 이미 다 있다.
func test_draws_on_its_own_layer_only_while_wrapped() -> void:
	var was := Feedback.instance
	var fb := _feedback()
	var base := VfxDecals.new(fb.feel)
	var a := _swing(base, 220.0, false)
	assert_bool(ArtTrim.on()).is_false()
	assert_object(ArtTrim.layer_or(base)).is_same(base)
	assert_object(a).is_not_same(base)
	assert_int(a.z_index).is_equal(fb.feel.skill_art_z)
	var before := ArtTrim.materials(a)
	assert_int(before.size()).is_greater(2)
	assert_float(_radius(a)).is_equal(220.0)
	_swing(base, 220.0)
	assert_array(ArtTrim.materials(a)).contains_exactly(before)  # 그린 뒤에 늦게 생기는 재질 없음
	for m in ArtTrim.materials(base):
		assert_that(m.get_shader_parameter("area_on")).is_null()
	base.free()
	Feedback.instance = was


## 그림이 떠 있는 층은 다른 타가 못 쓴다 (연달아 넷까지). 비면 다시 쓰고, 판정은 그때 새로 적힌다.
func test_live_pictures_keep_their_own_area() -> void:
	var was := Feedback.instance
	var fb := _feedback()
	var base := VfxDecals.new(fb.feel)
	var used: Array[VfxDecals] = []
	for i in ArtTrim.LAYERS:
		var d := _swing(base, 200.0 + i * 10.0)
		assert_bool(used.has(d)).is_false()
		used.append(d)
	for i in used.size():
		assert_float(_radius(used[i])).is_equal(200.0 + i * 10.0)  # 앞 타의 판정이 그대로
	assert_object(_swing(base, 300.0)).is_same(used[0])  # 넷이 다 차면 가장 먼저 쓴 층
	used[2].step(5.0)  # 그림이 다 사라짐
	assert_bool(ArtTrim.idle(used[2])).is_true()
	assert_object(_swing(base, 310.0)).is_same(used[2])
	assert_float(_radius(used[2])).is_equal(310.0)
	assert_float(_radius(used[1])).is_equal(210.0)
	base.free()
	Feedback.instance = was


func test_one_picture_no_lump_behind_the_hero() -> void:
	var s := _fx().element
	assert_int(s.cone_art.piece_count).is_equal(0)
	assert_int(s.cone_art.stack.layers.size()).is_equal(0)
	assert_bool(s.cone.under_bodies).is_true()
	for n in s.cone.dust_by_tier:
		assert_int(n).is_equal(0)  # 눈 덩이가 영웅 위(z 5)에 떴다
	assert_bool(s.mark_cone).is_false()
	assert_bool(s.late_moves.has("도끼 휘두르기")).is_false()


## 내려찍기 (12-23): 원을 채우는 터짐 한 벌이 판정 끝까지, 1초 안에. 이어 치기까지 같은 손질, 획·남는 자국 없음. 사냥 고리는 그대로.
func test_axe_slam_fills_the_circle_and_clears() -> void:
	var fx := _fx()
	var s := fx.element
	var n := 0
	var todo: Array = (load("res://data/enemies/jurchen_chieftain.tres") as EnemyData).patterns.duplicate()
	while not todo.is_empty():
		var a: EnemyAttackData = todo.pop_back()
		if a.follow_up:
			todo.append(a.follow_up)
		if a.move_name != "도끼 내려찍기" and a.resource_name != "slam_follow":
			continue
		n += 1
		assert_object(ArtTrim.trims(fx, a)).is_not_null()
		assert_object(BossLateMark.stack(s, a)).is_null()
		assert_bool(s.no_stroke.has(BossElementFx.move_id(a)) and BossElementFx.no_mark(fx, a)).is_true()
		var v := EnemyAttackFx.pick(a, fx, EnemyFxSet.Slot.IMPACT)
		assert_str(v.resource_name).is_equal("galdahap slam burst")
		assert_float(v.fitted_size(a.radius * fx.boost()) * 0.5 * 0.92 / a.radius).is_between(1.0, 1.3)  # 판정을 다 채우고, 튀는 끝만 밖으로 (옅게)
		assert_bool(v.at_once and v.stack.layers[0].at_once).is_true()
		BossBrush.adopt(v, fx)
		assert_bool(StrokeReveal.owns(v) or StrokeReveal.owns(v.stack.layers[0])).is_false()  # 첫 칸에 온전히
		assert_float(maxf(v.decal_time, v.stack.layers[0].decal_time)).is_less(1.0)
	assert_int(n).is_greater(0)
	assert_object(BossLateMark.stack(s, _move(EnemyAttackData.Kind.SLAM, "사냥 고리"))).is_same(s.late)


## 부채꼴은 이름이 없어도 (이어 치기·어려움 뽑기) 손질한다. 네 대장 모두.
func test_unnamed_cones_are_trimmed_too() -> void:
	for b: String in ["galdahap", "murongxi", "oshiwake", "limanju"]:
		var fx := load("res://data/vfx/enemy/%s_fx.tres" % b) as EnemyFxSet
		assert_object(ArtTrim.trims(fx, _move(EnemyAttackData.Kind.CONE, ""))).override_failure_message(b).is_not_null()
		assert_object(ArtTrim.trims(fx, _move(EnemyAttackData.Kind.SLAM, ""))).override_failure_message(b).is_null()


## 이만주 칼 베기: 얼음 칼날 한 장이 겨눈 쪽으로 (정반대로 그려지던 것), 획 없음.
func test_limanju_blade_faces_the_hero() -> void:
	var fx := load("res://data/vfx/enemy/limanju_fx.tres") as EnemyFxSet
	var d := _move(EnemyAttackData.Kind.CONE, "칼 베기", 230.0)
	var v := EnemyAttackFx.pick(d, fx, EnemyFxSet.Slot.STRIKE)
	assert_float(v.decal_angle_deg).is_equal(180.0)
	assert_str(v.decal.resource_path).contains("cut_ice")
	assert_int(v.piece_count + v.stack.layers.size()).is_equal(0)
	assert_bool(ArtTrim.strokeless(fx.element, d)).is_true()


## 밀어내기: 같은 그림이 공격 자리를 가운데로 커지며 밀려 나가 흩어진다. 다음 타가 쓰면 제자리로. 한 번 치는 동안은 한 층.
func test_push_moves_the_layer_outward() -> void:
	var was := Feedback.instance
	_feedback()
	var fx := load("res://data/vfx/enemy/oshiwake_fx.tres") as EnemyFxSet
	var m: ArtMotionData = fx.element.trim.motions["read_push"]
	var at := Vector2(100, 50)
	var d := _move(EnemyAttackData.Kind.CONE, "", 230.0)
	d.resource_name = "read_push"
	var atk := EnemyAttack.new(d)
	atk.aim_dir = Vector2.RIGHT
	var got: Array = []
	for i in 3:
		ArtTrim.wrap(fx, d, at, atk, func() -> void:
			assert_bool(ArtTrim.pushing()).is_true()
			got.append(ArtTrim.layer_or(null)))
	assert_bool(ArtTrim.pushing()).is_false()
	assert_object(got[0]).is_same(got[2])
	var dec := got[0] as VfxDecals
	assert_float(dec.scale.x).is_equal_approx(m.from, 0.001)
	assert_vector(dec.transform * at).is_equal_approx(at, Vector2(0.01, 0.01))  # 몸 자리는 그대로
	var tw: Tween = dec.get_meta(ArtTrim.TWEEN)
	var last := 0.0
	for i in 14:
		tw.custom_step(0.05)
		var x := (dec.transform * Vector2(300, 50)).x
		assert_float(x).is_greater_equal(last)  # 늘 바깥으로
		last = x
	assert_float(dec.scale.x).is_greater(1.1)
	var cut := EnemyAttack.new(_move(EnemyAttackData.Kind.CONE, "칼 베기", 230.0))
	cut.aim_dir = Vector2.RIGHT
	ArtTrim.wrap(fx, cut.data, at, cut, func() -> void: assert_bool(ArtTrim.pushing()).is_false())
	assert_float(dec.scale.x).is_equal(1.0)
	Feedback.instance = was


## 내려찍기: 큰 도끼는 맞는 틀에 이미 105% (36 낙뢰식), 이어 치기는 75%로 나와 0.1초에 105%. 그 뒤 쉬지 않고 바깥으로, 떴다 떨어진다.
func test_slam_opens_fast_then_flies() -> void:
	var t := _fx().element.trim
	for n: String in ["도끼 내려찍기", "slam_follow"]:
		var m: ArtMotionData = t.motions[n]
		var snap := n == "도끼 내려찍기"
		assert_float(m.scale_at(0.0)).is_equal_approx(1.05 if snap else 0.75, 0.001)
		assert_float(m.scale_at(0.1)).is_equal_approx(1.05, 0.001)
		var last := 0.0
		for i in 12:
			var k := m.scale_at(i * 0.05)
			if snap and i <= 2:
				assert_float(k).is_equal_approx(1.05, 0.001)
			else:
				assert_float(k).is_greater(last)
			last = k
		assert_float(m.lift_at(0.1)).is_equal_approx(0.0, 0.01)
		assert_float(m.lift_at(0.1 + m.fly * 0.5)).is_equal_approx(m.lift, 0.01)
		assert_float(m.lift_at(0.1 + m.fly)).is_equal_approx(0.0, 0.01)


## 묵포공 꼬리 휘두르기: 온 둘레가 맞으니 그림도 몸 가운데에서 판정 원까지 한 바퀴 (앞쪽 발톱만 나오던 것). 할퀴기는 그대로.
func test_mukpo_tail_shows_the_whole_circle() -> void:
	var fx := load("res://data/vfx/enemy/mukpo_fx.tres") as EnemyFxSet
	var tail: EnemyAttackData = null
	for a: EnemyAttackData in load("res://data/enemies/draw/mukpo_pool.tres").skills:
		if a.resource_name == "tail_swipe":
			tail = a
	assert_float(tail.angle_degrees).is_equal(360.0)
	var v := EnemyAttackFx.pick(tail, fx, EnemyFxSet.Slot.STRIKE)
	assert_str(v.resource_name).is_equal("mukpo tail")
	assert_bool(v.at_body).is_true()
	assert_float(v.fitted_size(tail.radius) * 0.5 * 0.95).is_equal_approx(tail.radius, 1.0)  # 그림 끝 = 판정 끝
	assert_object(ArtTrim.trims(fx, tail)).is_not_null()
	assert_object(ArtTrim.trims(fx, _move(EnemyAttackData.Kind.CONE, "앞발 할퀴기"))).is_null()


## 온 둘레(360°)가 맞는 부채꼴 기술은 그림도 몸 가운데의 둥근 그림 (한쪽으로 74px 밀리거나 앞쪽 초승달만 나와 뒤가 안전해 보이던 것, 12-23).
## 새 기술도 걸리게 자료를 모두 훑는다. 갈로한 = 몸 둘레를 도는 획, 모용희 = 판정 원 회오리(late_cone)라 뺀다.
func test_full_circle_cones_draw_on_the_body() -> void:
	var skip := ["boss_general", "galohan_pool", "yodong_murongxi", "murongxi_four_pool"]
	var seen := 0
	for path in _files("res://data/enemies"):
		if skip.has(path.get_file().get_basename()) or not FileAccess.get_file_as_string(path).contains("angle_degrees = 360"):
			continue
		var todo: Array = [load(path)]
		var done := {}
		while not todo.is_empty():
			var r: Resource = todo.pop_back()
			if r == null or done.has(r):
				continue
			done[r] = true
			var a := r as EnemyAttackData
			if a and a.kind == EnemyAttackData.Kind.CONE and a.angle_degrees >= 360.0:
				seen += 1
				var v := EnemyAttackFx.pick(a, null, EnemyFxSet.Slot.STRIKE)
				assert_object(v).override_failure_message(path).is_not_null()
				if v:
					assert_bool(v.at_body and v.fit_exact and v.fit_uncapped).override_failure_message(path).is_true()
			for p in r.get_property_list():
				if not (int(p["usage"]) & PROPERTY_USAGE_STORAGE):
					continue
				var x: Variant = r.get(p["name"])
				for y: Variant in (x if x is Array else [x]):
					if y is EnemyAttackData or y is EnemyTraitData or y is BossPhaseData:
						todo.append(y)
	assert_int(seen).is_greater(10)


func _files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.trim_suffix(".remap").ends_with(".tres"):
			out.append(dir.path_join(f.trim_suffix(".remap")))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(d)))
	return out
