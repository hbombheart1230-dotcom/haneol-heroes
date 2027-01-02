extends GdUnitTestSuite
## 효과 손질 12-17 '새로' (광개토 효과·세종 효과): 그림만 바뀐다 — 띠 빛(벽력돌파·성좌진 선), 단계 모양(뇌진격·정복자·해시계),
## 정음진 큰 글자·금빛 번짐·보이기만 하는 겹 고리. 판정·피해 값은 그대로.

const GW := "res://data/heroes/gwanggaeto.tres"
const SJ := "res://data/heroes/sejong.tres"


func before_test() -> void:
	SkillGrowthData.top_open = true


func after_test() -> void:
	SkillGrowthData.top_open = false


func test_strip_light_grows_by_stage() -> void:
	var sl := (load(GW) as HeroData).kit.dash.vfx_impact.strip_light
	assert_object(sl).is_not_null()
	assert_int(sl.bolt_count(1)).is_less(sl.bolt_count(9))
	assert_float(sl.band_k(9)).is_greater(sl.band_k(1))
	assert_float(sl.core_alpha(9)).is_greater(sl.core_alpha(1))
	assert_bool(GrowthStep.on(sl.end_bolt_from_stage, 6)).is_true()
	assert_bool(GrowthStep.on(sl.end_bolt_from_stage, 3)).is_false()


## 띠: 단계 값이 남고(빛 세기용), 판정 폭에 단계 띠 배율이 곱해지고, 그을린 길이 먹 그림자 층에 한 장.
func test_decals_strip_keeps_level_widens_and_scorches() -> void:
	var d: SkillVfxData = (load(GW) as HeroData).kit.dash.vfx_impact
	var dec: VfxDecals = auto_free(VfxDecals.new())
	var before := dec.ink_shadow._items.size()
	dec.strip_for(d, Vector2.ZERO, Vector2(0, -300), 9, 150.0)
	assert_int(dec.strip_count()).is_equal(1)
	assert_int(int(dec._strips[0]["level"])).is_equal(9)
	assert_float(float(dec._strips[0]["w"])).is_equal_approx(150.0 * d.strip_light.band_k(9), 0.01)
	assert_int(dec.ink_shadow._items.size()).is_greater(before)


func test_strip_progress_reveals_then_fades() -> void:
	var s := {"a": Vector2.ZERO, "b": Vector2(100, 0), "t": 0.1, "reveal": 0.2, "life": 1.0}
	var p := StripLight.progress(s)
	assert_float(p.x).is_equal_approx(50.0, 0.01)
	assert_float(p.z).is_equal_approx(0.9, 0.001)


## 금빛 번짐: 다 써지는 순간 가장 밝고 잔잔해짐, 차례 불빛이 닿은 글자만 더 밝다, 안 써진 글자는 빛 없음.
func test_glyph_bloom_flash_rest_and_chase() -> void:
	var flash := GlyphBloom.strength(1.0, 0.0, 0, 6, 3.0, 0.45, 0.25, 0.0)
	var later := GlyphBloom.strength(1.0, 2.0, 0, 6, 3.0, 0.45, 0.25, 0.0)
	assert_float(flash).is_equal_approx(1.0, 0.001)
	assert_float(later).is_equal_approx(0.45, 0.01)
	var lit := GlyphBloom.strength(1.0, 2.0, 2, 6, 2.0, 0.45, 0.25, 0.6)
	var dark := GlyphBloom.strength(1.0, 2.0, 5, 6, 2.0, 0.45, 0.25, 0.6)
	assert_float(lit).is_greater(dark)
	assert_float(GlyphBloom.strength(0.0, -1.0, 0, 6, 0.0, 0.45, 0.25, 0.6)).is_equal(0.0)


## 겹 고리는 가운데 고리가 끝나면 같이 지워진다 (겹침 상한 무리에 들지 않음).
func test_echo_rings_go_with_inner() -> void:
	var inner: OrbitGlyphs = OrbitGlyphs.new()
	var echo: OrbitGlyphs = OrbitGlyphs.new()
	echo.show_only = true
	add_child(inner)
	add_child(echo)
	inner.echoes.append(echo)
	assert_bool(echo.is_in_group(OrbitGlyphs.GROUP)).is_false()
	inner.end_now()
	await get_tree().process_frame
	assert_bool(is_instance_valid(echo)).is_false()


func test_jeongeum_new_values() -> void:
	var j := (load(SJ) as HeroData).kit.tap as JeongeumSkill
	assert_float(j.glyph_scale).is_equal_approx(0.525, 0.001)  # 12-21 사용자 21 폰 "글자 크기 1.2배" — 0.4375 × 1.2 (그림만, 고리 자리는 band_glyph_scale)
	assert_float(j.band_glyph_scale).is_equal_approx(0.875, 0.001)  # 띠 줄 자리는 예전 크기로 잰다 (줄 수·자리 그대로)
	assert_float(j.bloom.a).is_greater(0.0)
	assert_float(j.band_gap).is_greater(0.0)
	assert_int(GrowthStep.n(j.echo_rings_by_stage, 1, 0)).is_equal(1)  # 1단계 띠 2줄
	assert_int(GrowthStep.n(j.echo_rings_by_stage, 3, 0)).is_equal(1)  # 2단계 2겹 (12-20 겹 사이 64px: 3겹은 3단계부터)
	assert_int(GrowthStep.n(j.echo_rings_by_stage, 6, 0)).is_equal(2)  # 3단계 3줄
	assert_int(GrowthStep.n(j.echo_rings_by_stage, 9, 0)).is_equal(2)  # 4단계 3겹
	assert_float(j.band_outer_spacing).is_equal_approx(j.band_spacing / 0.8, 0.01)  # 바깥 겹 글자 −20% (사용자 12-20)
	assert_int(j.band_offsets(3).size()).is_equal(2)  # 3겹이 들어감


## 글자 띠: 줄은 radius를 가운데로 안팎에 고르게, 그림 글자를 촘촘히 늘려도 판정 점 수는 원래 글자 수.
func test_band_keeps_hit_points() -> void:
	var j := (load(SJ) as HeroData).kit.tap as JeongeumSkill
	assert_bool(j.band_same_spin).is_false()  # 20.15 겹 고리처럼 번갈아 돎 (사용자 12-20 '비율 맞춰 겹쌓고')
	assert_float(j.band_spacing / (OrbitGlyphs.GLYPH_PX * j.band_glyph_scale)).is_between(1.1, 1.4)  # 20.15 글자 간격:띠 크기 비율 (그림 글자는 12-21에 반으로)
	var half := OrbitGlyphs.GLYPH_PX * j.band_glyph_scale * 0.5
	for rows in [2, 3, 4]:
		var offs := j.band_offsets(rows)
		assert_int(offs.size()).is_less_equal(rows - 1)
		for d in offs:  # 줄은 띠 자리 안에만 (가운데 적을 덮지 않고, 너무 멀리 나가지 않게)
			assert_float(j.radius + d - half).is_greater_equal(j.band_clear)
			assert_float(d + half).is_less_equal(j.band_reach)
			for e in offs:  # 줄 사이는 비운다 (글자가 겹치지 않게)
				if e != d:
					assert_float(absf(e - d)).is_greater_equal(half * 2.0)
	assert_int(j.band_offsets(2).size()).is_equal(1)
	assert_float(j.radius - half).is_greater_equal(j.band_clear)  # 판정 겹도 가운데 적 둘레 45px 비움 (메인 12-20 '꼭 지켜')
	var o: OrbitGlyphs = auto_free(OrbitGlyphs.new())
	o.radius = j.radius
	j._band_row(o, j.glyphs, 0.0, 0)
	assert_int(o.arcs).is_equal(0)  # 한 바퀴 고르게, 똑바로 선 글자 (20.15 모양)
	assert_int(o.glyphs.length()).is_greater(j.glyphs.length())  # 작은 글자 → 같은 비율이면 한 겹에 글자가 더
	assert_int(o.glyph_positions().size()).is_equal(j.glyphs.length())  # 판정 점은 그대로
	for p in o.glyph_positions():
		assert_float(p.length()).is_equal_approx(j.radius, 0.01)  # 판정 반경 그대로 (그림만 draw_offset)


## 해시계: 어느 단계든 온 판과 바늘 (패 v4: 패 0장도 26에서 보던 모습, 맞는 자리가 온 원), 3단계부터 눈금 번쩍.
func test_sundial_stage_shapes() -> void:
	var d: SkillVfxData = (load(SJ) as HeroData).kit.counter.vfx_impact
	for level: int in [0, 1, 3]:
		var pc: VfxPieces = auto_free(VfxPieces.new())
		pc.pieces(d, Vector2.ZERO, Vector2.UP, level, 400.0)
		assert_float(float(pc._sets[-1]["share"])).is_equal(1.0)
		assert_int(pc._hands.size()).is_equal(1)
		VfxPieces.hands_n = 5  # 거듭 쓸기: 바늘이 고르게 벌어져 함께 돈다
		pc._hands.clear()
		pc.pieces(d, Vector2.ZERO, Vector2.UP, level, 400.0)
		VfxPieces.hands_n = 1
		assert_int(pc._hands.size()).is_equal(5)
		assert_float(float(pc._hands[1]["start"]) - float(pc._hands[0]["start"])).is_equal_approx(TAU / 5.0, 0.001)
	assert_bool(GrowthStep.on(d.tick_from_stage, 3)).is_false()
	assert_bool(GrowthStep.on(d.tick_from_stage, 6)).is_true()
	assert_object(d.stage_look).is_null()  # 단계 꾸밈은 판을 가려 뺐다 (40)
	assert_bool(d.band_open).is_true()


func test_constellation_has_link_light() -> void:
	var c := (load(SJ) as HeroData).kit.charge as ConstellationSkill
	assert_object(c.link_light).is_not_null()
	assert_object(c.link_light.link.strip_light).is_not_null()



## 12-21 사용자 '정음진 도는 게 빠르다' (메인 B안): 가운데 판정 고리 3.2 → 1.9 rad/s, 바깥·띠 줄도 같은 비율. 맞는 간격 hit_interval 0.5 그대로.
func test_jeongeum_spin_slower() -> void:
	var j := (load("res://data/heroes/sejong.tres") as HeroData).kit.tap as JeongeumSkill
	assert_float(j.spin).is_equal_approx(1.9, 0.001)
	assert_float(j.hit_interval).is_equal_approx(0.5, 0.001)
