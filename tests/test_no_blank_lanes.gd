extends GdUnitTestSuite
## 빈 띠 없음 (12-23): 띠(양옆 띠·한 줄 띠)가 맞는 순간 늘 붓 획 하나가 띠를 따라 그어진다. 새 적·새 띠를 만들어도 여기서 걸린다.
## 화면으로 26개를 찍어 보니 23개가 예고가 꺼진 뒤 아무것도 안 보였고 3개는 띠 가운데에 둥글게 터졌다.

const NO_RING := ["ring", "gale", "storm", "flood", "geyser", "whirl", "post.png", "fold"]


func _files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.trim_suffix(".remap").ends_with(".tres"):
			out.append(dir.path_join(f.trim_suffix(".remap")))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(d)))
	return out


## root가 까는 띠 표시들. 우리 자료(스크립트 있는 Resource)만, 다른 적·벌로는 안 넘어간다 (그쪽은 제 차례에 본다 — 다 따라가면 끝이 없다).
func _bands(root: Resource) -> Array[BossMarkData]:
	var out: Array[BossMarkData] = []
	var seen := {}
	var todo: Array = [root]
	while not todo.is_empty():
		var r := todo.pop_back() as Resource
		if r == null or seen.has(r.get_instance_id()):
			continue
		seen[r.get_instance_id()] = true
		if r is BossMarkData and (r as BossMarkData).shape == BossMarkData.Shape.BAND:
			out.append(r)
		for pr in r.get_property_list():
			if pr["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and pr["usage"] & PROPERTY_USAGE_STORAGE:
				var v: Variant = r.get(pr["name"])
				for x: Variant in (v if v is Array else [v]):
					if x is Resource and (x as Resource).get_script() != null and not (x is EnemyFxSet or x is EnemyData or x is SkillVfxData or x is Script):
						todo.append(x)
	return out


## 벌마다 획 하나 (둥근 그림이 아님).
func test_every_set_names_a_piece() -> void:
	var n := 0
	for p in _files("res://data/vfx/enemy"):
		var s := load(p) as EnemyFxSet
		if s == null or not p.ends_with("_fx.tres") or p.ends_with("_hero_fx.tres"):
			continue
		n += 1
		assert_object(s.band_piece).override_failure_message(p).is_not_null()
		assert_object(s.band_piece.tex).override_failure_message(p).is_not_null()
	assert_int(n).is_greater_equal(18)


## 적마다, 뽑기 파일까지: 띠 표시에 그릴 것이 있다. 제 그림을 따로 둔 띠는 둥근 그림이 아니다.
func test_no_lane_hits_with_nothing() -> void:
	var seen := 0
	for p in _files("res://data/enemies"):
		var r := load(p)
		if not (r is EnemyData or r is EnemyAttackData or r is BossDrawPool):
			continue
		var fx: EnemyFxSet = (r as EnemyData).attack_fx if r is EnemyData else null
		for m in _bands(r):
			seen += 1
			if m.scatter_tex != null:
				continue
			assert_bool(m.band_fx).override_failure_message(p).is_false()
			for own: SkillVfxData in [m.top_vfx, m.hero_top_vfx]:
				var art: Texture2D = own.decal if own else null
				for bad: String in NO_RING:
					if art:
						assert_str(art.resource_path).override_failure_message("%s 띠에 둥근 그림" % p).not_contains(bad)
			if not BandMarkFx.has_own(m, fx):
				assert_object(BandMarkFx.piece_of(fx)).override_failure_message(p).is_not_null()
				assert_object(BandMarkFx.piece_of(fx).tex).override_failure_message(p).is_not_null()
	assert_int(seen).is_greater(40)


## 벌이 원 표시용 그림(hero_mark)을 가져도 띠엔 안 친다 (구루시마 회오리·시마즈 불새 고리·모용희 눈보라).
func test_circle_art_never_used_for_lanes() -> void:
	var m := BossMarkData.new()
	m.shape = BossMarkData.Shape.BAND
	for s: String in ["kurushima", "shimazu", "murongxi"]:
		var fx := load("res://data/vfx/enemy/%s_fx.tres" % s) as EnemyFxSet
		assert_object(fx.hero_mark).is_not_null()
		assert_bool(BandMarkFx.has_own(m, fx)).override_failure_message(s).is_false()


## 등급: 대장 > 중장 > 정예 굵기, 띠 폭은 안 넘는다. 두 붓 모두 피해 순간 이미 반 넘게 그어져 있다 (영웅은 띠 가운데).
func test_ranks_and_timing() -> void:
	var r := BandFillRules.it()
	assert_float(r.width_k(3)).is_equal(1.0)
	assert_float(r.width_k(2)).is_less(r.width_k(3))
	assert_float(r.width_k(1)).is_less(r.width_k(2))
	for s: ElementStrokeData in [r.square, r.lane]:
		assert_float(s.start_k).is_greater(0.5)
		assert_bool(s.under_bodies).is_true()
		assert_float(s.life()).is_less(0.7)
		assert_float(s.thin_to).is_less_equal(1.0)
	assert_float(r.lane.draw_on).is_between(0.15, 0.25)
	assert_float(r.lane.tail_chase).is_greater(0.0)  # 지나간다
	assert_bool(r.is_lane(1500.0, 220.0)).is_true()
	assert_bool(r.is_lane(341.0, 320.0)).is_false()


## 획의 길 = 띠의 긴 쪽 끝에서 끝, 쏜 적 쪽에서 시작.
func test_line_runs_along_the_long_side_from_the_attacker() -> void:
	var a := BandMarkFx.line(Vector2(10, 0), Vector2.RIGHT, 1500.0, 100.0, Vector2(900, 0))
	assert_vector(a["a"]).is_equal(Vector2(760, 0))
	assert_vector(a["aim"]).is_equal(Vector2.LEFT)
	assert_float(a["len"]).is_equal(1500.0)


## 네모 띠: 쏜 적 쪽 구석에서 맞은편으로 베고, 굵기·휨까지 띠 안. 양옆 띠 둘은 서로 거울.
func test_square_band_is_one_slash_inside_the_band() -> void:
	var r := BandFillRules.it()
	for s: Vector2 in [Vector2(253, 320), Vector2(341, 320)]:
		var ends: Array[Vector2] = []
		for side: float in [-1.0, 1.0]:
			var c := Vector2(0, side * 230.0)
			var l := BandMarkFx.slash(c, Vector2.RIGHT, s.x, s.y, Vector2(-200, 0), r, 110.0)
			var parent := auto_free(Node2D.new()) as Node2D
			add_child(parent)
			var fx := ElementStrokeFx.band(parent, r.square, l["a"], l["aim"], l["len"], l["w"])
			fx.twist_amp = float(l["bend"])
			ends.append(fx.global_position + fx.point(0.5))
			for i in 21:
				var p := i / 20.0
				var at := fx.global_position + fx.point(p) - c
				var n := (fx.point(minf(p + 0.01, 1.0)) - fx.point(maxf(p - 0.01, 0.0))).orthogonal().normalized() * float(l["w"]) * 0.5
				assert_float(absf(at.x) + absf(n.x)).is_less_equal(s.x * 0.5 + 2.0)  # 굵기까지 판정 안
				assert_float(absf(at.y) + absf(n.y)).is_less_equal(s.y * 0.5 + 2.0)
			assert_float((l["a"] as Vector2).x).is_less(0.0)
			assert_float(absf((l["a"] as Vector2).y)).is_less(230.0)  # 안쪽 구석에서
		assert_vector(ends[0]).is_equal_approx(Vector2(ends[1].x, -ends[1].y), Vector2(0.1, 0.1))


## 획이 띠 밖으로 안 나간다 (다 굵어졌을 때도), 그림은 자른 자리 안에서만 읽는다.
func test_stroke_stays_inside_the_band() -> void:
	var r := BandFillRules.it()
	for s: ElementStrokeData in [r.square, r.lane]:
		var parent := auto_free(Node2D.new()) as Node2D
		add_child(parent)
		var fx := ElementStrokeFx.band(parent, s, Vector2.ZERO, Vector2.RIGHT, 320.0, 253.0)
		var t := 0.0
		while t < s.life():
			fx._t = t
			assert_float(fx.width * fx.swell()).is_less_equal(253.01)
			t += 0.02
		for p: float in [0.0, 1.0]:
			assert_float((fx.global_position + fx.point(p)).x).is_equal_approx(320.0 * p, 0.01)
	for p in _files("res://data/vfx/band"):
		var u := (load(p) as BandPieceData).uv().abs()
		assert_bool(Rect2(0, 0, 1, 1).grow(0.001).encloses(u)).override_failure_message(p).is_true()


## 와키의 밝은 결은 사용자가 고른 먹잿빛 띠(hansan_tone)의 가장 밝은 색 그대로 (12-28: 흰빛은 순신 물결과 헷갈려 뺐다). 몸은 와키도 같은 잣대.
## 와키 (12-28 사용자가 고른 먹잿빛): 절대 밝기 대신, 한산도 바닥(게임 화면의 빈 바닥: 가운데 0.302, 밝은 5% 0.435, 어두운 5% 0.178)에서 보이나.
func _ash_reads(d: BandPieceData) -> void:
	var body := d.body.get_luminance()
	var light := d.light.get_luminance()
	assert_float(light - body).override_failure_message("와키 띠: 결이 몸에 묻힘").is_greater(0.2)
	assert_float(light - 0.302).override_failure_message("와키 띠: 결이 바닥에 묻힘").is_greater(0.2)
	assert_float(light - 0.435).override_failure_message("와키 띠: 결이 밝은 널에 묻힘").is_greater(0.1)
	assert_float(0.302 - d.rim.get_luminance()).override_failure_message("와키 띠: 테가 바닥에 묻힘").is_greater(0.2)
	assert_float(body - d.rim.get_luminance()).override_failure_message("와키 띠: 테와 몸이 한 덩어리").is_greater(0.2)
	assert_float(d.body.s).is_less(0.1)


## 몸은 원소색 (먹빛이 아님), 테만 먹. 보라·붉은 몸·순신의 맑은 쪽빛 없음 (12-23 사용자 '너무 시커멓지 않니').
func test_body_is_the_element_colour_not_ink() -> void:
	for p in _files("res://data/vfx/band"):
		var d := load(p) as BandPieceData
		if p.ends_with("/waki.tres"):
			_ash_reads(d)
			continue
		assert_float(d.body.v).override_failure_message(p).is_greater(0.4)
		assert_float(d.rim.v).override_failure_message(p).is_less(0.35)
		if p.ends_with("/waki.tres"):
			var top := (load("res://data/vfx/ramp/hansan_tone.tres") as Gradient).sample(1.0)
			assert_vector(Vector3(d.light.r, d.light.g, d.light.b)).is_equal_approx(Vector3(top.r, top.g, top.b), Vector3.ONE * 0.02)
			assert_float(d.light.v - d.body.v).is_greater(0.15)
		else:
			assert_float(d.light.v).override_failure_message(p).is_greater(0.85)
		if d.body.s > 0.35:  # 색이 뚜렷할 때만 색상을 본다
			var h := d.body.h * 360.0
			assert_bool(h < 14.0 or h > 210.0).override_failure_message("%s 색상 %d" % [p, int(h)]).is_false()
