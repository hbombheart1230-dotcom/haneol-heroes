extends GdUnitTestSuite
## 그려진 기술 이펙트 (아이콘·GPT 그림): 강화 단계에 따라 커지고 겹이 늘고 고리가 붙는다.

const HEROES := ["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"]


func after_test() -> void:
	Feedback.instance = null


func _decal(level_layers: int = 1) -> SkillVfxData:
	var d := SkillVfxData.new()
	d.decal = PlaceholderTexture2D.new()
	d.decal_layers = level_layers
	return d


func test_level_math() -> void:
	var d := _decal()
	d.count = 10
	assert_float(d.size_mult(0)).is_equal(1.0)
	assert_float(d.size_mult(3)).is_equal_approx(1.0 + d.level_size * 3, 0.001)
	assert_float(d.size_mult(99)).is_equal(d.size_mult(d.max_level))
	assert_int(d.count_for(4)).is_greater(d.count_for(0))
	assert_int(d.layers_for(d.flourish_level)).is_equal(d.decal_layers + 1)
	d.glow = 0.5
	assert_float(d.glow_for(3)).is_greater(d.glow_for(0))


func test_higher_level_is_bigger_and_layered_with_ring() -> void:
	var v: VfxDecals = auto_free(VfxDecals.new())
	var d := _decal()
	v.burst(d, Vector2.ZERO, Vector2.ZERO, 0)
	assert_int(v.count()).is_equal(1)
	assert_int(v.ring_count()).is_equal(0)
	var small: float = v._items[0]["size"]
	v.burst(d, Vector2.ZERO, Vector2.ZERO, d.ring_level)
	assert_int(v.count()).is_equal(1 + d.layers_for(d.ring_level))
	assert_int(v.ring_count()).is_equal(1)
	assert_float(float(v._items[1]["size"])).is_greater(small)
	v.step(10.0)
	assert_int(v.count()).is_equal(0)
	assert_int(v.ring_count()).is_equal(0)


func test_cap_and_no_decal() -> void:
	var v: VfxDecals = auto_free(VfxDecals.new())
	for i in 100:
		v.burst(_decal(2), Vector2.ZERO)
	assert_int(v.count()).is_equal(v.feel.max_decals)
	v.burst(SkillVfxData.new(), Vector2.ZERO)  # 그림 없는 데이터는 무시
	v.burst(null, Vector2.ZERO)
	assert_int(v.count()).is_equal(v.feel.max_decals)


func test_align_and_upright() -> void:
	var v: VfxDecals = auto_free(VfxDecals.new())
	var d := _decal()
	d.decal_align = true
	d.decal_angle_deg = 90.0
	v.burst(d, Vector2.ZERO, Vector2.RIGHT)
	assert_float(float(v._items[0]["rot"])).is_equal_approx(-PI * 0.5, 0.001)
	var u := _decal()
	u.decal_upright = true
	v.burst(u, Vector2.ZERO, Vector2.RIGHT)
	assert_float(float(v._items[1]["rot"])).is_equal(0.0)


func test_major_upgrades_count_more() -> void:
	for id in HEROES:
		var pool: UpgradePool = load("res://data/upgrades/%s_major.tres" % id)
		for u in pool.upgrades:
			assert_int(u.vfx_level_gain).override_failure_message("%s %s" % [id, u.id]).is_greater_equal(1)  # 패 v4: 큰 변형도 패 한 장


func test_every_skill_has_a_painted_effect() -> void:
	for id in HEROES:
		var h: HeroData = load("res://data/heroes/%s.tres" % id)
		for slot in ["tap", "dash", "charge", "counter"]:
			var d: SkillDef = h.kit.get(slot)
			if d == null:
				continue
			var painted := (d.vfx_impact and (d.vfx_impact.decal or d.vfx_impact.strip)) 				or (d.vfx_cast and d.vfx_cast.decal) or (d is JeongeumSkill and (d as JeongeumSkill).glyphs != "") or (d is HaeilSkill and (d as HaeilSkill).wave_art != null) or (d is BladeStormSkill and (d as BladeStormSkill).look != null and (d as BladeStormSkill).look.streak_tex != null) or (d is QuakeSkill and (((d as QuakeSkill).fan != null and (d as QuakeSkill).fan.art != null) or ((d as QuakeSkill).ring_crack != null and (d as QuakeSkill).ring_crack.art != null) or ((d as QuakeSkill).earth != null and (d as QuakeSkill).earth.crack_tex != null))) or (d is ConquerorSkill and (d as ConquerorSkill).stamp_vfx != null) or (d is ConstellationSkill and (d as ConstellationSkill).fall_art != null)  # 광개토 금 가르기 (12-09 부채, 12-14 둘레, 12-18 지진 갈라짐 QuakeEarthFx); 성좌진 떨어지는 별 그림 + 맞음은 코드 붓 빛살 (StarRayFx, 12-20 늘 켬)
			assert_bool(painted).override_failure_message("%s %s" % [id, slot]).is_true()


func test_feedback_routes_to_decals() -> void:
	var f: Feedback = auto_free(Feedback.new())
	f.camera = auto_free(Camera2D.new())
	add_child(f.camera)
	f.fx = auto_free(FxLayer.new())
	add_child(f.fx)
	f.sfx_enabled = false
	add_child(f)
	Feedback.vfx_burst(_decal(), Vector2.ZERO, Vector2.ZERO, 0)
	assert_int(f.decals.count()).is_equal(1)


func test_flourish_rings_are_capped() -> void:
	var v: VfxDecals = auto_free(VfxDecals.new())
	var d := _decal()
	for i in 30:
		v.burst(d, Vector2.ZERO, Vector2.ZERO, d.ring_level)
	assert_int(v.ring_count()).is_equal(v.feel.max_flourish_rings)


func test_strip_unrolls_along_path_and_expires() -> void:
	var v: VfxDecals = auto_free(VfxDecals.new())
	v.strip(PlaceholderTexture2D.new(), Vector2.ZERO, Vector2(300, 0), 100.0, 0.5, 0.1)
	v.strip(PlaceholderTexture2D.new(), Vector2.ZERO, Vector2.ZERO, 100.0, 0.5, 0.1)  # 길이 0은 무시
	v.strip(null, Vector2.ZERO, Vector2(300, 0), 100.0, 0.5, 0.1)
	assert_int(v.strip_count()).is_equal(1)
	v.step(0.6)
	assert_int(v.strip_count()).is_equal(0)
	for i in 40:
		v.strip(PlaceholderTexture2D.new(), Vector2.ZERO, Vector2(300, 0), 100.0, 5.0, 0.1)
	assert_int(v.strip_count()).is_equal(v.feel.max_strips)


func test_line_skills_use_strips_not_circles() -> void:
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var gw: HeroData = load("res://data/heroes/gwanggaeto.tres")
	var sa: HeroData = load("res://data/heroes/shin_saimdang.tres")
	for d in [yi.kit.dash, gw.kit.dash, sa.kit.dash]:
		assert_object(d.vfx_impact.strip).override_failure_message(String(d.id)).is_not_null()
		assert_object(d.vfx_impact.decal).override_failure_message(String(d.id)).is_null()
	assert_object(yi.kit.charge.look.streak_tex).is_not_null()  # 칼바람 칼줄 붓 그림 (12-08)
	assert_object(yi.kit.charge.finish_wave).is_not_null()  # 끝 해일 물결 그림
	var sj: HeroData = load("res://data/heroes/sejong.tres")
	assert_bool((sj.kit.tap as JeongeumSkill).glyphs.length() > 0).is_true()  # 정음진 몸은 도는 글자 (12-15 '나': 자모 원판 뺌)
	assert_object(sj.kit.dash.fall_art).is_not_null()  # 유성이 떨어진다
	assert_object(sa.kit.tap.vfx_impact.decal).is_not_null()  # 초충: 문 자리 꽃잎


func test_meteor_falls_then_explodes() -> void:
	var fx: FxLayer = auto_free(FxLayer.new())
	fx.add_fall(PlaceholderTexture2D.new(), Vector2(300, -600), Vector2.ZERO, 0.3, 200.0, 135.0)
	assert_str(String(fx._fx[0]["kind"])).is_equal("fall")
	fx.add_fall(null, Vector2.ZERO, Vector2.ONE, 0.3, 200.0)
	assert_int(fx._fx.size()).is_equal(1)


## 기술 하나가 쓰는 그림들 (그림·띠·탄·떨어지는 그림·고리 그림).
func _skill_arts(d: SkillDef) -> Array:
	var out := []
	for v in [d.vfx_cast, d.vfx_impact]:
		if v and v.decal:
			out.append(v.decal)
		if v and v.strip:
			out.append(v.strip)
	for prop in ["shower_vfx", "star_burst_vfx"]:  # 기술이 따로 쥔 터짐 (세종 성좌진 유성우·북두칠성)
		var v: SkillVfxData = d.get(prop) if prop in d else null
		if v and v.decal:
			out.append(v.decal)
	for prop in ["wave_art", "fall_art", "ring_art"]:
		if prop in d and d.get(prop):
			out.append(d.get(prop))
	return out


func test_no_two_skills_or_dodge_share_an_image() -> void:
	for id in HEROES:
		var h: HeroData = load("res://data/heroes/%s.tres" % id)
		var owner := {}
		for slot in ["tap", "dash", "charge", "counter"]:
			var d: SkillDef = h.kit.get(slot)
			if d == null:
				continue
			for t in _skill_arts(d):
				var path := (t as Texture2D).resource_path
				assert_bool(owner.has(path) and owner[path] != slot) 					.override_failure_message("%s: %s used by %s and %s" % [id, path, owner.get(path, ""), slot]).is_false()
				owner[path] = slot
		var ds := h.dash_style
		assert_object(ds.path_strip).override_failure_message(id + " dodge trail").is_not_null()
		assert_bool(owner.has(ds.path_strip.resource_path)).override_failure_message(id + " dodge reuses a skill image").is_false()


## 끊김 12-18: 빈 층은 다시 그리지 않고, 다 사라진 뒤엔 한 번만 지운다 (그림은 그대로).
func test_redraw_only_while_busy_then_clear_once() -> void:
	var n: Node2D = auto_free(Node2D.new())
	var draws := [0]
	n.draw.connect(func() -> void: draws[0] += 1)
	add_child(n)
	await await_idle_frame()
	draws[0] = 0
	VfxDecals.redraw_if(n, true)
	await await_idle_frame()
	assert_int(draws[0]).is_equal(1)
	VfxDecals.redraw_if(n, false)  # 방금 비었다 → 지우는 한 번
	await await_idle_frame()
	assert_int(draws[0]).is_equal(2)
	for i in 3:
		VfxDecals.redraw_if(n, false)  # 계속 빔 → 안 그림
		await await_idle_frame()
	assert_int(draws[0]).is_equal(2)


## 빈 VfxDecals는 매 틱 _draw를 부르지 않는다; 그림이 나오면 그린다.
func test_empty_decals_skip_draw() -> void:
	var v: VfxDecals = auto_free(VfxDecals.new())
	add_child(v)
	await await_idle_frame()
	v._process(0.016)
	await await_idle_frame()
	var draws := [0]
	v.draw.connect(func() -> void: draws[0] += 1)
	for i in 3:
		v._process(0.016)
		await await_idle_frame()
	assert_int(draws[0]).is_equal(0)
	v.burst(_decal(), Vector2.ZERO, Vector2.ZERO, 0)
	v._process(0.016)
	await await_idle_frame()
	assert_int(draws[0]).is_greater_equal(1)  # 제 _process도 돈다


## 칠함 앞머리는 그림 제 가운데에서 잰다: 묶음 그림의 한 칸을 UV 가운데로 재면 앞머리가 직선처럼 잘랐다 (12-26 청록 고리).
## 그 칸이 정말 묶음 한쪽에 있는 그림(칼3)이 있고, 셰이더는 네모의 꼭짓점(가운데 0)으로 잰다.
func test_reveal_front_starts_at_the_middle_of_an_atlas_cell() -> void:
	var cell := MoveVfxTable.data().vfx(&"칼3").decal as AtlasTexture
	assert_object(cell).is_not_null()
	var mid := cell.region.get_center() / cell.atlas.get_size()
	assert_float(mid.distance_to(Vector2(0.5, 0.5))).is_greater(0.2)
	var code := (load("res://shaders/ink_decal.gdshader") as Shader).code
	assert_str(code).contains("from_mid = sign(VERTEX)")
	assert_str(code).contains("float r = length(from_mid)")


## 묶음 그림의 한 칸은 감기지 않고, 일렁임은 칸 크기만큼만 (칸 밖으로 밀리면 테두리에서 곧게 잘린다). 한 장짜리 그림은 그대로.
func test_atlas_cell_is_not_twisted_out_of_its_cell() -> void:
	var v := MoveVfxTable.data().vfx(&"칼3").duplicate() as SkillVfxData
	v.twist = 0.6
	v.flicker = 0.8
	assert_float(v.cell_share()).is_equal_approx(0.25, 0.001)
	assert_that(v.ink_color(1.0, 0.5)).is_equal(VfxRamp.pack(1.0, 0.2, 0.0, 0.5, v.ramp))
	v.decal = InkNoise.texture()
	assert_float(v.cell_share()).is_equal(1.0)
	assert_that(v.ink_color(1.0, 0.5)).is_equal(VfxRamp.pack(1.0, 0.8, 0.6, 0.5, v.ramp))
