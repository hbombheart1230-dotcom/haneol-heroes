extends GdUnitTestSuite
## 빈 띠 없음 (12-23): 띠(양옆 띠·한 줄 띠)가 맞는 순간 늘 무언가 띠를 채운다. 새 적·새 띠를 만들어도 여기서 걸린다.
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


## 벌마다 조각 하나 (둥근 그림이 아님).
func test_every_set_names_a_piece() -> void:
	var n := 0
	for p in _files("res://data/vfx/enemy"):
		var s := load(p) as EnemyFxSet
		if s == null or not p.ends_with("_fx.tres") or p.ends_with("_hero_fx.tres"):
			continue
		n += 1
		assert_object(s.band_piece).override_failure_message(p).is_not_null()
		assert_object(s.band_piece.tex).override_failure_message(p).is_not_null()
		assert_int(s.band_piece.count).override_failure_message(p).is_greater(0)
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


## 등급: 대장 > 중장 > 정예, 한 줄 띠와 네모 띠 모두.
func test_fewer_pieces_for_lower_ranks() -> void:
	var r := BandFillRules.it()
	for s: Vector2 in [Vector2(253, 320), Vector2(1500, 100)]:
		var n: Array[int] = []
		for t in [1, 2, 3]:
			n.append(r.count_for(r.fallback, s.x, s.y, t))
		assert_int(n[1]).is_greater(n[0])
		assert_int(n[2]).is_greater(n[1])
	assert_bool(r.is_lane(1500.0, 220.0)).is_true()  # 그림 폭 접기도 훑음
	assert_bool(r.is_lane(341.0, 320.0)).is_false()


## 모든 조각이 띠 안에: 네모 띠와 한 줄 띠. 한 줄 띠는 시작 끝 → 다른 끝 차례로 일고, 맞는 순간 앞이 영웅(가운데) 가까이.
func test_pieces_stay_inside_and_sweep_across() -> void:
	var r := BandFillRules.it()
	for p in _files("res://data/vfx/band"):
		var d := load(p) as BandPieceData
		for b in BandScatterFx.bits(253.0, 320.0, d.count, d.size, d.edge, d.turn):
			for at: Vector2 in [b["from"], b["to"]]:
				assert_float(absf(at.x)).override_failure_message(p).is_less_equal(126.6 - d.edge)
				assert_float(absf(at.y)).override_failure_message(p).is_less_equal(160.1 - d.edge)
		var size := BandScatterFx.lane_size(d.size, 100.0)
		assert_float(size.y).override_failure_message(p).is_less_equal(60.1)
		var last := -1.0
		for b in BandScatterFx.lane_bits(1500.0, 100.0, 60, size, r):
			assert_float(absf((b["from"] as Vector2).y) + size.y * 0.5).override_failure_message(p).is_less_equal(50.1)
			assert_float((b["to"] as Vector2).x + size.x * 0.5).override_failure_message(p).is_less_equal(750.1)
			assert_float((b["from"] as Vector2).x).is_greater(last if last != -1.0 else -INF)
			last = (b["from"] as Vector2).x
	assert_float(r.lane_sweep).is_between(0.15, 0.25)
	assert_float(BandScatterFx.HEAD).is_between(0.05, BandScatterFx.WAVE)  # 네모 띠도 맞는 칸에 이미 보임
	assert_float(r.lane_sweep * (0.5 - r.lane_head_start)).is_less(0.034)  # 두 칸 안에 가운데


## 한 화면 상한: 여러 줄이 겹쳐도 넘지 않되 새 띠가 비지는 않는다.
func test_cap_on_screen() -> void:
	var r := BandFillRules.it()
	assert_int(r.cap).is_between(150, 300)
	assert_int(r.least).is_greater_equal(8)
	var fx: BandScatterFx = BandScatterFx.new()
	fx._bits = BandScatterFx.lane_bits(1500.0, 100.0, 30, Vector2(60, 30), r)
	var was := BandScatterFx.alive
	add_child(fx)
	assert_int(BandScatterFx.alive).is_equal(was + 30)
	fx.free()
	assert_int(BandScatterFx.alive).is_equal(was)
