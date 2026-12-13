extends GdUnitTestSuite
## 효과 자연스러움 연구 (12-13): 겹 쌓기(VfxStackData·VfxStack), 필살 확대(PilsalCam·PilsalCamData), 빛 번짐(Bloom·BloomData).
## 겉모습만 — 예고를 가리지 않는 당김, 끄면 예전 그대로, 시험 스위치 기본값 = 파일 값.

const STACK := "res://data/vfx/enemy/waki_pilsal_stack.tres"
const WAKI_FX := "res://data/vfx/enemy/waki_fx.tres"
const TOGGLES := "res://data/feel/test_toggles.tres"


func after_test() -> void:
	(load(STACK) as VfxStackData).enabled = true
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


func test_waki_pilsal_stack_is_on_the_pilsal_slot_only() -> void:
	var st := load(STACK) as VfxStackData
	var fx := load(WAKI_FX) as EnemyFxSet
	assert_int(st.layers.size()).is_between(3, 5)  # 큰 그림 둘(고리·초승달)과 합쳐 5~7겹
	var last := -1.0
	for i in st.layers.size():
		assert_float(st.delays[i]).is_greater_equal(last)  # 차례로 늦게
		last = st.delays[i]
	assert_float(last).is_less_equal(0.3)  # 한 순간으로 읽히게
	var shock := int(EnemyAttackData.Kind.SHOCKWAVE)
	assert_object(fx.impact[shock].stack).is_same(st)
	for arr in [fx.windup, fx.strike, fx.impact]:  # 다른 칸은 그대로
		for i in arr.size():
			if arr[i] and not (arr == fx.impact and i == shock):
				assert_object(arr[i].stack).is_null()


func test_waki_stack_has_no_red_or_gold() -> void:
	for v: SkillVfxData in (load(STACK) as VfxStackData).layers:
		var used: Array[Color] = []
		if v.count > 0:
			used.append(v.color)
		if v.glow > 0.0:
			used.append(v.glow_color)
		for c in used:
			if c.a > 0.0 and c.s > 0.3:
				assert_bool(c.b >= c.g).override_failure_message("빨강·금 색 %s" % c).is_true()  # 금·빨강은 파랑이 초록보다 작다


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
	assert_float(c.hero_zoom).is_between(1.0, 1.2)


func test_pilsal_cam_off_does_nothing() -> void:
	PilsalCam.data().enabled = false
	assert_float(PilsalCam.play(1.1)).is_equal(0.0)


func test_bloom_off_adds_nothing_on_adds_one() -> void:
	var m: Node = auto_free(Node.new())
	add_child(m)
	assert_object(Bloom.attach(m)).is_null()  # 파일 기본 끔
	var d := (load(Bloom.PATH) as BloomData).duplicate() as BloomData
	d.enabled = true
	d.hdr_2d = false  # 시험 나무의 화면은 건드리지 않음
	var w := Bloom.attach(m, d)
	assert_object(w).is_not_null()
	assert_bool(w.environment.glow_enabled).is_true()
	assert_int(w.environment.background_mode).is_equal(Environment.BG_CANVAS)
	assert_object(Bloom.attach(m, d)).is_same(w)  # 두 번 붙지 않음


func test_toggles_default_matches_files() -> void:
	var items: Array = (load(TOGGLES) as Resource).get("items")
	var want := {&"fx_layers": true, &"pilsal_cam": true, &"bloom": false}
	var seen := 0
	for it: Dictionary in items:
		if not want.has(it["id"]):
			continue
		seen += 1
		var res := load(String(it["res"]))
		assert_object(res).is_not_null()
		assert_bool(bool(it["values"][int(it["default"])])).is_equal(want[it["id"]])
		assert_bool(bool(res.get(String(it["prop"])))).is_equal(want[it["id"]])
	assert_int(seen).is_equal(3)
