extends GdUnitTestSuite
## 짜인 연출 틀 (FxBeat · FxBeatSeq · FxBeatPlay, 12-15): 순수 계산만 (Feedback 없음).
## 단계는 그림을 키우지 않고 수·새 박자로 늘고, 박자는 시간 순서로 나오며, 길 따라 박자는 머리가 지날 때 터진다.

const ULDOLMOK := "res://data/vfx/skill/yi_beats/uldolmok_beats.tres"
const HAERYONG := "res://data/vfx/skill/yi_beats/haeryong_beats.tres"
const HAERYONG_D := "res://data/vfx/skill/yi_beats/haeryong_beats_d.tres"
const CONQUEROR_D := "res://data/vfx/skill/gw_beats/conqueror_beats_d.tres"
const PADO_D := "res://data/vfx/skill/yi_beats/pado_beats_d.tres"
const KALBARAM_D := "res://data/vfx/skill/yi_beats/kalbaram_beats_d.tres"
const GW_SKILL_D := "res://data/vfx/skill/gw_beats/gw_skill_beats_d.tres"


func _beat(n: Array, from_stage := 0) -> FxBeat:
	var b := FxBeat.new()
	b.vfx = SkillVfxData.new()
	b.count_by_stage = PackedInt32Array(n)
	b.from_stage = from_stage
	return b


func _seq(beats: Array[FxBeat]) -> FxBeatSeq:
	var s := FxBeatSeq.new()
	s.beats = beats
	return s


func test_count_and_gate_by_stage() -> void:
	var s := _seq([_beat([1, 2, 3, 4, 5]), _beat([0, 0, 0, 2, 3], 3)])
	assert_int(FxBeatPlay.plan(s, 0, Vector2.ZERO, Vector2.RIGHT, 100.0).size()).is_equal(1)
	assert_int(FxBeatPlay.plan(s, 2, Vector2.ZERO, Vector2.RIGHT, 100.0).size()).is_equal(3)
	assert_int(FxBeatPlay.plan(s, 3, Vector2.ZERO, Vector2.RIGHT, 100.0).size()).is_equal(6)
	s.enabled = false
	assert_int(FxBeatPlay.plan(s, 3, Vector2.ZERO, Vector2.RIGHT, 100.0).size()).is_equal(0)


func test_path_beats_follow_head_in_time_order() -> void:
	var b := _beat([4])
	b.place = FxBeat.Place.PATH
	b.span = Vector2(0.0, 1.0)
	b.path_time = 0.3
	b.at = 0.05
	var path := func(p: float) -> Vector2: return Vector2(p * 200.0, 0.0)
	var out := FxBeatPlay.plan(_seq([b]), 0, Vector2.ZERO, Vector2.RIGHT, 100.0, path)
	assert_int(out.size()).is_equal(4)
	assert_float(float(out[0]["delay"])).is_equal_approx(0.05, 0.001)
	assert_float(float(out[3]["delay"])).is_equal_approx(0.35, 0.001)
	assert_float((out[3]["pos"] as Vector2).x).is_equal_approx(200.0, 0.01)
	for i in out.size() - 1:
		assert_float(float(out[i]["delay"])).is_less_equal(float(out[i + 1]["delay"]))


func test_size_is_radius_multiple_not_stage() -> void:
	var b := _beat([1, 1, 1, 1, 1])
	b.size_k = 0.2
	var s := _seq([b])
	var lo := FxBeatPlay.plan(s, 0, Vector2.ZERO, Vector2.RIGHT, 100.0)
	var hi := FxBeatPlay.plan(s, 4, Vector2.ZERO, Vector2.RIGHT, 100.0)
	assert_float(float(hi[0]["fit"])).is_equal(float(lo[0]["fit"]))  # 단계가 그림을 키우지 않는다


## 해룡참·울돌목 박자: 단계마다 요소 수가 늘고(크기 대신), 네 마디가 다 있고, 금·빨강·보라 색을 쓰지 않는다 (몸 위 먹 획 색 포함).
## 보라는 와키·적장 색 (사용자 12-15 "정복자는 보라색을 좀 빼자").
func test_haeryong_beats_grow_by_count_and_cover_phases() -> void:
	_check_seq(load(HAERYONG) as FxBeatSeq, HAERYONG, true)
	for path in [ULDOLMOK, HAERYONG_D, CONQUEROR_D, PADO_D, KALBARAM_D, GW_SKILL_D]:  # 안 D: 단계마다 줄지 않고, 끝 단계가 첫 단계보다 많다
		_check_seq(load(path) as FxBeatSeq, path, false)


func _check_seq(s: FxBeatSeq, name: String, strict: bool) -> void:
	var first := FxBeatPlay.plan(s, 0, Vector2.ZERO, Vector2.UP, 200.0).size()
	var last := 0
	for st in 5:
		var n := FxBeatPlay.plan(s, st, Vector2.ZERO, Vector2.UP, 200.0).size()
		if strict:
			assert_int(n).override_failure_message("%s 단계 %d" % [name, st]).is_greater(last)
		else:
			assert_int(n).override_failure_message("%s 단계 %d" % [name, st]).is_greater_equal(last - 1)
		last = n
	assert_int(last).override_failure_message(name).is_greater(first)
	var phases := {}
	for b in s.beats:
		phases[b.phase] = true
		var used: Array[Color] = []  # 실제로 쓰이는 색만 (빛이 있으면 빛 색, 입자가 있으면 입자 색, 몸 위 획 색)
		if b.is_over():
			used.append(b.over_color)
		else:
			var v := b.vfx
			assert_bool(v.gold_ring).is_false()
			if v.glow > 0.0:
				used.append(v.glow_color)
			if v.count > 0:
				used.append(v.color)
		for c in used:
			if c.a > 0.0 and c.s > 0.3:
				assert_bool(c.h < 0.17 or c.h > 0.92).override_failure_message("%s 빨강·금 %s" % [name, c]).is_false()
				assert_bool(c.h > 0.69 and c.h < 0.89).override_failure_message("%s 보라 %s" % [name, c]).is_false()
	assert_int(phases.size()).is_greater_equal(4 if strict else 3)  # 안 D: 잇기는 본 그림(용·물줄기)이 맡을 수 있다


## 몸 위 0.1초 (안 C·D): 몸 위 박자는 짧고 (≤ 0.15초) 그림 대신 몸 위 층 그림을 쓴다. 울돌목에 하나 이상 있다.
func test_over_body_beats_are_short() -> void:
	var s := load(ULDOLMOK) as FxBeatSeq
	var over := 0
	var hits := [{"pos": Vector2(0, -150), "t": 0.0}, {"pos": Vector2(60, -170), "t": 0.0}]  # 몸 위 호는 맞은 적마다
	for it in FxBeatPlay.plan(s, 4, Vector2.ZERO, Vector2.UP, 280.0, Callable(), hits):
		var b: FxBeat = it["beat"]
		if b.is_over():
			over += 1
			assert_float(b.over_time).is_less_equal(0.15)
			assert_float(b.over_rim).is_greater_equal(0.0)
	assert_int(over).is_greater_equal(1)


## 맞은 적 자리 (TARGETS, 안 D 몸 위 호): 적마다 하나 (가까운 적부터 상한까지), 그 적이 맞는 시각 + at, 방향은 가운데 → 적, 길이는 over_px.
func test_targets_place_one_per_hit_at_its_time() -> void:
	var b := FxBeat.new()
	b.place = FxBeat.Place.TARGETS
	b.over_tex = PlaceholderTexture2D.new()
	b.over_px = 84.0
	b.count_by_stage = PackedInt32Array([2, 2, 2, 2, 2])
	b.at = 0.05
	var hits := [{"pos": Vector2(300, 0), "t": 0.3}, {"pos": Vector2(0, 100), "t": 0.1}, {"pos": Vector2(0, -200), "t": 0.2}]
	var p := FxBeatPlay.plan(_seq([b]), 0, Vector2.ZERO, Vector2.UP, 200.0, Callable(), hits)
	assert_int(p.size()).is_equal(2)  # 상한 2: 가까운 둘 (100, 200)
	assert_vector(p[0]["pos"]).is_equal(Vector2(0, 100))
	assert_float(float(p[0]["delay"])).is_equal_approx(0.15, 0.001)
	assert_vector(p[0]["dir"]).is_equal(Vector2.DOWN)
	assert_vector(p[1]["pos"]).is_equal(Vector2(0, -200))
	assert_float(float(p[1]["delay"])).is_equal_approx(0.25, 0.001)
	assert_int(FxBeatPlay.plan(_seq([b]), 0, Vector2.ZERO, Vector2.UP, 200.0).size()).is_equal(0)  # 맞은 적이 없으면 없음


## 풀린 적이 섞여도 hits_of가 그 적만 건너뛴다 (담아 둔 값 캐스트 전에 확인).
func test_hits_of_skips_freed_enemy() -> void:
	var a: Node2D = auto_free(Node2D.new())
	var b := Node2D.new()
	b.free()
	assert_int(FxBeatPlay.hits_of([a, b], 0.2).size()).is_equal(1)
## 끌려오는 적 (광개토 뇌진격 당기기): hits_of가 적을 같이 넘기고, plan이 그 적을 터질 때 따라가도록 넘긴다.
func test_targets_carry_node_to_follow_pulled_enemy() -> void:
	var en: Node2D = auto_free(Node2D.new())
	en.position = Vector2(0, 150)
	var hits := FxBeatPlay.hits_of([en], 0.3)
	assert_object(hits[0]["node"]).is_same(en)
	var b := FxBeat.new()
	b.place = FxBeat.Place.TARGETS
	b.over_tex = PlaceholderTexture2D.new()
	b.count_by_stage = PackedInt32Array([1, 1, 1, 1, 1])
	var p := FxBeatPlay.plan(_seq([b]), 0, Vector2.ZERO, Vector2.UP, 200.0, Callable(), hits)
	assert_object(p[0]["node"]).is_same(en)
	assert_float(float(p[0]["delay"])).is_equal_approx(0.3, 0.001)


## 꺾은 선 위 연출 (세종 성좌진): 길은 점을 차례로 잇고, 끝은 마지막 점.
func test_chain_path_walks_points_in_order() -> void:
	var pts := PackedVector2Array([Vector2.ZERO, Vector2(100, 0), Vector2(100, 100)])
	assert_vector(ChainBeats.at(pts, 0.0)).is_equal(Vector2.ZERO)
	assert_vector(ChainBeats.at(pts, 0.25)).is_equal(Vector2(50, 0))
	assert_vector(ChainBeats.at(pts, 0.75)).is_equal(Vector2(100, 50))
	assert_vector(ChainBeats.at(pts, 1.0)).is_equal(Vector2(100, 100))


## 세종 세 기술(유성·성좌진·해시계)은 같은 짜인 연출 한 장, 정음진은 아직 없음 (사용자 가/나 결정 뒤). 금·보라 호 없음.
func test_sejong_beats_wired_without_gold_or_purple() -> void:
	var h: HeroData = load("res://data/heroes/sejong.tres")
	for s in [h.kit.dash, h.kit.charge, h.kit.counter]:
		assert_object(s.fx_beats).is_not_null()
	assert_object(h.kit.tap.fx_beats).is_null()
	for b in h.kit.dash.fx_beats.beats:
		if b.is_over():
			var c: Color = b.over_color
			assert_bool(c.h > 0.69 and c.h < 0.89).is_false()  # 보라 아님
			assert_float(c.s).is_less(0.2)  # 금빛 아님 (은빛: 채도 낮음)
