extends GdUnitTestSuite
## 거인 기운 (12-20 사용자 승인 '추천안'): 소다 불붙은 배·모용희 눈보라 — B 늘 → A 광폭 → C 마지막 가장자리, 사임당식 칠해짐·마름.

const Switch := preload("res://scripts/art/live3d/live3d_switch.gd")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SODA_3D := "res://data/live3d/tsushima_pirate_chief.tres"
const MUR_3D := "res://data/live3d/yodong_murongxi.tres"
const SODA := "res://data/enemies/tsushima_pirate_chief.tres"


func before_test() -> void:
	VfxRng.seed_for_test(7)


func after_test() -> void:
	VfxRng.reset()


func _stroke_set(life: float = 1.0) -> AuraStrokeSet:
	var s := AuraStrokeSet.new()
	s.life = life
	s.on_frac = 0.25
	s.dry_frac = 0.5
	s.length = 1.0
	s.speed = Vector2(0, -1)
	s.spread = 0.0
	s.jitter = 0.0
	s.max_count = 3
	return s


## 사임당식 삶: 칠해지며 길이가 자라고, 끝에 마르며 옅어지고, 다 마르면 빠진다.
func test_stroke_draws_on_then_dries_then_leaves() -> void:
	var a := AuraStrokes.new()
	a.add(_stroke_set(), Vector2.ZERO, 10.0)
	var it: Dictionary = a.items[0]
	it["life"] = 1.0
	assert_float(AuraStrokes.drawn(it)).is_equal(0.0)
	a.step(0.1)
	var early := AuraStrokes.drawn(it)
	assert_float(early).is_greater(0.0)
	assert_float(early).is_less(1.0)
	a.step(0.2)
	assert_float(AuraStrokes.drawn(it)).is_equal(1.0)
	assert_float(AuraStrokes.dried(it)).is_equal(0.0)
	a.step(0.45)
	assert_float(AuraStrokes.dried(it)).is_greater(0.0)
	assert_float((it["p"] as Vector2).y).is_less(0.0)  # 위로 나아감
	a.step(0.3)
	assert_int(a.items.size()).is_equal(0)


## 띠는 붓끝처럼: 눌러 들어간 머리가 굵고 끝이 바늘처럼 빠진다 (곧은 삼각·파편 X).
func test_strip_tapers_to_brush_tips() -> void:
	assert_float(AuraStrokes.taper(0.0)).is_equal(0.0)
	assert_float(AuraStrokes.taper(1.0)).is_equal_approx(0.0, 0.0001)
	assert_float(AuraStrokes.taper(0.12) / AuraStrokes.taper(0.85)).is_greater_equal(3.0)  # 굵은 머리 → 가는 꼬리 3:1 넘게 (적장 그림 규칙 12-21)
	# 먹 → 색 → 빛 차례: 칠해지기 시작할 땐 먹만
	assert_float(AuraStrokes.layer_k(0, 0.1)).is_equal(1.0)
	assert_float(AuraStrokes.layer_k(1, 0.1)).is_equal(0.0)
	assert_float(AuraStrokes.layer_k(2, 0.5)).is_equal(0.0)
	assert_float(AuraStrokes.layer_k(2, 1.0)).is_equal(1.0)
	var a := AuraStrokes.new()
	var s := _stroke_set()
	s.sway = 1.0
	a.add(s, Vector2.ZERO, 10.0)
	for i in 8:
		a.step(0.05)
	var tr: PackedVector2Array = a.items[0]["trail"]
	assert_int(tr.size()).is_greater(2)  # 지나온 자리를 기억해 휜다
	var xs := 0.0
	for p in tr:
		xs += absf(p.x)
	assert_float(xs).is_greater(0.0)  # 흔들려 곧지 않다


## 그린 그림 띠: 그림 머리(u 0)부터 칠해지고, 마르면 가는 끝(u 1 쪽)부터 잘린다 (옅어지기만 하면 X).
func test_painted_strip_draws_from_head_and_dries_from_tip() -> void:
	var a := AuraStrokes.new()
	var s := _stroke_set()
	s.painted = InkPaint.STROKE
	a.add(s, Vector2.ZERO, 10.0)
	var it: Dictionary = a.items[0]
	it["life"] = 1.0
	for i in 4:
		a.step(0.1)
	var b := BrushStrip.new()
	a.paint(b, 1.0)
	var full := b.uvs[b.uvs.size() - 1].x
	assert_float(full).is_equal_approx(1.0, 0.001)
	for i in 3:
		a.step(0.1)
	b = BrushStrip.new()
	a.paint(b, 1.0)
	assert_float(b.uvs[b.uvs.size() - 1].x).is_less(full)


func test_count_is_capped_and_rate_carries_over() -> void:
	var a := AuraStrokes.new()
	var s := _stroke_set()
	s.rate = 4.0
	assert_int(a.due(s, 1.0, 0.1)).is_equal(0)  # 0.4개 → 다음 틱으로
	assert_int(a.due(s, 1.0, 0.2)).is_equal(1)  # 0.4 + 0.8 = 1.2
	assert_int(a.due(s, 0.0, 1.0)).is_equal(0)  # 꺼지면 모자란 몫도 버림
	for i in 10:
		a.add(s, Vector2.ZERO, 1.0)
	assert_int(a.items.size()).is_equal(3)


## 소용돌이 획: 돌며 오른다 (나아가는 쪽 = 도는 쪽).
func test_orbit_turns_and_rises() -> void:
	var a := AuraStrokes.new()
	a.add_orbit(_stroke_set(2.0), Vector2.ZERO, 10.0, 0.0, 2.0, 1.0, 0.35, 10.0)
	var p0: Vector2 = a.items[0]["p"]
	a.step(0.3)
	var p1: Vector2 = a.items[0]["p"]
	assert_float(p0.x).is_equal_approx(10.0, 0.001)
	assert_float(p1.x).is_less(p0.x)  # 돌았다
	var b := BrushStrip.new()
	a.paint(b, 1.0)
	assert_int(b.points.size()).is_greater(0)  # 띠 (휜 마디)


## 겹은 시간에 따른 단계: B는 살아 있는 동안 늘, A는 광폭부터 (거인 변신이면 커진 만큼), C는 체력 문턱 아래만.
func test_stages_come_in_over_time() -> void:
	assert_vector(GiantAura.targets(true, false, 0.0, false, 0.9, 0.25)).is_equal(Vector3(1, 0, 0))
	assert_vector(GiantAura.targets(true, true, 0.0, false, 0.4, 0.25)).is_equal(Vector3(1, 1, 0))
	assert_vector(GiantAura.targets(true, true, 0.5, true, 0.4, 0.25)).is_equal(Vector3(1, 0.5, 0))
	assert_vector(GiantAura.targets(true, true, 1.0, true, 0.2, 0.25)).is_equal(Vector3(1, 1, 1))
	assert_vector(GiantAura.targets(false, true, 1.0, true, 0.0, 0.25)).is_equal(Vector3.ZERO)


## 자료: 두 거인 모두 세 겹, 활은 아래가 열려 있고(닫힌 원 X), 바닥은 들쭉날쭉, C는 가장자리 얕게. 보라 없음.
func test_data_keeps_astra_guards() -> void:
	for path in [SODA_3D, MUR_3D]:
		var d := (load(path) as Live3DHeroData).aura
		assert_object(d).is_not_null()
		assert_object(d.body).is_not_null()
		assert_object(d.ground).is_not_null()
		assert_object(d.a).is_not_null()
		assert_object(d.c).is_not_null()
		assert_int(d.bones.size()).is_equal(d.offsets.size())
		assert_float(d.a_to - d.a_from).is_less(300.0)  # 열린 활
		assert_float(d.ground_rough).is_greater_equal(0.35)  # 들쭉날쭉 조각
		assert_float(d.c_depth).is_less_equal(0.15)  # 가장자리만
		assert_float(d.c.rate).is_less_equal(12.0)  # 저밀도
		assert_float(d.c.ink.a).is_less_equal(0.42)  # 색은 8비트라 0.4가 0.4000…1로
		assert_float(d.c_hp).is_less(0.5)
		for s: AuraStrokeSet in [d.body, d.ground, d.a, d.c]:
			for col: Color in [s.ink, s.core]:
				if col.a > 0.0:
					assert_bool(col.r > 0.5 and col.b > 0.5 and col.g < 0.4).is_false()  # 보라 = 사임당 몫
	var soda := (load(SODA_3D) as Live3DHeroData).aura
	assert_int(soda.a_mode).is_equal(GiantAuraData.AMode.HALO)
	assert_float(soda.body.speed.y).is_less(0.0)  # 불은 오른다
	assert_int(soda.body.shape).is_equal(AuraStrokeSet.Shape.STRIP)  # 휘는 혀
	assert_float(soda.body.sway).is_greater(0.0)
	var mur := (load(MUR_3D) as Live3DHeroData).aura
	assert_int(mur.a_mode).is_equal(GiantAuraData.AMode.SPIRAL)
	assert_float(mur.body.speed.y).is_greater(0.0)  # 찬 기운은 내려앉는다
	assert_int(mur.body.shape).is_equal(AuraStrokeSet.Shape.WASH)  # 옅은 번짐
	assert_int(mur.a.max_count).is_between(3, 5)  # 휘감는 긴 붓결 3~5줄
	# 적장 그림 규칙 12-21: 원소 획 꼴은 Codex image_gen 그림 (불 = 그을음 한 획 + 불똥 점, 눈 = 끊어 찍은 짧은 획 여럿)
	assert_object(soda.body.painted).is_not_null()
	assert_object(soda.a.painted).is_not_null()
	assert_object(mur.a.painted).is_not_null()
	assert_object(AuraStrokes.tex_of(soda.a)).is_same(soda.a.painted)
	assert_float(soda.out_push).is_greater(0.0)  # 실루엣 밖에서
	assert_float(mur.out_push).is_greater(0.0)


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
	assert_object(g.ground).is_not_null()
	assert_object(g.edge).is_not_null()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(g.b_level).is_greater(0.0)
	assert_float(g.c_level).is_equal(0.0)
