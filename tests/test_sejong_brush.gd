extends GdUnitTestSuite
## 세종 붓 연출 (12-16): 스물여덟 자 획순 붓 글씨(JamoStrokes·GlyphWriter), 고리 글자 붓 글씨, 작은 먹 방울·별 부스러기,
## 해시계 박동 일렁임, 그림 조각 그어짐. 정음진 글자는 금빛 (사용자 12-16 예외), 새 먹·별 부스러기는 금빛 아님.

const SJ := preload("res://data/heroes/sejong.tres")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")

var player: Player


func before_test() -> void:
	for n in get_children():  # 앞 시험의 탄·글씨 노드 (탄은 auto_free가 아니다)
		if n is Projectile or n is GlyphWriter:
			n.free()


func after_test() -> void:
	StrokeReveal.enabled = true
	ImpactExtras.enabled = true


func _ctx() -> SkillContext:
	player = Player.new()
	player.hero = SJ.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(auto_free(player))
	var c := SkillContext.new()
	c.player = player
	c.world = self
	c.projectile_scene = PROJECTILE_SCENE
	c.hit_stop_enabled = false
	c.enemy_source = func() -> Array: return []
	return c


func test_all_twenty_eight_letters_have_strokes() -> void:
	var j := SJ.kit.tap as JeongeumSkill
	for i in j.burst_letters.length():
		var ch := j.burst_letters[i]
		assert_bool(JamoStrokes.has(ch)).override_failure_message(ch).is_true()
		assert_int(JamoStrokes.dots(ch, 0.05, 1.3, 0.6).size()).override_failure_message(ch).is_greater(3)
	for ch in j.glyphs:  # 고리 글자도
		assert_bool(JamoStrokes.has(ch)).override_failure_message(ch).is_true()


func test_stroke_counts_and_order() -> void:
	assert_int(JamoStrokes.stroke_count("ㄱ")).is_equal(1)
	assert_int(JamoStrokes.stroke_count("ㅂ")).is_equal(4)
	assert_int(JamoStrokes.stroke_count("ㅎ")).is_equal(3)
	assert_int(JamoStrokes.stroke_count("ㅊ")).is_equal(4)
	var a := JamoStrokes.dots("ㅏ", 0.05, 1.3, 0.6)  # 내리긋기 먼저 (위에서 시작), 오른 점 획은 나중
	assert_float(a[0].y).is_less(-0.3)
	assert_float(a[a.size() - 1].x).is_greater(0.2)
	var h := JamoStrokes.dots("ㅎ", 0.05, 1.3, 0.6)  # 꼭지 → 가로 → 이응 (맨 위에서 시작)
	assert_float(h[0].y).is_less(-0.4)
	var o := JamoStrokes.dots("ㅇ", 0.05, 1.3, 0.6)  # 이응은 위에서 왼쪽으로
	assert_float(o[0].y).is_less(-0.3)
	assert_float(o[3].x).is_less(0.0)


func test_burst_letters_are_written_then_launched() -> void:
	var c := _ctx()
	var j := player.hero.kit.tap as JeongeumSkill
	assert_object(j.stroke_write).is_not_null()
	j.burst_glyphs = 28
	assert_int(j.burst(c, Vector2(50, 0))).is_equal(28)
	var shots: Array = get_children().filter(func(n: Node) -> bool: return n is Projectile)
	assert_int(shots.size()).is_equal(28)
	for p: Projectile in shots:  # 써지는 동안: 제자리, 숨김, 판정 끔
		assert_float(p.speed).is_equal(0.0)
		assert_bool(p.visible).is_false()
		assert_bool(p.monitoring).is_false()
		assert_float(p.global_position.distance_to(Vector2(50, 0))).is_greater(80.0)
	var w: GlyphWriter = get_children().filter(func(n: Node) -> bool: return n is GlyphWriter)[0]
	assert_int(w.letters.size()).is_equal(28)
	assert_object(w.color).is_equal(UiStyle.GOLD)  # 스물여덟 자도 금빛으로 써진다 (사용자 12-16 예외)
	var go := j.stroke_write.launch_at(28)
	assert_float(go).is_between(0.2, 0.7)
	w._process(go - 0.01)
	assert_float((shots[0] as Projectile).speed).is_equal(0.0)
	w._process(0.02)
	for p: Projectile in shots:
		assert_float(p.speed).is_equal(j.burst_speed)
	await get_tree().process_frame
	assert_bool((shots[0] as Projectile).monitoring).is_true()


func test_burst_without_reveal_flies_at_once() -> void:
	StrokeReveal.enabled = false
	var c := _ctx()
	var j := player.hero.kit.tap as JeongeumSkill
	j.burst_glyphs = 28
	j.burst(c, Vector2.ZERO)
	var shots: Array = get_children().filter(func(n: Node) -> bool: return n is Projectile)
	assert_float((shots[0] as Projectile).speed).is_equal(j.burst_speed)
	assert_bool((shots[0] as Projectile).visible).is_true()
	assert_int(get_children().filter(func(n: Node) -> bool: return n is GlyphWriter).size()).is_equal(0)


func test_writer_draws_one_texture_no_transform() -> void:
	var d: GlyphWriteData = load("res://data/vfx/glyph_write.tres")
	var n: Node2D = auto_free(Node2D.new())
	var got := []
	n.draw.connect(func() -> void:
		got.append(GlyphWriter.draw_letter(n, "ㅂ", Vector2.ZERO, 56.0, 0.5, Color.WHITE, d, false))
		got.append(GlyphWriter.draw_letter(n, "ㅂ", Vector2.ZERO, 56.0, 0.0, Color.WHITE, d, false)))
	add_child(n)
	n.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var all := JamoStrokes.dots("ㅂ", d.spacing, d.press, d.taper).size()
	assert_int(got[0]).is_equal(ceili(all * 0.5))  # 획순 앞쪽 반만
	assert_int(got[1]).is_equal(0)


## 정음진 읽힘 (사용자 20.10 "세종 정음진 좀 안보여"): 글자 밑 옅은 한지 물칠 (밝고 색 적게 — 금빛 아님), 획 조금 굵게, 같은 그림 한 장.
func test_letters_have_pale_hanji_wash_under_them() -> void:
	var d: GlyphWriteData = load("res://data/vfx/glyph_write.tres")
	assert_float(d.wash.a).is_greater(0.3)
	assert_float(d.wash.get_luminance()).is_greater(0.8)
	assert_float(d.wash.s).is_less(0.3)
	assert_float(d.wash_k).is_greater(d.under_k)  # 먹 밑칠보다 넓게
	assert_float(d.thick).is_greater(0.12)
	var n: Node2D = auto_free(Node2D.new())
	var got := []
	n.draw.connect(func() -> void:
		got.append(GlyphWriter.draw_wash(n, "ㅂ", Vector2.ZERO, 56.0, 1.0, d.wash, d))
		got.append(GlyphWriter.draw_wash(n, "ㅂ", Vector2.ZERO, 56.0, 0.0, d.wash, d)))
	add_child(n)
	n.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(got[0]).is_greater(0)
	assert_int(got[1]).is_equal(0)


func test_ring_glyphs_use_brush_strokes() -> void:
	var c := _ctx()
	var j := player.hero.kit.tap as JeongeumSkill
	j.cast(c, 0.0)
	var rings: Array = get_children().filter(func(n: Node) -> bool: return n is OrbitGlyphs)
	assert_object((rings[0] as OrbitGlyphs).stroke_write).is_same(j.stroke_write)


func test_sejong_impact_is_dots_and_flecks_no_swing_no_shock() -> void:
	var d := ImpactExtras.data()
	var h: Dictionary = d.heroes["sejong"]
	assert_bool(h.get("swing", true)).is_false()
	assert_bool(h.get("shock", true)).is_false()
	assert_float(float(h["dot_k"])).is_less(1.0)
	assert_object(d.fleck_tex).is_not_null()
	var fc: Color = h["fleck_color"]
	assert_bool(fc.s < 0.25 and fc.v > 0.8).is_true()  # 흰빛 (금빛 아님)
	var c: Color = h["color"]
	assert_float(c.v).is_less(0.2)  # 먹


func test_sundial_pulse_ripples_once() -> void:
	var c := _ctx()
	var s := player.hero.kit.counter as SundialSkill
	assert_bool(s.pulse_ripple).is_true()
	ImpactExtras.ripple(c, Vector2(10, 0), s.radius)
	var waves: Array = get_children().filter(func(n: Node) -> bool: return n is ShockwaveFx)
	assert_int(waves.size()).is_equal(1)
	assert_float((waves[0] as ShockwaveFx).radius).is_equal(s.radius)
	ImpactExtras.enabled = false
	ImpactExtras.ripple(c, Vector2(10, 0), s.radius)
	assert_int(get_children().filter(func(n: Node) -> bool: return n is ShockwaveFx).size()).is_equal(1)


func test_sejong_skill_art_is_stroke_revealed() -> void:
	assert_bool(StrokeReveal.data().heroes.has("sejong")).is_true()


## 12-17 S20: 글자 조각은 써진 방울 수가 바뀔 때만 다시 그린다 (다 써진 뒤·움직일 때는 그대로 — 스물여덟 자 GDScript 시간).
func test_glyph_ink_redraws_only_while_writing() -> void:
	var d: GlyphWriteData = load("res://data/vfx/glyph_write.tres")
	var g: GlyphInk = auto_free(GlyphInk.new())
	g.ch = "ㅎ"
	g.data = d
	assert_bool(g.set_shown(0.5)).is_true()
	assert_bool(g.set_shown(0.5)).is_false()
	assert_bool(g.set_shown(1.0)).is_true()
	assert_bool(g.set_shown(1.0)).is_false()
	g.show_at(Vector2(30, 40), 1.0, Color(1, 0.8, 0.2, 0.5))  # 옮김·색은 다시 그리지 않음
	assert_bool(g.set_shown(1.0)).is_false()
	assert_vector(g.position).is_equal(Vector2(30, 40))
