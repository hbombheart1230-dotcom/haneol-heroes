extends GdUnitTestSuite
## 순신 효과 새로 (12-17): 스위치 '순신 효과'가 박자 묶음을 바꾸고, 새 판은 예비 → 조이는 박자(×0.75) → 정점 → 자국,
## 단계 3과 4가 모양이 다르며, 새 그림에 빨강·금·보라 빛이 없다. 그림만 (판정 그대로).


var _frame_mode := 0


## 이 묶음은 4타 틀 '지금' 길을 본다 (20.13부터 기본은 정리판 A).
func before_test() -> void:
	_frame_mode = YiFinisherFrame.get_default().mode
	YiFinisherFrame.get_default().mode = YiFinisherFrame.Mode.NOW


func after_test() -> void:
	YiFinisherFrame.get_default().mode = _frame_mode as YiFinisherFrame.Mode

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


func test_fresh_has_prep_and_same_count_by_stage() -> void:
	var gate := load(GATE) as FxLookGate
	var was := gate.fresh
	gate.fresh = true
	for n in SEQS:
		var s := _seq(n)
		var p3 := FxBeatPlay.plan(s, 3, Vector2.ZERO, Vector2.RIGHT, 300.0, _path)
		var p4 := FxBeatPlay.plan(s, 4, Vector2.ZERO, Vector2.RIGHT, 300.0, _path)
		assert_int(p4.size()).override_failure_message("%s: 단계로 박자가 늘지 않아야 (12-18 패 효과 정리)" % n).is_equal(p3.size())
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


## 칼끝 붓 띠 물마루 (12-17 사용자 '흰색 섞어서 파도물결'): 새로 = 흰 물마루 자식 + 안쪽 진한 남색 → 바깥 옅은 남색, 지금 = 없음.
func test_blade_crest_follows_gate() -> void:
	var d := load(BladeTrailFx.PATH) as BladeTrailData
	var f: Dictionary = d.heroes["yi_sun_sin"]["fresh"]
	var inner: Color = f["inner"]
	var outer: Color = f["outer"]
	assert_float(inner.v).is_less(outer.v)  # 안 = 진한 남색, 바깥 = 옅은 남색
	for c in [inner, outer]:
		assert_bool(c.h * 360.0 > 190.0 and c.h * 360.0 < 235.0).override_failure_message("남색 아님 %s" % c).is_true()
	var crest: Color = f["crest_color"]
	assert_float(crest.s).is_less(0.1)  # 흰색은 물마루·물보라 몫만
	var was := BladeTrailFx.enabled
	BladeTrailFx.enabled = true
	var fx := BladeTrailFx.new()
	fx.color = d.heroes["yi_sun_sin"]["color"]
	fx.data = d
	fx._fresh(f)
	assert_object(fx.crest).is_not_null()
	assert_object(fx.crest.spray_tex).is_not_null()
	assert_float(float((f["stroke"] as Dictionary)["crest_w"])).is_greater(0.0)  # 흰 물마루 = 띠 셰이더 가장자리
	var gate := load(GATE) as FxLookGate
	var g := gate.fresh
	gate.fresh = true
	assert_bool(fx.fresh_on()).is_true()
	fx._clock = 1.0
	fx.crest.spray_every = 1
	fx.crest.drop({"tip": Vector2(10, 0), "base": Vector2.ZERO, "t": 0.9})
	assert_int(fx.crest.spray_count()).is_equal(1)
	gate.fresh = false
	assert_bool(fx.fresh_on()).is_false()
	fx.crest.drop({"tip": Vector2(10, 0), "base": Vector2.ZERO, "t": 0.9})
	assert_int(fx.crest.spray_count()).is_equal(1)
	gate.fresh = g
	BladeTrailFx.enabled = was
	fx.free()


## 여러 장 효과 (12-17): 파도격·울돌목·칼바람 원본 묶음이 칸 넘기기 순간을 들고, 스위치 '지금'이면 아무것도 안 건다.
func test_yi_flips_follow_switch() -> void:
	for n: String in ["pado_beats_d", "uldolmok_beats", "kalbaram_beats_d"]:
		var seq := load("res://data/vfx/skill/yi_beats/%s.tres" % n) as FxBeatSeq
		assert_bool(seq.flips.is_empty()).is_false()
		for c: FlipbookCue in seq.flips:
			assert_object(c.flipbook.atlas).is_not_null()
			assert_float(c.flipbook.fps).is_equal(12.0)
			assert_bool(FlipbookFx.cue_on(c, 0) == FlipbookSwitch.is_on()).is_true()


## 해룡참 정점 물 터짐: '여러 장 효과' 새로면 박자 한 점(n_apex)이 비켜 여러 장 그림이 맡는다.
func test_haeryong_apex_yields_to_flipbook() -> void:
	var seq := load("res://data/vfx/skill/yi_beats/haeryong_beats_d.tres") as FxBeatSeq
	var gate := load("res://data/feel/yi_fx_gate.tres") as FxLookGate
	var sw := load("res://data/vfx/flipbook/flipbook_switch.tres")
	var g := gate.fresh
	var on: bool = sw.on
	gate.fresh = true
	sw.on = true
	var with_fb := FxBeatPlay.plan(seq, 1, Vector2.ZERO, Vector2.RIGHT, 300.0).size()
	sw.on = false
	var without := FxBeatPlay.plan(seq, 1, Vector2.ZERO, Vector2.RIGHT, 300.0).size()
	assert_int(with_fb).is_less(without)
	sw.on = on
	gate.fresh = g


## 새로(기본) 해룡참: 정점 여러 장 터짐이 용 머리 길 끝(path(1.0))에 걸린다 — 고정 앞자리가 아니라 (통합 승인 조건 12-17).
func test_haeryong_apex_flip_at_head_path_end() -> void:
	var seq := load("res://data/vfx/skill/yi_beats/haeryong_beats_d.tres") as FxBeatSeq
	var gate := load("res://data/feel/yi_fx_gate.tres") as FxLookGate
	var sw := load("res://data/vfx/flipbook/flipbook_switch.tres")
	var g := gate.fresh
	var on: bool = sw.on
	gate.fresh = true
	sw.on = true
	var head_end := Vector2(-140, 260)  # 용이 옆으로 휘감아 끝난 자리 (앞 방향과 다름)
	var path := func(p: float) -> Vector2: return Vector2(0, 0).lerp(head_end, p)
	var found := false
	for it in FxBeatPlay.plan(seq, 1, Vector2.ZERO, Vector2.RIGHT, 300.0, path):
		var b: FxBeat = it["beat"]
		if b.flip:
			found = true
			assert_vector(it["pos"] as Vector2).is_equal_approx(head_end, Vector2(0.5, 0.5))
			assert_float(float(it["delay"]) + b.flip.flipbook.frame_start(b.flip.flipbook.hit_frames[0])).is_equal_approx(0.36, 0.02)
	assert_bool(found).is_true()
	sw.on = on
	gate.fresh = g


## 통합 조건 (12-18): 새로(기본)에서 실제 tap.cast → 용 머리 길이 그려지고, 정점 여러 장 터짐 하나가 용 머리 길 끝(head.point(1.0))에 선다.
## 본보기: fx-flipbook 3fb5accb test_haeryong_new_burst_at_head_end (헤드리스 타이머가 들쭉날쭉해 박자 시각만 0으로 둔 복제본).
func test_haeryong_cast_burst_at_head_end() -> void:
	GameTime.reset()
	var gate := load("res://data/feel/yi_fx_gate.tres") as FxLookGate
	var g := gate.fresh
	gate.fresh = true
	FlipbookSwitch._d = load("res://data/vfx/flipbook/flipbook_switch.tres") as FlipbookSwitch
	var on := FlipbookSwitch._d.on
	FlipbookSwitch._d.on = true
	var fb := Feedback.new()
	fb.decals = VfxDecals.new()
	add_child(fb.decals)
	var old_fb := Feedback.instance
	Feedback.instance = fb
	var player := Player.new()
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = load("res://data/heroes/yi_sun_sin.tres") as HeroData
	add_child(player)
	player.global_position = Vector2(400, 300)
	player.facing = Vector2.RIGHT
	var e: Enemy = (load("res://scenes/enemy.tscn") as PackedScene).instantiate()
	e.data = load("res://data/enemies/heavy.tres")
	add_child(e)
	e.set_physics_process(false)
	e.global_position = player.global_position + Vector2(0, 120)
	var ctx := SkillContext.new()
	ctx.player = player
	ctx.world = self
	ctx.projectile_scene = load("res://scenes/projectile.tscn")
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return [e]
	var s := (player.hero.kit.tap as HaeryongSkill).duplicate() as HaeryongSkill
	assert_object(s.flip_cue).is_null()  # 터짐은 기술 훅이 아니라 박자에서
	var seq := (s.fx_beats as FxBeatSeq).duplicate() as FxBeatSeq
	var fresh := seq.fresh_seq.duplicate() as FxBeatSeq
	var beats: Array[FxBeat] = []
	for b in fresh.beats:
		if b.flip:
			b = b.duplicate() as FxBeat
			b.at = 0.0  # 타이머 없이 바로 (시각 0.25s는 데이터·plan 시험이 본다)
		beats.append(b)
	fresh.beats = beats
	seq.fresh_seq = fresh
	s.fx_beats = seq
	s.cast(ctx, 0.0)
	var dr: Array = get_children().filter(func(c: Node) -> bool: return c is InkDragonFx)
	assert_int(dr.size()).is_greater_equal(1)
	var head_end := Vector2(400, 300) + (dr[0] as InkDragonFx).point(1.0)
	var fx: Array = get_children().filter(func(c: Node) -> bool: return c is FlipbookFx)
	assert_int(fx.size()).is_equal(1)
	assert_vector((fx[0] as FlipbookFx).global_position).is_equal_approx(head_end, Vector2(1, 1))
	Feedback.instance = old_fb
	for c in get_children():
		if c == player or c == e or c == fb.decals or c is FlipbookFx or c is InkDragonFx or c is FanWaveFx or c is DamageZone:
			remove_child(c)
			c.free()
	fb.free()
	FlipbookSwitch._d.on = on
	gate.fresh = g
	GameTime.reset()
