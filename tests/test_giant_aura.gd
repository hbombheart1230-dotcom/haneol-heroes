extends GdUnitTestSuite
## 거인 기운 (12-20 사용자 승인 '추천안', 12-21 astra와 합의한 설계): 소다 불붙은 먹·모용희 몰아치는 설묵 —
## B 늘 → A 광폭 → C 마지막 가장자리, 획은 화면 자리(AuraSlot)에서 머리부터 그어지고 가는 끝부터 마른다.

const Switch := preload("res://scripts/art/live3d/live3d_switch.gd")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SODA_3D := "res://data/live3d/tsushima_pirate_chief.tres"
const MUR_3D := "res://data/live3d/yodong_murongxi.tres"
const SODA := "res://data/enemies/tsushima_pirate_chief.tres"


func before_test() -> void:
	VfxRng.seed_for_test(7)


func after_test() -> void:
	VfxRng.reset()


func _stroke_set() -> AuraStrokeSet:
	var s := AuraStrokeSet.new()
	s.life = 1.0
	s.draw_on = 0.24
	s.dry_frac = 0.25
	s.len_jitter = 0.0
	s.max_count = 3
	return s


func _slot(rect: Rect2, to: Vector2, follow: bool = true) -> AuraSlot:
	var sl := AuraSlot.new()
	sl.rect = rect
	sl.to = to
	sl.follow = follow
	return sl


## 사임당식 삶: 머리부터 그어지고 (처음 빠르게), 머물고, 가는 끝부터 말라 빠진다 (옅어지기만 하면 X).
func test_stroke_draws_from_head_and_dries_from_tip() -> void:
	var a := AuraStrokes.new()
	a.add(_stroke_set(), Vector2.ZERO, Vector2(0, -100), 0.0, 1.0)
	var it: Dictionary = a.items[0]
	it["life"] = 1.0
	assert_float(AuraStrokes.shown_to(it)).is_equal(0.0)
	a.step(0.06)
	var early := AuraStrokes.shown_to(it)
	assert_float(early).is_greater(0.25)  # 붓처럼 처음이 빠르다
	assert_float(early).is_less(1.0)
	a.step(0.3)
	assert_float(AuraStrokes.shown_to(it)).is_equal(1.0)
	a.step(0.5)
	var drying := AuraStrokes.shown_to(it)
	assert_float(drying).is_less(1.0)  # 끝(그림 +x, 가는 쪽)부터 줄어든다
	var b := BrushStrip.new()
	a.paint(b, 1.0)
	assert_float(b.uvs[0].x).is_equal(0.0)  # 머리는 남아 있다
	assert_float(b.uvs[b.uvs.size() - 1].x).is_equal_approx(drying, 0.001)
	a.step(0.2)
	assert_int(a.items.size()).is_equal(0)


## 그어짐 차례 (astra 합의): 먹 머리 → 원소색 → 빛.
func test_ink_then_colour_then_light() -> void:
	var it := {"age": 0.05, "on": 0.24}
	assert_vector(AuraStrokes.phases(it)).is_equal(Vector2.ZERO)  # 0~0.08초: 먹만
	it["age"] = 0.15
	var mid := AuraStrokes.phases(it)
	assert_float(mid.x).is_greater(0.5)
	assert_float(mid.y).is_equal(0.0)  # 빛은 아직
	it["age"] = 0.24
	assert_vector(AuraStrokes.phases(it)).is_equal(Vector2.ONE)


## 길: 머리에서 끝으로, 가운데가 옆으로 볼록 (곧은 막대 X), 머문 뒤엔 그어진 쪽으로 조금 흐른다.
func test_path_bends_and_drifts() -> void:
	var s := _stroke_set()
	s.wobble = 0.0
	s.drift = 0.1
	var a := AuraStrokes.new()
	a.add(s, Vector2.ZERO, Vector2(0, -100), 0.2, 1.0)
	var it: Dictionary = a.items[0]
	assert_vector(AuraStrokes.at(it, 0.0)).is_equal(Vector2.ZERO)
	assert_float(absf(AuraStrokes.at(it, 0.6).x)).is_greater(5.0)
	assert_float(AuraStrokes.at(it, 1.0).y).is_equal_approx(-100.0, 0.01)
	a.step(0.74)
	assert_float(AuraStrokes.at(it, 0.0).y).is_equal_approx(-5.0, 0.01)


func test_count_is_capped_rate_carries_over_and_slots_rotate() -> void:
	var a := AuraStrokes.new()
	var s := _stroke_set()
	s.rate = 10.0
	assert_int(a.due(s, 1.0, 0.05)).is_equal(0)
	assert_int(a.due(s, 1.0, 0.05)).is_equal(1)
	assert_int(a.due(s, 0.0, 1.0)).is_equal(0)
	for i in 6:
		a.add(s, Vector2.ZERO, Vector2(0, -10), 0.0, 1.0)
	assert_int(a.items.size()).is_equal(3)
	var slots: Array[AuraSlot] = [_slot(Rect2(0, 0, 1, 1), Vector2.UP), _slot(Rect2(5, 5, 1, 1), Vector2.UP)]
	assert_object(a.next_slot(slots)).is_same(slots[0])  # 첫 자리부터 차례로
	assert_object(a.next_slot(slots)).is_same(slots[1])


## 물결 (모용희 눈보라): 네 자리를 0.12초 간격으로 연달아 낸 뒤 쉰다 — 한 바퀴가 한눈에.
func test_wave_fires_slots_in_a_row_then_rests() -> void:
	var a := AuraStrokes.new()
	var got: Array[int] = []
	for i in 20:
		got.append(a.due_wave(1.0, 0.06, 4, 0.12, 0.6))
	assert_int(got[0]).is_equal(1)
	var first_wave := 0
	for i in 8:
		first_wave += got[i]
	assert_int(first_wave).is_equal(4)  # 0.48초 안에 네 자리 모두
	var rest := 0
	for i in range(8, 15):
		rest += got[i]
	assert_int(rest).is_equal(0)  # 쉼
	assert_int(a.due_wave(0.0, 0.06, 4, 0.12, 0.6)).is_equal(0)


## 화면 자리: 몸을 따라 좌우로 옮기되 화면 안(HUD 아래·여백 안)에 가둔다. 가장자리 자리는 그대로.
func test_screen_point_follows_body_inside_safe_area() -> void:
	var sl := _slot(Rect2(40, 200, 0, 0), Vector2.UP)
	assert_vector(GiantAura.screen_point(sl, Vector2(40, 200), 165.0, 330.0)).is_equal(Vector2(40, 200))
	assert_vector(GiantAura.screen_point(sl, Vector2(40, 200), 330.0, 660.0)).is_equal(Vector2(80, 400))  # 넓은 화면 = 같은 몫
	assert_float(GiantAura.screen_point(sl, Vector2(40, 200), 65.0, 330.0).x).is_equal(GiantAura.SAFE.position.x)  # 몸이 왼쪽으로 가도 화면 안
	assert_float(GiantAura.screen_point(sl, Vector2(40, 50), 165.0, 330.0).y).is_equal(GiantAura.SAFE.position.y)  # 위 HUD 아래
	var fixed := _slot(Rect2(5, 400, 0, 0), Vector2.UP, false)
	assert_vector(GiantAura.screen_point(fixed, Vector2(5, 400), 20.0, 330.0)).is_equal(Vector2(5, 400))


func test_stages_come_in_over_time() -> void:
	assert_vector(GiantAura.targets(false, true, 1.0, true, 0.1, 0.25)).is_equal(Vector3.ZERO)
	assert_vector(GiantAura.targets(true, false, 0.0, true, 1.0, 0.25)).is_equal(Vector3(1, 0, 0))
	assert_vector(GiantAura.targets(true, true, 0.4, true, 0.6, 0.25)).is_equal(Vector3(1, 0.4, 0))  # 커지는 만큼
	assert_vector(GiantAura.targets(true, true, 0.0, false, 0.6, 0.25)).is_equal(Vector3(1, 1, 0))  # 거인 변신이 없으면 바로
	assert_vector(GiantAura.targets(true, true, 1.0, true, 0.2, 0.25)).is_equal(Vector3(1, 1, 1))


## astra와 합의한 설계 (12-21)를 자료가 지킨다.
func test_data_keeps_the_agreed_design() -> void:
	var soda := (load(SODA_3D) as Live3DHeroData).aura
	var mur := (load(MUR_3D) as Live3DHeroData).aura
	for d: GiantAuraData in [soda, mur]:
		for s: AuraStrokeSet in [d.body, d.a, d.c]:
			assert_object(s.painted).is_not_null()  # 획 꼴은 Codex image_gen 그림
			assert_float(s.draw_on).is_equal_approx(0.24, 0.001)  # 사임당 그어짐
			assert_float(s.dry_frac).is_equal_approx(0.25, 0.001)
			for c: Color in [s.ink, s.mid, s.light]:
				assert_bool(c.s > 0.25 and c.h > 0.72 and c.h < 0.89).is_false()  # 보라 금지
		assert_float(d.b_in_frenzy).is_equal(0.5)
		assert_int(d.a_slots.size()).is_equal(4)
		for sl: AuraSlot in d.b_slots + d.a_slots:
			assert_bool(sl.follow).is_true()
			assert_float(sl.rect.position.y).is_greater_equal(110.0)  # 위 HUD 아래
			assert_bool(sl.rect.end.x <= 135.0 or sl.rect.position.x >= 195.0).is_true()  # 가운데(영웅 자리)는 비움
		for sl: AuraSlot in d.c_slots:
			assert_bool(sl.follow).is_false()
			assert_bool(sl.rect.end.x <= 45.0 or sl.rect.position.x >= 285.0).is_true()  # 가운데 x 45~285는 깨끗하게
			assert_float(sl.rect.position.y).is_greater_equal(300.0)
		assert_float(d.c.opacity).is_less(d.a.opacity)
	# 소다 A: 양쪽에 80px 넘는 주획
	var long_l := 0
	var long_r := 0
	for sl: AuraSlot in soda.a_slots:
		assert_float(sl.to.y).is_less(0.0)  # 불은 오른다
		if sl.to.length() >= 100.0:
			long_l += int(sl.rect.end.x < 165.0)
			long_r += int(sl.rect.position.x > 165.0)
	assert_int(long_l).is_equal(1)
	assert_int(long_r).is_equal(1)
	assert_float(soda.c.opacity).is_less_equal(0.3)
	# 모용희 A: 왼쪽 내려감 → 밑단 지나감 → 오른쪽 올라감 (닫힌 원 X)
	assert_float(mur.a_slots[0].to.y).is_greater(0.0)
	assert_float(mur.a_slots[1].to.y).is_greater(0.0)
	assert_float(absf(mur.a_slots[2].to.x)).is_greater(absf(mur.a_slots[2].to.y))
	assert_float(mur.a_slots[3].to.y).is_less(0.0)
	assert_float(mur.a_wave_gap).is_equal_approx(0.12, 0.001)
	assert_float(soda.a_wave_gap).is_equal(0.0)
	assert_object(mur.c.painted).is_same(mur.a.painted)  # C는 A 그림 다시 씀
	assert_float(mur.body.opacity).is_less_equal(0.42)


func test_no_aura_in_sims_or_without_data() -> void:
	assert_object(GiantAura.attach(null, null, null)).is_null()
	assert_object(GiantAura.attach(auto_free(Enemy.new()), Live3DHeroData.new(), auto_free(Node.new()))).is_null()


func test_live_soda_gets_aura_behind_body() -> void:
	var was: Variant = ProjectSettings.get_setting(Switch.SETTING, true)
	ProjectSettings.set_setting(Switch.SETTING, true)
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load(SODA)
	add_child(auto_free(e))
	ProjectSettings.set_setting(Switch.SETTING, was)
	if not e.has_meta(&"live3d_rig"):
		return  # 3D 모델이 없는 판 (모델 파일은 PC에만 있을 수 있음)
	var g := e.get_meta(GiantAura.META) as GiantAura
	assert_object(g).is_not_null()
	assert_int(g.get_index()).is_equal(0)  # 몸 그림 뒤
	assert_object(g.low.get_parent()).is_same(g)  # B 획도 몸 뒤 (적·영웅 앞에 획 없음)
	assert_object(g.edge).is_not_null()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(g.b_level).is_greater(0.0)
	assert_float(g.c_level).is_equal(0.0)
