extends GdUnitTestSuite
## 효과 자연스러움 연구 (12-13): 겹 쌓기(VfxStackData·VfxStack), 필살 확대(PilsalCam·PilsalCamData) (빛 번짐은 12-14 뺌).
## 겉모습만 — 예고를 가리지 않는 당김, 끄면 예전 그대로, 시험 스위치 기본값 = 파일 값.

const GATE := "res://data/vfx/skill/yi_layers/gate.tres"
const YI := "res://data/heroes/yi_sun_sin.tres"
## 순신 기술 넷 + 형 그림의 큰 그림들.
const YI_VFX := ["haeryong", "haeryong_fan_burst", "pado", "haeil", "counter", "pado_burst", "pado_pillar", "haeil_break", "storm_spray"]
const TOGGLES := "res://data/feel/test_toggles.tres"


func after_test() -> void:
	(load(GATE) as VfxStackGate).on = true
	PilsalCam.data().enabled = true


func _stack(n: int) -> VfxStackData:
	var s := VfxStackData.new()
	for i in n:
		var v := SkillVfxData.new()
		v.decal = load("res://assets/vfx/brush_splat.png")
		s.layers.append(v)
	return s


func test_plan_follows_delays_and_sizes() -> void:
	var s := _stack(3)
	s.delays = PackedFloat32Array([0.0, 0.1])
	s.sizes = PackedFloat32Array([0.5])
	var p := s.plan(200.0)
	assert_int(p.size()).is_equal(3)
	assert_float(float(p[0]["fit"])).is_equal_approx(100.0, 0.01)
	assert_float(float(p[1]["delay"])).is_equal_approx(0.1, 0.001)
	assert_float(float(p[1]["fit"])).is_equal_approx(200.0, 0.01)  # 크기 빈 칸 = 1
	assert_float(float(p[2]["delay"])).is_equal(0.0)  # 시차 빈 칸 = 0
	assert_float(float(s.plan(0.0)[0]["fit"])).is_equal(0.0)  # 큰 그림 크기를 모르면 겹 제 크기


func test_plan_off_is_empty() -> void:
	var s := _stack(2)
	s.enabled = false
	assert_int(s.plan(100.0).size()).is_equal(0)


## 단계적 겹 (사용자 12-14 '추천'): 1·2·4번은 겹 없이 본 그림 한 장 (S3), 반격만 겹 (S1, 본 그림 60% 뒤).
## 모두 시간표 상한: 빛 ≤0.15, 그림 ≤0.6초, 띠 ≤0.5초, 바닥 ≤1.0초·알파 ≤0.35·그림 1.1배 안, 조각 없음, 입자 ≤4.
func test_yi_skills_one_sheet_and_timed() -> void:
	var gate := load(GATE) as VfxStackGate
	for n in YI_VFX:
		var v := load("res://data/vfx/skill/yi_sun_sin_%s.tres" % n) as SkillVfxData
		assert_float(v.glow).override_failure_message(n).is_less_equal(0.2 if n == "counter" else 0.15)  # 울돌목 A (12-15)
		assert_int(v.piece_count).override_failure_message(n).is_equal(0)
		assert_int(v.count).override_failure_message(n).is_less_equal(4)
		assert_int(v.decal_layers).override_failure_message(n).is_equal(1)
		if v.has_decal():
			assert_float(v.decal_time).override_failure_message(n).is_less_equal(0.8 if n == "counter" else 0.6)  # 울돌목 B
		if v.strip:
			assert_float(v.strip_time).override_failure_message(n).is_less_equal(0.5)
		if v.ground_time > 0.0:
			assert_float(v.ground_time).override_failure_message(n).is_less_equal(1.0)
			assert_float(v.ground_color.a).override_failure_message(n).is_less_equal(0.35)
			if v.has_decal():
				assert_float(v.ground_size).override_failure_message(n).is_less_equal(v.decal_size * 1.1 + 0.01)
		if n == "counter":
			assert_object(v.stack).is_not_null()
			assert_object(v.stack.gate).is_same(gate)
			for d in v.stack.delays:
				assert_float(d).is_greater_equal(v.decal_time * 0.6 - 0.001)  # 다음 겹은 본 그림 60% 지점부터
		else:
			assert_object(v.stack).override_failure_message(n).is_null()


func test_yi_whirl_form_is_one_sheet() -> void:
	var tap: Resource = (load(YI) as HeroData).kit.get("tap")
	var w := tap.get("whirl_vfx") as SkillVfxData
	assert_object(w).is_not_null()
	assert_object(w.stack).is_null()


func test_gate_off_is_now_on_is_layers() -> void:
	var st := (load("res://data/vfx/skill/yi_sun_sin_counter.tres") as SkillVfxData).stack
	var gate := load(GATE) as VfxStackGate
	gate.on = false
	assert_int(st.plan(100.0).size()).is_equal(0)  # 지금 = 겹 없음
	gate.on = true
	assert_int(st.plan(100.0).size()).is_equal(st.layers.size())


func test_yi_layers_have_no_red_or_gold() -> void:
	for n in ["bits"]:
		var v := load("res://data/vfx/skill/yi_layers/%s.tres" % n) as SkillVfxData
		var used: Array[Color] = []
		if v.count > 0:
			used.append(v.color)
		if v.glow > 0.0:
			used.append(v.glow_color)
		for c in used:
			if c.a > 0.0 and c.s > 0.3:  # 빨강·주황·금 색상(0~0.17, 0.92~1)이 아니어야
				var warm := c.h < 0.17 or c.h > 0.92
				assert_bool(warm).override_failure_message("빨강·금 색 %s %s" % [n, c]).is_false()


func test_stack_plays_layers_in_time() -> void:
	var dec := VfxDecals.new(CombatFeelData.new())
	add_child(dec)
	var s := _stack(2)
	s.delays = PackedFloat32Array([0.0, 0.15])
	for v in s.layers:
		v.decal_time = 2.0
	VfxStack.play(s, dec, Vector2.ZERO, Vector2.RIGHT, 100.0)
	assert_int(dec.count()).is_equal(1)  # 0초 겹은 바로
	await await_millis(400)
	assert_int(dec.count()).is_equal(2)  # 0.15초 겹은 뒤에
	dec.free()


func test_ground_only_layer_marks_floor() -> void:
	var dec := VfxDecals.new(CombatFeelData.new())
	add_child(dec)
	var v := SkillVfxData.new()
	v.ground_time = 1.0
	v.ground_size = 200.0
	VfxStack.one(v, dec, Vector2.ZERO, Vector2.RIGHT, 100.0)
	assert_int(dec.count()).is_equal(0)
	assert_int(dec.ground._items.size()).is_equal(1)
	assert_float(float(dec.ground._items[0]["size"])).is_equal_approx(200.0, 0.5)  # 반지름 100 = 지름 200
	dec.free()


func test_safe_zoom_keeps_tells_on_screen() -> void:
	var half := Vector2(180, 320)
	var none: Array[Vector3] = []
	assert_float(PilsalCam.safe_zoom(half, Vector2.ZERO, none, 1.1, 60.0)).is_equal(1.1)
	var near: Array[Vector3] = [Vector3(0, 0, 40)]  # 가운데 예고: 그대로 당김
	assert_float(PilsalCam.safe_zoom(half, Vector2.ZERO, near, 1.1, 60.0)).is_equal(1.1)
	var edge: Array[Vector3] = [Vector3(120, 0, 30)]  # 가장자리 예고: 120+30+60 = 210 → 180/210 < 1 → 안 당김
	var z := PilsalCam.safe_zoom(half, Vector2.ZERO, edge, 1.1, 60.0)
	assert_float(z).is_equal(1.0)
	var mid: Array[Vector3] = [Vector3(100, 0, 0)]  # 180/160 = 1.125 > 1.1
	assert_float(PilsalCam.safe_zoom(half, Vector2.ZERO, mid, 1.1, 60.0)).is_equal(1.1)
	var mid2: Array[Vector3] = [Vector3(0, 230, 0)]  # 320/290 = 1.103 → 그만큼만
	assert_float(PilsalCam.safe_zoom(half, Vector2.ZERO, mid2, 1.2, 60.0)).is_equal_approx(320.0 / 290.0, 0.001)
	var off: Array[Vector3] = [Vector3(400, 0, 50)]  # 이미 화면 밖: 따지지 않음
	assert_float(PilsalCam.safe_zoom(half, Vector2.ZERO, off, 1.1, 60.0)).is_equal(1.1)


func test_pilsal_cam_is_short() -> void:
	var c := PilsalCam.data()
	var total := c.zoom_in + c.hold + c.zoom_out
	assert_float(total).is_between(0.3, 0.5)
	assert_float(c.boss_zoom).is_between(1.0, 1.2)


func test_pilsal_cam_off_does_nothing() -> void:
	PilsalCam.data().enabled = false
	assert_float(PilsalCam.play(1.1)).is_equal(0.0)


func test_toggles_default_matches_files() -> void:
	var items: Array = (load(TOGGLES) as Resource).get("items")
	var want := {&"yi_fx": true, &"pilsal_cam": true}
	var seen := 0
	for it: Dictionary in items:
		if not want.has(it["id"]):
			continue
		seen += 1
		var res := load(String(it["res"]))
		assert_object(res).is_not_null()
		assert_bool(bool(it["values"][int(it["default"])])).is_equal(want[it["id"]])
		assert_bool(bool(res.get(String(it["prop"])))).is_equal(want[it["id"]])
	assert_int(seen).is_equal(2)


## 울돌목 가 (사용자 12-14): 순간이동 벰은 길 붓 자국 없음.
## 울돌목 A (사용자 12-15 '잘 안 보여'): 본 그림 1/1/2/3장 (2단계부터 둘째 장), 늘어난 장은 빛·금빛 고리 없이 물빛 띠만.
func test_counter_sheets_grow_no_blink_streak() -> void:
	var v := load("res://data/vfx/skill/yi_sun_sin_counter.tres") as SkillVfxData
	var g := SkillGrowthData.get_default()
	var want := [1, 1, 2, 3]
	for st in want.size():
		var lv := _level_at_stage(g, st)
		assert_int(v.layers_for(lv)).override_failure_message("단계 %d" % st).is_equal(want[st])
		assert_bool(v.ring_for(lv)).override_failure_message("금빛 고리 %d" % st).is_false()  # 금색은 무력화 전용
	assert_object(v.ramp).is_not_null()  # 겹 장은 영웅 물빛 띠로 칠함 (기술 color 금색을 타지 않음)
	var gc := v.glow_color
	assert_bool(gc.s > 0.3 and (gc.h < 0.17 or gc.h > 0.92)).is_false()
	assert_bool((load("res://data/heroes/body_motion/yi_sun_sin_blink.tres") as BodyMotionData).streak_on).is_false()
	assert_bool(BodyMotionData.new().streak_on).is_true()  # 다른 몸 동작은 그대로
	var other := SkillVfxData.new()
	other.growth = true
	other.growth_layers = false
	assert_int(other.layers_for(4)).is_equal(1)  # 끄면 성장해도 한 장 (스위치 자체는 남김)


func _level_at_stage(g: SkillGrowthData, st: int) -> int:
	for lv in 12:
		if g.stage_of(lv) == st:
			return lv
	return -1


## 울돌목 나 (사용자 12-14): 성장 얹기는 단계당 한 가지 (다음 단계 그림으로 바뀐다).
func test_counter_growth_one_accent_per_stage() -> void:
	var c: CounterSlashSkill = (load(YI) as HeroData).kit.counter
	for st in 5:
		var kinds := {}
		for it in StageLookFx.plan_growth(c.accents, st, Vector2.ZERO, Vector2.RIGHT, 100.0):
			kinds[it["vfx"]] = true
		assert_int(kinds.size()).override_failure_message("단계 %d" % st).is_less_equal(1)
	var v := load("res://data/vfx/skill/yi_sun_sin_counter.tres") as SkillVfxData
	for a in c.accents:  # 울돌목 B (12-15): 얹기는 본 그림 끝 전에 나와 이어진다 (끝난 뒤 따로 뜨지 않음)
		assert_float(a.delay).is_less(v.decal_time)
	var a := StageAccent.new()
	a.from_stage = 2
	assert_bool(a.on_at(4)).is_true()  # to_stage 기본 = 끝까지 (다른 기술 그대로)
