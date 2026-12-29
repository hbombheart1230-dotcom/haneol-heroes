extends GdUnitTestSuite
## 무대 원소 (12-21): 원소 없는 정예·중장 벌(stage_element 켬)은 이 판 StageTheme.element를 빌린다. 스위치 '지금'이면 예전 그대로.


func after_test() -> void:
	EnemyFxSet.stage_now = null


func _el(name: StringName) -> BossElementSet:
	var el := BossElementSet.new()
	el.element = name
	return el


func test_borrow_only_when_flagged() -> void:
	EnemyFxSet.stage_now = _el(&"moss")
	var plain := EnemyFxSet.new()
	assert_object(plain.element_set()).is_null()
	var elite := EnemyFxSet.new()
	elite.stage_element = true
	assert_object(elite.element_set()).is_same(EnemyFxSet.stage_now)


func test_own_element_wins() -> void:
	EnemyFxSet.stage_now = _el(&"moss")
	var fx := EnemyFxSet.new()
	fx.stage_element = true
	fx.element = _el(&"wind")
	assert_object(fx.element_set()).is_same(fx.element)


func test_no_stage_element_is_none() -> void:
	var fx := EnemyFxSet.new()
	fx.stage_element = true
	assert_object(fx.element_set()).is_null()
	assert_bool(BossElementFx.on(fx)).is_false()
	assert_bool(BossBrush.on(fx)).is_false()


func test_stage_element_on() -> void:
	EnemyFxSet.stage_now = _el(&"moss")
	var fx := EnemyFxSet.new()
	fx.stage_element = true
	assert_bool(BossElementFx.on(fx)).is_true()
	assert_bool(BossBrush.on(fx)).is_true()


func test_stage_apply_sets_and_clears() -> void:
	EnemyFxSet.stage_now = _el(&"moss")
	StageApply.stage(null, null)  # 무대 없음 → 되돌림
	assert_object(EnemyFxSet.stage_now).is_null()


func test_stage_field_exists_and_empty_by_default() -> void:
	var st := StageTheme.new()
	assert_object(st.element).is_null()
	for p in ["res://data/stages/chochungdo.tres", "res://data/stages/chochungdo2_garden.tres", "res://data/stages/mukpodo_garden.tres"]:
		if ResourceLoader.exists(p):
			assert_bool(load(p) is StageTheme).is_true()


## 공용 기술 그림 원소 색 (12-22, BossElementSet.move_ramp·move_time): 비운 값 = 지금 동작 (군대 색·시간 그대로),
## 넣으면 빌리는 정예·중장만 원소 띠·시간 배율, 제 원소가 있는 대장 벌·무대 원소 없음은 그대로.
func test_move_ramp_default_is_now() -> void:
	var mid := load("res://data/vfx/enemy/garden_mid_fx.tres") as EnemyFxSet
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.CONE
	d.move_tag = &"칼2"
	var base := MoveVfxTable.data().vfx(d.move_tag)
	var el := BossElementSet.new()
	EnemyFxSet.stage_now = el
	EnemyAttackFx._tinted.clear()
	var v := EnemyAttackFx.move_pick(d, mid, EnemyFxSet.Slot.STRIKE)
	assert_object(v.ramp).is_same(mid.move_ramp)  # 비운 값: 군대 색 그대로
	assert_float(v.decal_time).is_equal(base.decal_time)
	el.move_ramp = load("res://data/vfx/ramp/element_moss.tres") as VfxRamp
	el.move_time = {&"칼2": 0.5}
	EnemyAttackFx._tinted.clear()
	v = EnemyAttackFx.move_pick(d, mid, EnemyFxSet.Slot.STRIKE)
	assert_object(v.ramp).is_same(el.move_ramp)
	var fr := BossFxFrame.tier_frame(2)
	var st := EnemyAttackFx.framed(v, mid, 2, fr)
	var tm := BorrowedMoveLook.timed(mid, d, st)
	assert_float(tm.decal_time).is_equal_approx(st.decal_time * 0.5, 0.0001)  # 틀이 세운 시간에 배율
	if st.stack:
		assert_float(tm.stack.delays[0]).is_equal_approx(st.stack.delays[0] * 0.5, 0.0001)
	var other := EnemyAttackData.new()
	other.move_tag = &"칼1"
	assert_object(BorrowedMoveLook.timed(mid, other, st)).is_same(st)  # 없는 번호 = 그대로
	var own := mid.duplicate() as EnemyFxSet  # 제 원소가 있는 벌(대장)은 빌리기 아님
	own.element = el
	assert_object(BorrowedMoveLook.move_ramp(own)).is_same(mid.move_ramp)
	EnemyFxSet.stage_now = null  # 무대 원소 없음 = 군대 색 그대로 (12-22 스위치 없앰)
	EnemyAttackFx._tinted.clear()
	assert_object(EnemyAttackFx.move_pick(d, mid, EnemyFxSet.Slot.STRIKE).ramp).is_same(mid.move_ramp)
	EnemyAttackFx._tinted.clear()


## 대장이 있는 전장은 모두 무대 원소가 있고 그 전장 대장의 원소와 같은 이름 (12-27: 한산도·명량이 빠져 정예·중장이 옛 그림이었다).
func test_every_boss_stage_has_its_boss_element() -> void:
	var seen := PackedStringArray()
	for f in ResourceLoader.list_directory("res://data/stages/"):
		var st := load("res://data/stages/" + f) as StageTheme if f.ends_with(".tres") else null
		if st == null or st.boss == null:
			continue
		seen.append(f)
		assert_object(st.element).override_failure_message(f + " 무대 원소 없음").is_not_null()
		assert_object(st.boss.attack_fx).override_failure_message(f + " 대장 벌 없음").is_not_null()
		if st.element == null or st.boss.attack_fx == null:
			continue
		var own := st.boss.attack_fx.element
		assert_object(own).override_failure_message(f + " 대장 원소 없음").is_not_null()
		if own:
			assert_str(String(own.element)).is_not_empty()
			assert_str(String(st.element.element)).override_failure_message(f).is_equal(String(own.element))
		assert_object(st.element.move_ramp).override_failure_message(f + " 색 띠 없음").is_not_null()  # 띠가 없으면 공용 기술 그림이 군대 색으로 남는다
	assert_int(seen.size()).override_failure_message("대장 전장 %s" % seen).is_equal(12)


## 찌르기·돌진 끝 터짐, 번호 없는 기술의 군대 그림도 원소 띠 (12-27). 켠 원소만, 예고 꾸밈과 기술 제 그림은 그대로.
func test_rest_of_army_art_takes_the_element_ramp() -> void:
	var fx := load("res://data/vfx/enemy/waegun_mid_fx.tres") as EnemyFxSet
	for id: String in ["hansan_1592", "myeongnyang_1597", "noryang_1598", "silla_relief_400", "tsushima_1419",
			"manchuria_395", "yodong_402", "four_garrisons_1443", "gyeongbokgung_1433", "chochungdo", "chochungdo2_garden", "mukpodo_garden"]:
		var el := (load("res://data/stages/%s.tres" % id) as StageTheme).element
		assert_bool(el.snug).override_failure_message(id).is_true()
		assert_bool(el.tint_rest).override_failure_message(id).is_true()
		EnemyFxSet.stage_now = el
		for k: int in [EnemyAttackData.Kind.THRUST, EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.SLAM]:
			var d := EnemyAttackData.new()
			d.kind = k
			d.move_tag = &"" if k == EnemyAttackData.Kind.SLAM else &"창1"
			assert_object(EnemyAttackFx.pick(d, fx, EnemyFxSet.Slot.IMPACT).ramp).override_failure_message("%s %d" % [id, k]).is_same(el.move_ramp)
			assert_object(EnemyAttackFx.pick(d, fx, EnemyFxSet.Slot.WINDUP).ramp).override_failure_message("%s %d 예고" % [id, k]).is_null()
			d.impact_vfx = SkillVfxData.new()
			var own := EnemyAttackFx.pick(d, fx, EnemyFxSet.Slot.IMPACT)
			assert_object(own).override_failure_message("%s %d 제 그림" % [id, k]).is_same(d.impact_vfx)
	var off := BossElementSet.new()
	off.move_ramp = (load("res://data/stages/hansan_1592.tres") as StageTheme).element.move_ramp
	EnemyFxSet.stage_now = off
	var t := EnemyAttackData.new()
	t.kind = EnemyAttackData.Kind.THRUST
	assert_object(EnemyAttackFx.pick(t, fx, EnemyFxSet.Slot.IMPACT).ramp).is_null()


## 다 퍼진 그림이 판정 크기 (12-27, snug): 세기·붓 커지기·착지 배율은 크기에 안 들어간다. 겹도. 세기를 올린 사본에도 표가 남는다.
func test_snug_art_ends_at_the_hit_edge() -> void:
	var fx := load("res://data/vfx/enemy/waegun_mid_fx.tres") as EnemyFxSet
	var el := (load("res://data/stages/noryang_1598.tres") as StageTheme).element
	assert_bool(el.snug).is_true()
	EnemyFxSet.stage_now = el
	var slot := EnemyFxSet.Slot.IMPACT
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SLAM
	d.radius = 100.0
	var v := EnemyAttackFx.pick(d, fx, slot)
	var p := {"strip": false, "fit": 170.0}
	var out := BorrowedMoveLook.snug(fx, d, slot, v, p)
	assert_bool(p["keep_size"]).is_true()
	BossBrush.adopt(out, fx)
	var strong := EnemyAttackFx.boosted(out, 1.3, true)
	for w: SkillVfxData in [out, strong]:
		assert_float(BossBrush.grow_of(w, 1.05)).is_equal_approx(1.05, 0.001)
		assert_float(w.decal_size).is_equal(v.decal_size)
	d.kind = EnemyAttackData.Kind.THRUST
	d.width = 80.0
	p = {"strip": false, "fit": 0.0}
	var tip := BorrowedMoveLook.snug(fx, d, slot, v, p)
	assert_float(tip.decal_time).is_equal_approx(v.decal_time * el.tip_time, 0.001)
	assert_float(out.decal_time).is_equal(v.decal_time)
	assert_float(float(p["fit"])).is_equal_approx(80.0 * el.tip_k, 0.001)
	# 겹: 크기는 본 그림을 넘지 않고, 시차는 끝 터짐만 줄고, 붓 커지기를 안 쓴다
	var full := SkillVfxData.new()
	full.stack = VfxStackData.new()
	full.stack.layers = [SkillVfxData.new(), SkillVfxData.new()] as Array[SkillVfxData]
	full.stack.delays = PackedFloat32Array([0.0, 0.4])
	full.stack.sizes = PackedFloat32Array([1.0, 1.3])
	var st := BorrowedMoveLook.snug(fx, d, slot, full, {"strip": false, "fit": 0.0}).stack
	assert_float(st.sizes[1]).is_equal(1.0)
	assert_float(st.delays[1]).is_equal_approx(0.4 * el.tip_time, 0.001)
	assert_bool(st.layers[1].has_meta(BossElementSet.KEEP_SIZE)).is_true()
	d.kind = EnemyAttackData.Kind.SLAM
	assert_float(BorrowedMoveLook.snug(fx, d, slot, full, {"strip": false, "fit": 90.0}).stack.delays[1]).is_equal_approx(0.4, 0.001)
	var ring := SkillVfxData.new()
	ring.donut_out = 0.89
	p = {"strip": false, "fit": 89.0}
	BorrowedMoveLook.snug(fx, d, slot, ring, p)
	assert_float(float(p["fit"])).is_equal_approx(100.0, 0.01)
	d.leap = true
	p = {"strip": false, "fit": 170.0}  # 착지: 몸 크기 배율을 뺀 판정 반지름
	BorrowedMoveLook.snug(fx, d, slot, v, p)
	assert_float(float(p["fit"])).is_equal(100.0)
	var off := el.duplicate() as BossElementSet
	off.snug = false
	EnemyFxSet.stage_now = off
	p = {"strip": false, "fit": 170.0}
	assert_object(BorrowedMoveLook.snug(fx, d, slot, v, p)).is_same(v)
	assert_dict(p).is_equal({"strip": false, "fit": 170.0})


## 띠는 세기로 굵어지지 않는다 (12-27: 중장 몸통이 판정의 1.3배였다). 제 원소를 가진 대장은 그대로 굵어진다.
func test_strip_width_ignores_the_boost() -> void:
	var fx := load("res://data/vfx/enemy/north_mid_fx.tres") as EnemyFxSet
	for on: bool in [true, false]:  # snug를 안 켠 전장(북방·사임당)도
		var el := BossElementSet.new()
		el.snug = on
		EnemyFxSet.stage_now = el
		var d := EnemyAttackData.new()
		d.kind = EnemyAttackData.Kind.THRUST
		d.width = 80.0
		d.length = 300.0
		var p := EnemyAttackFx.plan(EnemyFxSet.Slot.STRIKE, d, Vector2.ZERO, Vector2(900, 0), Vector2.RIGHT)
		var v := SkillVfxData.new()
		assert_object(BorrowedMoveLook.snug(fx, d, EnemyFxSet.Slot.STRIKE, v, p)).is_same(v)
		assert_float(BorrowedMoveLook.strip_w(p, 1.3)).is_equal_approx(80.0 * EnemyAttackFx.STRIP_WIDTH_K, 0.001)
	assert_float(BorrowedMoveLook.strip_w({"strip": true, "w": 100.0}, 1.3)).is_equal_approx(130.0, 0.001)


## 대장·정예 원소 붓은 첫 칸부터 몸통이 보인다 (12-27). 붓이 아닌 그림(영웅 등)은 예전처럼 0부터.
func test_boss_brush_leads_with_a_body() -> void:
	var v := SkillVfxData.new()
	assert_float(StrokeReveal.painted(v, 0.0, 0.24)).is_equal(0.0)
	StrokeReveal.adopt(v, BossBrush.KEY)
	assert_float(StrokeReveal.painted(v, 0.0, 0.24)).is_greater_equal(0.5)
	assert_float(StrokeReveal.painted(v, 0.24, 0.24)).is_equal_approx(1.0, 0.0001)
