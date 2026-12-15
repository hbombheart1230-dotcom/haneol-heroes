extends GdUnitTestSuite
## 짜인 연출 틀 (FxBeat · FxBeatSeq · FxBeatPlay, 12-15): 순수 계산만 (Feedback 없음).
## 단계는 그림을 키우지 않고 수·새 박자로 늘고, 박자는 시간 순서로 나오며, 길 따라 박자는 머리가 지날 때 터진다.

const ULDOLMOK := "res://data/vfx/skill/yi_beats/uldolmok_beats.tres"
const HAERYONG := "res://data/vfx/skill/yi_beats/haeryong_beats.tres"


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


## 해룡참·울돌목 박자: 단계마다 요소 수가 늘고(크기 대신), 네 마디가 다 있고, 금·빨강 색을 쓰지 않는다 (몸 위 먹 획 색 포함).
func test_haeryong_beats_grow_by_count_and_cover_phases() -> void:
	for path in [HAERYONG, ULDOLMOK]:
		_check_seq(load(path) as FxBeatSeq, path)


func _check_seq(s: FxBeatSeq, name: String) -> void:
	var last := 0
	for st in 5:
		var n := FxBeatPlay.plan(s, st, Vector2.ZERO, Vector2.UP, 200.0).size()
		assert_int(n).override_failure_message("%s 단계 %d" % [name, st]).is_greater(last)
		last = n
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
	assert_int(phases.size()).is_equal(4)


## 몸 위 0.1초 (안 C): 몸 위 박자는 짧고 (≤ 0.15초) 그림 대신 몸 위 층 그림을 쓴다. 울돌목에 하나 이상 있다.
func test_over_body_beats_are_short() -> void:
	var s := load(ULDOLMOK) as FxBeatSeq
	var over := 0
	for it in FxBeatPlay.plan(s, 4, Vector2.ZERO, Vector2.UP, 280.0):
		var b: FxBeat = it["beat"]
		if b.is_over():
			over += 1
			assert_float(b.over_time).is_less_equal(0.15)
			assert_float(b.over_rim).is_greater_equal(0.0)
	assert_int(over).is_greater_equal(1)
