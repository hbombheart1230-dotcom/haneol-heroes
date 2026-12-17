extends GdUnitTestSuite
## 순신 효과 새로 (12-17): 스위치 '순신 효과'가 박자 묶음을 바꾸고, 새 판은 예비 → 조이는 박자(×0.75) → 정점 → 자국,
## 단계 3과 4가 모양이 다르며, 새 그림에 빨강·금·보라 빛이 없다. 그림만 (판정 그대로).

const SEQS := ["haeryong_beats_d", "pado_beats_d", "kalbaram_beats_d", "uldolmok_beats"]
const GATE := "res://data/feel/yi_fx_gate.tres"


func _seq(n: String) -> FxBeatSeq:
	return load("res://data/vfx/skill/yi_beats/%s.tres" % n) as FxBeatSeq


func _path(p: float) -> Vector2:
	return Vector2(400.0 * p, 0.0)


func test_gate_swaps_seq() -> void:
	var gate := load(GATE) as FxLookGate
	var was := gate.fresh
	for n in SEQS:
		var s := _seq(n)
		assert_object(s.fresh_seq).is_not_null()
		assert_object(s.gate).is_same(gate)
		gate.fresh = true
		assert_object(s.live()).is_same(s.fresh_seq)
		gate.fresh = false
		assert_object(s.live()).is_same(s)
	gate.fresh = was


func test_gaps_tighten_by_three_quarters() -> void:
	var b := FxBeat.new()
	b.every = 0.1
	b.every_mul = 0.75
	assert_float(b.gap_at(0)).is_equal(0.0)
	assert_float(b.gap_at(1)).is_equal_approx(0.1, 0.0001)
	assert_float(b.gap_at(2) - b.gap_at(1)).is_equal_approx(0.075, 0.0001)
	assert_float(b.gap_at(3) - b.gap_at(2)).is_equal_approx(0.05625, 0.0001)
	b.every_mul = 1.0
	assert_float(b.gap_at(3)).is_equal_approx(0.3, 0.0001)


func test_fresh_has_prep_and_more_at_stage_four() -> void:
	var gate := load(GATE) as FxLookGate
	var was := gate.fresh
	gate.fresh = true
	for n in SEQS:
		var s := _seq(n)
		var p3 := FxBeatPlay.plan(s, 3, Vector2.ZERO, Vector2.RIGHT, 300.0, _path)
		var p4 := FxBeatPlay.plan(s, 4, Vector2.ZERO, Vector2.RIGHT, 300.0, _path)
		assert_int(p4.size()).override_failure_message("%s: 4단계가 3단계보다 박자가 많아야" % n).is_greater(p3.size())
		var prep := p3.filter(func(it: Dictionary) -> bool: return it["phase"] == FxBeat.Phase.PREP and float(it["delay"]) <= 0.2)
		assert_bool(prep.is_empty()).override_failure_message("%s: 예비 없음" % n).is_false()
		var old := FxBeatPlay.plan(s.fresh_seq, 1, Vector2.ZERO, Vector2.RIGHT, 300.0, _path).size()
		gate.fresh = false
		assert_int(FxBeatPlay.plan(s, 1, Vector2.ZERO, Vector2.RIGHT, 300.0, _path).size()).is_less(old)
		gate.fresh = true
	gate.fresh = was


func test_fresh_art_not_red_gold_purple() -> void:
	for n in ["n_gather", "n_pulse", "n_apex", "n_foam", "n_crest", "n_wave"]:
		var v := load("res://data/vfx/skill/yi_beats/fresh/%s.tres" % n) as SkillVfxData
		var h := v.glow_color.h * 360.0
		assert_bool(v.glow_color.s < 0.12 or (h > 160.0 and h < 250.0)).override_failure_message("%s 빛 색 %s" % [n, v.glow_color]).is_true()
		assert_bool(v.gold_ring).is_false()


func test_fresh_dragon_keeps_timing() -> void:
	var d := load("res://data/heroes/ink_dragon/yi_sun_sin.tres") as InkDragonData
	var f := d.fresh_look
	assert_object(f).is_not_null()
	for p in ["sweep_time", "fade_time", "rise", "rise_from", "radius_k", "body_len", "coil_k", "coil_turn", "wobble_px", "wobble_waves"]:
		assert_float(float(f.get(p))).override_failure_message("새 해룡 %s 다름 (판정 시각)" % p).is_equal(float(d.get(p)))
	assert_array(Array(f.extra_by_stage)).is_equal(Array(d.extra_by_stage))
	var gate := load(GATE) as FxLookGate
	var was := gate.fresh
	gate.fresh = true
	assert_object(d.live()).is_same(f)
	gate.fresh = false
	assert_object(d.live()).is_same(d)
	gate.fresh = was
