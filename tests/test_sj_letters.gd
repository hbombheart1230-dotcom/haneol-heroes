extends GdUnitTestSuite
## 정음진 작은 글자 줄 (SjBand, 28): 그물에 스물여덟 자가 획순대로 있고, 사용자가 정한 크기·회전·지속은 그대로며, 박자마다 한 줄만 진해진다.


func _data() -> SjLetterData:
	return load("res://data/vfx/sj_letters.tres") as SjLetterData


func _tap() -> JeongeumSkill:
	return (load("res://data/heroes/sejong.tres") as HeroData).kit.tap as JeongeumSkill


func test_mesh_holds_every_letter_in_stroke_order() -> void:
	var all := "".join(PackedStringArray(JamoStrokes.STROKES.keys()))
	var arr := SjLetterMesh.mesh(SjLetterMesh.letters_of(all)).surface_get_arrays(0)
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var seen := {}
	var last := {}
	for q in uv:
		var li := floori((q.x + 2.0) / 4.0)
		seen[li] = true
		assert_bool(q.y >= float(last.get(li, 0.0)) - 0.0001).override_failure_message("글자 %d 획순" % li).is_true()  # 길 몫은 획순대로 늘기만
		last[li] = q.y
	assert_int(seen.size()).is_equal(JamoStrokes.STROKES.size())
	for li in seen:
		assert_float(last[li]).is_equal_approx(1.0, 0.001)


## 사용자가 정한 것 (장부 12-18~12-21): 크기·겹·빠르기·지속은 그대로, 바꾼 것은 그리는 법과 박자뿐.
func test_user_decided_band_is_untouched() -> void:
	var s := _tap()
	assert_object(s.letters).is_not_null()
	assert_object(s.vfx_hit).is_not_null()  # 맞는 순간의 금빛 불티는 26 그대로
	assert_float(s.glyph_scale).is_equal(0.525)  # 12-21 "반으로 더 줄여" + 폰에서 1.2배
	assert_float(s.spin).is_equal(1.9)
	assert_float(s.duration).is_equal(2.5)
	assert_float(s.band_gap).is_equal(64.0)
	assert_float(s.band_outer_spacing).is_equal(62.5)


func test_one_row_at_a_time_takes_the_beat() -> void:
	for beat in 6:
		var now := beat * 0.5 + 0.01
		var fresh := 0
		for row in 3:
			var ago := SjBand.since(now, 0.5, row, 3)
			if ago >= 0.0 and ago < 0.1:
				fresh += 1
				assert_int(row).is_equal(beat % 3)
		assert_int(fresh).is_equal(1)
	assert_float(SjBand.since(-0.1, 0.5, 0, 3)).is_equal(-1.0)
	assert_float(SjBand.since(0.2, 0.5, 1, 3)).is_equal(-1.0)  # 바깥 줄은 제 차례가 올 때까지


func test_extra_star_turns_back_inside_the_view() -> void:
	var view := Rect2(-270, -480, 540, 960)
	assert_vector(MeteorSkill.extra_spot(Vector2.ZERO, 0, 1, 130.0, Rect2())).is_equal(Vector2(169, 0))  # 화면을 모르면 그대로
	assert_vector(MeteorSkill.extra_spot(Vector2.ZERO, 0, 1, 130.0, view)).is_equal(Vector2(169, 0))
	assert_vector(MeteorSkill.extra_spot(Vector2(150, 0), 0, 1, 130.0, view)).is_equal(Vector2(-19, 0))  # 오른쪽 끝이면 왼쪽으로


## 유성우는 옮기지 않는다: 맞은편 별과 한 자리에 겹쳐 네 별이 셋이 된다 (독립 검토).
func test_many_extra_stars_never_share_a_spot() -> void:
	var view := Rect2(-270, -480, 540, 960)
	for at in [Vector2.ZERO, Vector2(200, 0), Vector2(-240, 300)]:
		for n in [2, 4, 5]:
			var seen: Array[Vector2] = []
			for i in n:
				var p := MeteorSkill.extra_spot(at, i, n, 130.0, view)
				for q in seen:
					assert_float(p.distance_to(q)).is_greater(50.0)
				seen.append(p)


## 줄마다 제 글자만 담은 작은 그물이고, 정음진이 쓰는 묶음은 모두 미리 만든다.
func test_every_row_mesh_is_small_and_warmed() -> void:
	var s := _tap()
	var rows: Array[String] = [s.glyphs, s.glyphs + s.top_plus_text]
	rows.append_array(Array(s.echo_glyphs))
	for r in rows:
		var set_v := SjLetterMesh.letters_of(r)
		assert_bool(_data().warm_rows.has(set_v)).override_failure_message(set_v).is_true()
		assert_int((SjLetterMesh.mesh(set_v).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector2Array).size()).override_failure_message(set_v).is_less(420)


## 작은 글자의 굵기 보탬은 패를 고른 고리만: 0장은 29 그대로 (메인 12-27).
func test_no_card_letters_keep_their_plain_stroke() -> void:
	var look := (load("res://data/heroes/sejong.tres") as HeroData).kit.tap.get("letters") as SjLetterData
	for level: int in [0, SkillRows.level_for(1, 0), SkillRows.level_for(0, 1)]:
		var ring: OrbitGlyphs = auto_free(OrbitGlyphs.new())
		GlyphRows.spread_inner(ring, level)
		var m := SjBand.make(ring, look, "ㄱㄴ", 24.0, 0.0, 0.1, 0.5).material as ShaderMaterial
		var plain: bool = is_equal_approx(float(m.get_shader_parameter("thick")), look.band_thick) and is_equal_approx(float(m.get_shader_parameter("strength")), 0.5)
		assert_bool(plain).is_equal(level == 0)


func _ring(level := SkillRows.level_for(1, 0)) -> OrbitGlyphs:
	var o: OrbitGlyphs = auto_free(OrbitGlyphs.new())
	o.band_look = _data()
	o.glyphs = "ㄱㄴㄷㅁㅅㅇ"
	o.radius = 110.0
	GlyphRows.spread_inner(o, level)
	o.draw_offset = 0.0
	add_child(o)
	o.set_physics_process(false)
	return o


func _swells(o: OrbitGlyphs) -> Array:
	return range(6).map(func(i: int) -> float: return snappedf(o._band.swell(i), 0.01))


func _later(o: OrbitGlyphs, sec: float) -> void:
	for i in ceili(sec * 60.0) + 1:
		o._age += 1.0 / 60.0
		o._show_band()


## 37: 치는 틱에 맞은 적 쪽의 글자만 커지고, 식은 뒤 hit_rest초는 또 맞아도 안 켜진다 (떼). 한가운데 적이면 모든 글자.
## 화면 없는 시험은 MultiMesh 값을 되읽지 못해 크기 셈(swell)을 본다.
func test_letters_swell_where_they_hit() -> void:
	var o := _ring()
	var d := o.band_look
	o._age = 1.0
	o._show_band()
	var foe: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	foe.data = load("res://data/enemies/waegun_soldier.tres")
	add_child(foe)
	foe.set_physics_process(false)
	foe.global_position = o.glyph_positions()[2]
	assert_array(_swells(o)).is_equal([1.0, 1.0, 1.0, 1.0, 1.0, 1.0])
	SjBand.struck(o, foe)
	assert_array(_swells(o)).is_equal([1.0, 1.0, snappedf(1.0 + d.hit_big, 0.01), 1.0, 1.0, 1.0])
	_later(o, d.hit_time)
	assert_array(_swells(o)).is_equal([1.0, 1.0, 1.0, 1.0, 1.0, 1.0])
	foe.global_position = o.global_position
	SjBand.struck(o, foe)  # 가운데: 방금 식은 글자만 쉰다
	var big := snappedf(1.0 + d.hit_big, 0.01)
	assert_array(_swells(o)).is_equal([big, big, 1.0, big, big, big])
	_later(o, d.hit_time + d.hit_rest)
	SjBand.struck(o, foe)
	assert_array(_swells(o)).is_equal([big, big, big, big, big, big])


## 0장 = 29: 쳐도 글자가 안 커지고 첫 타 표도 안 남는다.
func test_no_card_ring_never_swells() -> void:
	var o := _ring(0)
	var foe: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	foe.data = load("res://data/enemies/waegun_soldier.tres")
	add_child(foe)
	foe.set_physics_process(false)
	foe.global_position = o.global_position
	SjBand.struck(o, foe)
	o._age = 1.0
	o._show_band()
	SjBand.struck(o, foe)
	assert_array(_swells(o)).is_equal([1.0, 1.0, 1.0, 1.0, 1.0, 1.0])


## 글자가 써지기 전의 첫 타: 안쪽 줄도 겹 줄도 기다렸다가 다 써지는 때 커진다.
func test_the_first_hit_waits_for_the_letters() -> void:
	var o := _ring()
	var outer := _ring()
	o.echoes.append(outer)
	var foe: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	foe.data = load("res://data/enemies/waegun_soldier.tres")
	add_child(foe)
	foe.set_physics_process(false)
	SjBand.struck(o, foe)
	for r: OrbitGlyphs in [o, outer]:
		r._age = 0.0
		r._show_band()
		var last := 5
		var ready := r._band._pace.x * last + r._band._pace.y
		while r._age + 1.0 / 60.0 < ready:
			r._age += 1.0 / 60.0
			r._show_band()
			assert_float(r._band.swell(last)).is_equal_approx(1.0 + r.band_look.hit_big, 0.001)
		_later(r, r.band_look.hit_time + 0.05)
		assert_float(r._band.swell(last)).is_equal_approx(1.0, 0.001)
