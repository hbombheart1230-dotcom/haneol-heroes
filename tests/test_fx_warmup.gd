extends GdUnitTestSuite
## 효과 예열 (FxWarmup): 데이터에서 자동으로 모으고, 처음 쓸 때 하던 일을 미리 하고, 그리기 한 번 뒤 사라진다.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func after_test() -> void:
	TextWarmCache.enabled = false
	FxWarmup.enabled = true
	FxWarmup.skip = PackedStringArray()


func _hero(id: String) -> HeroData:
	return load("res://data/heroes/%s.tres" % id)


func _stage(id: String) -> StageTheme:
	return load("res://data/stages/%s.tres" % id)


## 영웅 기술 넷의 효과(SkillVfxData)와 이름이 다 모인다.
func test_collects_every_skill_effect_and_name() -> void:
	for id in HEROES:
		var h := _hero(id)
		var found := FxWarmup.collect([h])
		for def in [h.kit.tap, h.kit.dash, h.kit.charge, h.kit.counter]:
			assert_bool(found["words"].has(String(def.display_name))).is_true()
			for v in [def.vfx_cast, def.vfx_hit, def.vfx_impact]:
				if v:
					assert_bool(found["vfx"].has(v)).override_failure_message("%s %s" % [id, def.id]).is_true()
		assert_bool(found["textures"].is_empty()).is_false()


## 새 기술·효과가 생겨도 손으로 목록을 고치지 않는다: 기술을 바꾸면 그 효과가 모인다.
func test_new_skill_is_picked_up_from_data() -> void:
	var h := _hero("gwanggaeto").duplicate(true) as HeroData
	var v := SkillVfxData.new()
	var tex := GradientTexture2D.new()
	v.decal = tex
	var def := h.kit.tap.duplicate() as SkillDef
	def.display_name = "새 기술"
	def.vfx_impact = v
	h.kit = h.kit.duplicate() as SkillKit
	h.kit.tap = def
	var found := FxWarmup.collect([h])
	assert_bool(found["vfx"].has(v)).is_true()
	assert_bool(found["textures"].has(tex)).is_true()
	assert_bool(found["words"].has("새 기술")).is_true()


## 무대 적(물결·정예·보스)의 그림도 모인다. 몸 그림(SpriteFrames)은 장면이 그리므로 빼고, 같은 자원은 한 번만.
func test_stage_enemies_collected_once_without_body_sheets() -> void:
	var st := _stage("hansan_1592")
	var found := FxWarmup.collect([st, st])
	assert_bool(found["textures"].is_empty()).is_false()
	var ids := {}
	for t in found["textures"]:
		assert_bool(t is NoiseTexture2D).is_false()
		assert_bool(ids.has(t.get_instance_id())).is_false()
		ids[t.get_instance_id()] = true


## 시트 이름 규칙 (<이름>_sheet + <이름>_sheet_grid)이면 탄 시트도 자른다.
func test_projectile_sheet_convention() -> void:
	var def := HaeilSkill.new()
	var img := Image.create_empty(8, 4, false, Image.FORMAT_RGBA8)
	def.wave_sheet = ImageTexture.create_from_image(img)
	def.wave_sheet_grid = Vector2i(2, 1)
	var found := FxWarmup.collect([def])
	assert_int(found["sheets"].size()).is_equal(1)
	FxWarmup.prepare(found)
	assert_int(VfxSheets.frames(def.wave_sheet, 2, 1).size()).is_equal(2)


## 미리 만들기: 입자 그림 모양 전부, 물결 잡음 재질.
func test_prepare_builds_shapes_and_flow_material() -> void:
	FxWarmup.prepare(FxWarmup.collect([_hero("sejong")]))
	for shape in SkillVfxData.Shape.values():
		assert_bool(VfxTextures._cache.has(shape)).is_true()
	assert_object(Projectile._flow_mat).is_not_null()


## 시작점: 영웅·무대와 늦게 불러오던 효과 설정들.
func test_roots_include_lazy_feel_data() -> void:
	var r := FxWarmup.roots(_hero("sejong"), _stage("gyeongbokgung_1433"))
	assert_bool(r.has(SkillHitFeelData.get_default())).is_true()
	assert_bool(r.has(DeathStyleData.get_default())).is_true()
	assert_bool(r.has(RangedFeelData.get_default())).is_true()
	assert_bool(FxWarmup.roots(null, null).has(null)).is_false()


## 모든 시험은 저장 파일을 읽지도 쓰지도 않는다 (TextWarmCache 시험만 켠다).
func before_test() -> void:
	TextWarmCache.enabled = false


## 그리기 한 번: 재질 갈래마다 자식 하나, 거의 투명, frames프레임 뒤 스스로 사라진다.
func test_layer_draws_then_frees_itself() -> void:
	var holder: Node2D = auto_free(Node2D.new())
	add_child(holder)
	var found := FxWarmup.run(holder, _hero("yi_sun_sin"), _stage("hansan_1592"))
	assert_bool(found.is_empty()).is_false()
	var layer: FxWarmupLayer = null
	var sv: SubViewport = holder.get_children().filter(func(c: Node) -> bool: return c is SubViewport)[0]  # 숨은 예열 화면 (32): 본 화면에 안 보인다
	assert_int(sv.size.x).is_less_equal(FxWarmup.SIZE_PX)
	assert_bool(sv.transparent_bg).is_true()
	for c in sv.get_children():
		if c is FxWarmupLayer:
			layer = c
	assert_object(layer).is_not_null()
	assert_int(layer.flow_per_frame).is_equal(1)  # 셰이더는 한 틀에 하나씩 (끊김 37)
	for i in 500:
		if layer._flow_i == layer.flow.size() and layer._reveal.is_empty():
			break
		var was := layer._flow_i
		layer._process(0.016)
		assert_int(layer._flow_i - was).is_less_equal(1)
	assert_int(layer._flow_i).is_equal(layer.flow.size())
	var bursts := layer.get_children().filter(func(c: Node) -> bool: return c is InkBurstParticles).size()
	assert_int(bursts).is_equal(2)  # 먹 튀김 입자 두 갈래 (휘두를 때·맞을 때, 12-16); 꽃잎은 사임당 판만 (아래)
	assert_int(layer.get_child_count() - bursts - layer.flow.size()).is_equal(FxWarmupLayer.materials(String(layer.hero_id)).size())  # 그림 없이 그리는 효과 셰이더는 이 판이 쓰는 만큼 자식이 더 (12-23, 평타 획도 그 자료)
	assert_float(layer.modulate.a).is_less(0.05)
	for i in layer.frames + 2:
		layer._process(0.016)
	assert_bool(layer.is_queued_for_deletion() or sv.is_queued_for_deletion()).is_true()
	assert_bool(sv.is_queued_for_deletion()).is_true()  # 화면째 지운다


## 세종: 작은 먹 방울·별 부스러기 재질도 데운다 (12-16 붓 연출).
func test_sejong_warms_its_dots_and_flecks() -> void:
	var holder: Node2D = auto_free(Node2D.new())
	add_child(holder)
	FxWarmup.run(holder, _hero("sejong"), null)
	var layer: FxWarmupLayer = holder.get_children().filter(func(c: Node) -> bool: return c is SubViewport)[0].get_child(0)
	assert_int(layer.get_children().filter(func(c: Node) -> bool: return c is InkBurstParticles).size()).is_equal(4)


## 사임당: 꽃잎 튀김 그림도 데운다 (12-16 붓 연출) — 두 갈래 + 꽃잎.
func test_saimdang_warms_its_petal() -> void:
	var holder: Node2D = auto_free(Node2D.new())
	add_child(holder)
	FxWarmup.run(holder, _hero("shin_saimdang"), null)
	var layer: FxWarmupLayer = holder.get_children().filter(func(c: Node) -> bool: return c is SubViewport)[0].get_child(0)
	assert_int(layer.get_children().filter(func(c: Node) -> bool: return c is InkBurstParticles).size()).is_equal(3)


## 판 시작 글 예열 목록에 크기 0 글이 없다 (있으면 그릴 때 글꼴 엔진 오류 줄 → 내보내기 관문 SCRIPT ERROR 0 깨짐, 12-17).
func test_warm_texts_all_have_size() -> void:
	for pair in [["yi_sun_sin", "hansan_1592"], ["shin_saimdang", "chochungdo"], ["sejong", "gyeongbokgung_1433"], ["gwanggaeto", "manchuria_395"]]:
		for t: Array in FxWarmup.warm_texts(_hero(pair[0]), _stage(pair[1]), 330.0):
			assert_int(int(t[2])).override_failure_message("%s %s" % [pair[1], t[1]]).is_greater(0)


## 꺼 두면 아무것도 하지 않는다 (측정 도구의 전/후 비교).
func test_disabled_does_nothing() -> void:
	FxWarmup.enabled = false
	var holder: Node2D = auto_free(Node2D.new())
	add_child(holder)
	assert_bool(FxWarmup.run(holder, _hero("yi_sun_sin"), null).is_empty()).is_true()
	assert_int(holder.get_child_count()).is_equal(0)


## 처음 쓸 때 load()하는 설정 자원(const PATH)이 자동으로 모이고, 예열 뒤 판 내내 쥐어 캐시에 남는다 (싸우는 중 load 0).
func test_lazy_paths_collected_and_kept() -> void:
	var paths := FxWarmup.lazy_paths()
	assert_bool(paths.has("res://data/combat/ranged_telegraph.tres")).is_true()
	assert_bool(paths.has("res://data/combat/volley_feel.tres")).is_true()
	FxWarmup.roots(_hero("yi_sun_sin"), null)
	for p in paths:
		assert_bool(ResourceLoader.has_cached(p)).is_true()


## 글은 프레임마다 글자 수 상한으로 나눠 그린다 (판 시작 한 틀에 글자판 그리기가 몰리지 않게, 끊김 12-08): 조각을 이으면 원래 글,
## 묶음마다 상한 이하, 층은 묶음을 다 그릴 때까지 산다.
func test_layer_spreads_text_over_frames() -> void:
	var font := UiStyle.BODY_FONT
	var list: Array = [[font, "가나다라마바사아자차카타파하", 24, 5], [font, "0123456789", 32, 6], [font, "짧", 22, 0]]
	var per := 5
	var out := FxWarmupLayer.chunks(list, per)
	var joined := {}
	for ch: Array in out:
		var n := 0
		for t: Array in ch:
			n += String(t[1]).length()
			var key := "%d/%d" % [t[2], t[3]]
			joined[key] = String(joined.get(key, "")) + String(t[1])
		assert_int(n).is_less_equal(per)
	assert_str(joined["24/5"]).is_equal("가나다라마바사아자차카타파하")
	assert_str(joined["32/6"]).is_equal("0123456789")
	assert_str(joined["22/0"]).is_equal("짧")
	assert_int(out.size()).is_equal(5)  # 14 + 10 + 1 = 25글자 / 5
	var holder: Node2D = auto_free(Node2D.new())
	add_child(holder)
	var layer := FxWarmupLayer.new()
	layer.texts = list
	holder.add_child(layer)
	assert_int(layer.frames).is_greater_equal(FxWarmupLayer.chunks(list, FxWarmupLayer.TEXT_CHARS_PER_FRAME).size() + 1)


## 실제 프레임으로: 층이 사라지기 전에 글 묶음을 모두 그린다 (그리기가 프레임에 몰려 합쳐져도 묶음 수보다 그리기가 많다).
func test_layer_draws_every_chunk_before_leaving() -> void:
	var holder: Node2D = auto_free(Node2D.new())
	add_child(holder)
	var layer := FxWarmupLayer.new()
	var long := ""
	for i in 200:
		long += char(0xAC00 + i)
	layer.texts = [[UiStyle.BODY_FONT, long, 24, 5]]
	holder.add_child(layer)
	var need := FxWarmupLayer.chunks(layer.texts, FxWarmupLayer.TEXT_CHARS_PER_FRAME).size()
	var seen := 0
	for i in layer.frames + 10:
		if not is_instance_valid(layer):
			break
		seen = maxi(seen, layer._chunk_i)
		await get_tree().process_frame
	assert_bool(is_instance_valid(layer)).is_false()
	assert_int(seen).is_equal(need)


## 원정 판: 불려 올 영웅과 부르기 기술을 같은 예열에 (첫 부르기 멈칫 12-10). 자기 전장이면 없음. skip "extra"면 뺀다 (측정 전).
func test_summoned_hero_joins_the_warmup() -> void:
	var hs: Array = []
	for id in HEROES:
		hs.append(_hero(id))
	var roots := HomeSummonRules.warm_roots(hs, _hero("sejong"), &"hansan_1592")
	assert_int(roots.size()).is_equal(2)
	assert_str(String((roots[0] as HeroData).id)).is_equal("yi_sun_sin")
	assert_bool(HomeSummonRules.warm_roots(hs, _hero("yi_sun_sin"), &"hansan_1592").is_empty()).is_true()
	var holder: Node2D = auto_free(Node2D.new())
	add_child(holder)
	var yi_charge := String((roots[0] as HeroData).kit.charge.display_name)
	assert_bool(FxWarmup.run(holder, _hero("sejong"), null, roots)["words"].has(yi_charge)).is_true()
	FxWarmup.skip = PackedStringArray(["extra"])
	assert_bool(FxWarmup.run(holder, _hero("sejong"), null, roots)["words"].has(yi_charge)).is_false()


## 그림 없이 그리는 효과의 셰이더도 판 시작에 데운다 — 그 대장이 나오는 무대에서만 (12-23).
func test_flow_shaders_are_warmed_only_where_used() -> void:
	var soda: Array = FxWarmup.collect([_stage("tsushima_1419")])["flow"]
	assert_array(soda).contains([FlowRibbonFx.SHADER, FlowFlames.SHADER, PowderJarFx.JAR])  # 쓸기, 불길 바닥, 던지는 옹기 (30)
	assert_array(soda).contains([FlowBurstFx.SHADER])  # 착지 흙먼지 (12-24)
	assert_array(FxWarmup.collect([load("res://data/vfx/flow/soda_floor.tres"), load("res://data/vfx/flow/soda_jar.tres")])["flow"]).contains([FlowFlames.SHADER, FlowBurstFx.SHADER])
	assert_array(FxWarmup.collect([_stage("hansan_1592")])["flow"]).contains_exactly_in_any_order([FlowFlames.SHADER, BossHitFx.JET, BladeCutFx.SHADER])  # 필살에 맞은 영웅을 휩싸는 것 (모든 대장), 중장의 맞는 순간과 벤 자국 (30)
	assert_array(FxWarmup.collect([load("res://data/vfx/flow/galdahap_axe_mix.tres")])["flow"]).contains([FlowRibbonFx.SHADER, FlowPieceFx.SHADER])
	var layer := FxWarmupLayer.new()
	assert_array(soda).contains([ChainLinks.SHADER])  # 쇠사슬 올가미 (37)
	soda = soda.filter(func(s: Shader) -> bool: return s not in [BossHitFx.JET, ChainLinks.SHADER])  # 이 둘은 그물째 데운다 (BossHitFx.warm, ChainLinks.warm)
	layer.flow = soda
	var before := FxWarmupLayer.materials(String(layer.hero_id)).size()
	add_child(layer)
	assert_int(layer.get_children().filter(func(c: Node) -> bool: return c is Node2D and (c as Node2D).material is ShaderMaterial and soda.has(((c as Node2D).material as ShaderMaterial).shader)).size()).is_equal(soda.size())
	assert_int(layer.get_child_count()).is_greater_equal(before + soda.size())
	layer.free()


## 도끼가 가른 땅(33)은 갈로한이 나오는 판에서만 데운다.
func test_axe_split_warms_only_for_galohan() -> void:
	assert_array(FxWarmup.collect([_stage("hansan_1592")])["flow"]).not_contains([AxeSplitFx.SHADER])
	var galo: Array = FxWarmup.collect([load("res://data/enemies/boss_general.tres")])["flow"]
	assert_array(galo).contains([AxeSplitFx.SHADER])
	var layer := FxWarmupLayer.new()
	layer.flow = [AxeSplitFx.SHADER]
	add_child(layer)
	assert_int(layer.get_children().filter(func(c: Node) -> bool: return c is AxeSplitFx).size()).is_equal(1)
	layer.free()


## 읽기 고리를 끊으려고 처음 쓸 때 읽게 바꾼 넷 (30)도 판 시작에 읽어 둔다: 싸우는 중 처음 읽지 않게.
func test_cycle_breaking_loads_are_warmed_at_start() -> void:
	var paths := FxWarmup.lazy_paths()
	for p: String in [FarAnswers.DUST_PATH, CommanderKit.DATA_PATH, FoePairs.DATA_PATH, ZoneHop.DEFAULT_FEEL_PATH]:
		assert_bool(paths.has(p)).override_failure_message(p).is_true()


## 영웅 전용 셰이더는 그 영웅 판에서만 데운다 (32 시작 멈칫): 순신·세종은 31과 같은 재질 수, 재질은 한 프레임에 몇 개씩 나눠 그린다.
func test_hero_only_materials_and_waves() -> void:
	var shaders := func(h: String) -> Array:
		return FxWarmupLayer.materials(h).filter(func(m: Variant) -> bool: return m is ShaderMaterial).map(func(m: ShaderMaterial) -> Shader: return m.shader)
	var all: int = FxWarmupLayer.materials().size()
	assert_int(FxWarmupLayer.materials("yi_sun_sin").size()).is_equal(all - 4)
	assert_int(FxWarmupLayer.materials("sejong").size()).is_equal(all - 5)  # 순신 물결 획 셰이더도 뺀다 (37)
	assert_array(shaders.call("yi_sun_sin")).contains([YiBowStroke.WAVE])
	assert_array(shaders.call("gwanggaeto")).not_contains([YiBowStroke.WAVE])
	assert_array(shaders.call("gwanggaeto")).contains([DeepSealFx.LIVE_SOIL, ConquerorSealFx.SHADER])
	assert_array(shaders.call("gwanggaeto")).not_contains([SaInkPathFx.GROW])
	assert_array(shaders.call("shin_saimdang")).contains([ScrollBloomFx.BLOOM, SaInkPathFx.GROW])
	assert_array(shaders.call("shin_saimdang")).not_contains([DeepSealFx.LIVE_SOIL, ConquerorSealFx.SHADER])
	for h in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:  # 첫 적 등장에 처음 쓰이는 예고 셰이더 (12-29)
		assert_array(shaders.call(h)).contains([TellOwnBody.SHADER])
	var layer := FxWarmupLayer.new()
	layer.hero_id = "shin_saimdang"
	add_child(layer)
	var last := 0
	for c in layer.get_children():
		if c.has_meta(&"wave"):
			last = maxi(last, int(c.get_meta(&"wave")))
	assert_int(last).is_greater(0)  # 재질이 한 틀에 몰리지 않는다
	assert_int(layer.frames).is_greater_equal(last + layer._full + 2)  # 마지막 물결도 끝까지 그리고 비운다
	layer.free()


## 글 목록 저장 (32 시작 멈칫): 저장한 목록 = 새로 센 목록 (네 영웅), 두 번째는 읽어 오고, 깨진 파일·다른 열쇠에서는 다시 센다.
func test_text_warm_cache_round_trip() -> void:
	TextWarmCache.enabled = true
	TextWarmCache.dir = "user://tw_cache_test"
	for old in DirAccess.get_files_at(TextWarmCache.dir):  # 앞 판 남은 것 비움
		DirAccess.remove_absolute(TextWarmCache.dir + "/" + old)
	for pair: Array in [["yi_sun_sin", "hansan_1592"], ["sejong", "tsushima_1419"], ["gwanggaeto", "manchuria_395"], ["shin_saimdang", "chochungdo"]]:
		var h := _hero(pair[0])
		var st := _stage(pair[1])
		var fresh := TextWarm.texts(h, st, 720.0)
		var before := TextWarmCache.hits
		var first := TextWarmCache.texts(h, st, 720.0)  # 처음: 세고 적는다
		assert_int(TextWarmCache.hits).is_equal(before)
		var second := TextWarmCache.texts(h, st, 720.0)  # 두 번째: 읽는다
		assert_int(TextWarmCache.hits).is_equal(before + 1)
		assert_int(second.size()).is_equal(fresh.size())
		for i in fresh.size():
			assert_array(second[i]).is_equal(fresh[i])
		assert_int(first.size()).is_equal(fresh.size())
	var h0 := _hero("yi_sun_sin")
	var s0 := _stage("hansan_1592")
	var n := TextWarm.texts(h0, s0, 720.0).size()
	var wide := TextWarmCache.hits  # 다른 폭 = 다른 열쇠
	TextWarmCache.texts(h0, s0, 360.0)
	assert_int(TextWarmCache.hits).is_equal(wide)
	assert_str(TextWarmCache.key_of(h0, s0, 720.0)).is_not_empty()
	var files := DirAccess.get_files_at(TextWarmCache.dir).size()  # 글 지문이 바뀌면 (새 열쇠) 다시 세고 같은 파일을 덮어쓴다: 파일 수 그대로
	var k0 := TextWarmCache.key_of(h0, s0, 720.0)
	var hits0 := TextWarmCache.hits
	assert_object(TextWarmCache.load_rows(k0 + "x")).is_null()
	assert_bool(TextWarmCache.save_rows(k0 + "x", TextWarm.texts(h0, s0, 720.0))).is_true()
	assert_int(DirAccess.get_files_at(TextWarmCache.dir).size()).is_equal(files)
	assert_object(TextWarmCache.load_rows(k0)).is_null()  # 옛 열쇠는 이제 안 맞는다
	assert_int(TextWarmCache.hits).is_equal(hits0)
	TextWarmCache.texts(h0, s0, 720.0)  # 원래 열쇠로 되돌려 다시 적는다 (아래 깨진 파일 시험이 이어진다)
	var f := FileAccess.open(TextWarmCache.file_of(TextWarmCache.key_of(h0, s0, 720.0)), FileAccess.WRITE)  # 깨진 파일
	f.store_string("not a variant")
	f.close()
	var after := TextWarmCache.hits
	assert_int(TextWarmCache.texts(h0, s0, 720.0).size()).is_equal(n)
	assert_int(TextWarmCache.hits).is_equal(after)  # 읽기 실패 → 센다
	TextWarmCache.texts(h0, s0, 720.0)  # 깨진 파일을 덮어 쓴 뒤에는 다시 읽힌다
	assert_int(TextWarmCache.hits).is_equal(after + 1)
	for old in DirAccess.get_files_at(TextWarmCache.dir):
		DirAccess.remove_absolute(TextWarmCache.dir + "/" + old)
	TextWarmCache.dir = TextWarmCache.DIR


## 숨은 예열 화면의 글꼴 배율은 본 화면과 같다 (글자판은 배율마다 따로: 폰은 canvas_items 늘이기라 1보다 큼).
func test_hidden_view_uses_main_oversampling() -> void:
	var holder: Node2D = auto_free(Node2D.new())
	add_child(holder)
	FxWarmup.run(holder, _hero("yi_sun_sin"), null)
	var sv: SubViewport = holder.get_children().filter(func(c: Node) -> bool: return c is SubViewport)[0]
	assert_float(sv.oversampling_override).is_equal_approx(holder.get_viewport().get_oversampling(), 0.0001)


## 원정에서 불려 올 영웅의 전용 셰이더도 데운다.
func test_extra_hero_materials() -> void:
	var base := FxWarmupLayer.materials("yi_sun_sin").size()
	assert_int(FxWarmupLayer.materials("yi_sun_sin", PackedStringArray(["gwanggaeto"])).size()).is_equal(base + 2)  # 옛 흙 + 옥새 새김
	assert_int(FxWarmupLayer.materials("yi_sun_sin", PackedStringArray(["shin_saimdang"])).size()).is_equal(base + 2)  # 두루마리 번짐 + 붓길


## 열쇠에는 패 글 말고 나머지 글(기술 이름·물결 제목…)도 들어간다: 영웅이 다르면 열쇠가 다르다.
func test_cache_key_covers_non_card_texts() -> void:
	var k1 := TextWarmCache.key_of(_hero("yi_sun_sin"), _stage("hansan_1592"), 720.0)
	var k2 := TextWarmCache.key_of(_hero("yi_sun_sin"), _stage("hansan_1592"), 720.0)
	assert_str(k1).is_equal(k2)
	assert_str(k1).is_not_equal(TextWarmCache.key_of(_hero("sejong"), _stage("hansan_1592"), 720.0))
