extends GdUnitTestSuite
## 와키자카 영웅급 기술 효과 (메인 12-13): 기술마다 큰 붓 그림, 몸 아래 바닥 층(영웅 기술 그림처럼), 기본 '강하게'.
## 빨강(예고 전용)·금색(무력화 전용) 없음. 간판 '군기 꽂기' 이름. 겉모습만 (판정·시간은 test_boss_* 몫).

const WAKI := "res://data/enemies/waegun_commander.tres"
const SET := "res://data/vfx/enemy/waki_fx.tres"
const ART := ["slash", "hook_band", "hook_snap", "flag_burst", "flag_ground", "gale_ring", "gale_crescent"]
const KIND := EnemyAttackData.Kind
const SLOT := EnemyFxSet.Slot


## 데이터 안의 공격 하나 (sub_resource id로): 우두머리 데이터에 매달린 자원을 따라가며 찾는다.
func _attack(id: String) -> EnemyAttackData:
	var seen := {}
	var todo: Array = [load(WAKI)]
	while not todo.is_empty():
		var r: Variant = todo.pop_back()
		if r is Array:
			todo.append_array(r)
			continue
		if not (r is Resource) or seen.has(r):
			continue
		seen[r] = true
		if r is EnemyAttackData and (r as Resource).resource_path.ends_with("::" + id):
			return r
		for pr in (r as Resource).get_property_list():
			if pr["usage"] & PROPERTY_USAGE_STORAGE:
				var v: Variant = (r as Resource).get(pr["name"])
				if v is Resource or v is Array:
					todo.append(v)
	return null


func test_waki_has_hero_set_under_bodies() -> void:
	var e := load(WAKI) as EnemyData
	var fx := load(SET) as EnemyFxSet
	assert_object(e.attack_fx).is_same(fx)
	assert_bool(fx.art_under_bodies).is_true()
	assert_float(fx.hit_boost).is_equal_approx(1.3, 0.001)


## 영웅 기술 그림 수준: 크게(400px 넘게), 오래(0.6초 넘게), 겹(맞는 순간 세기가 한 겹 더), 조각 — 영웅 둘레는 덜 빽빽하게 (Codex 12-13 규칙 5).
func test_signature_shapes_are_hero_grade() -> void:
	var fx := load(SET) as EnemyFxSet
	for k in [KIND.SLAM, KIND.SHOCKWAVE, KIND.CONE]:
		var v := fx.get_slot(SLOT.STRIKE, k)
		assert_object(v).override_failure_message(str(k)).is_not_null()
		assert_float(v.decal_size).override_failure_message(str(k)).is_greater_equal(400.0)
		assert_float(v.decal_time).override_failure_message(str(k)).is_greater_equal(0.6)
		assert_int(v.decal_layers).is_greater_equal(1)
		assert_int(v.piece_count).is_between(4, 8)
		assert_bool(v.gold_ring).is_false()
	assert_object(fx.get_slot(SLOT.STRIKE, KIND.PULL).strip).is_not_null()  # 갈고리 쇠사슬 띠


func test_art_has_no_red_or_gold() -> void:
	for n in ART:
		var img := (load("res://assets/vfx/enemy/waki/%s.png" % n) as Texture2D).get_image()
		img.resize(128, 128 if img.get_height() == img.get_width() else 24)
		var bad := 0
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				if c.a < 0.16:
					continue
				if c.r > 0.6 and c.r > c.g * 1.6 and c.r > c.b * 1.4:
					bad += 1  # 빨강
				elif c.r > 0.66 and c.g > 0.47 and c.b < 0.35:
					bad += 1  # 금색
		assert_int(bad).override_failure_message(n).is_equal(0)


func test_flag_is_named_signature() -> void:
	var d := _attack("Boss_flag")
	assert_object(d).is_not_null()
	assert_str(d.move_name).is_equal("군기 꽂기")
	assert_int(d.move_rank).is_equal(EnemyAttackData.MoveRank.SIGNATURE)


## 군기 꽂기 터짐은 영웅 자리(예고 가운데)에 터지니 가운데를 비운다 (영웅이 읽히게, Codex 12-13).
func test_flag_burst_hollow_centre() -> void:
	var img := (load("res://assets/vfx/enemy/waki/flag_burst.png") as Texture2D).get_image()
	img.resize(64, 64)
	assert_float(img.get_pixel(32, 32).a).is_less(0.05)
	assert_float(img.get_pixel(32, 12).a + img.get_pixel(12, 32).a).is_greater(0.3)


## 밝게 (메인 12-13, 사용자 '추천'): 밝은 보라 그림(waki_bright, 흰 심) + 빛 2배 이상. 사용자 12-14 판정 '지금이 낫다, 묵직하고' → 기본은 지금, 밝게는 시험 스위치 선택지로만.
const BRIGHT := "res://data/vfx/enemy/waki_fx_bright.tres"
func _vfx(s: EnemyFxSet) -> Array[SkillVfxData]:
	var out: Array[SkillVfxData] = []
	for p in s.get_property_list():
		var v: Variant = s.get(p["name"])
		if v is SkillVfxData and not out.has(v):
			out.append(v)
		elif v is Array:
			for x: Variant in v:
				if x is SkillVfxData and not out.has(x):
					out.append(x)
	return out


func test_bright_set_is_brighter_than_now() -> void:
	var bright := load(BRIGHT) as EnemyFxSet
	var now := load(SET) as EnemyFxSet
	var g_now := 0.0
	var g_bright := 0.0
	for v: SkillVfxData in _vfx(now):
		g_now += v.glow
	for v: SkillVfxData in _vfx(bright):
		g_bright += v.glow
		if v.decal:
			assert_str(v.decal.resource_path).contains("/waki_bright/")
		if v.glow > 0.0:
			var c := v.glow_color
			assert_float(c.b).override_failure_message("빨강·금색 아님 (보라)").is_greater(c.g)
			assert_float(c.v).is_greater(Color(0.72, 0.38, 0.95).v)
	assert_float(g_bright).is_greater_equal(g_now * 2.0)


func test_bright_art_has_a_white_core_and_no_red() -> void:
	for n: String in ["slash", "hook_snap", "gale_ring", "gale_crescent"]:
		var img := (load("res://assets/vfx/enemy/waki_bright/%s.png" % n) as Texture2D).get_image()
		img.decompress()
		var white := 0
		var red := 0
		for y in range(0, img.get_height(), 8):
			for x in range(0, img.get_width(), 8):
				var c := img.get_pixel(x, y)
				if c.a < 0.5:
					continue
				if c.r > 0.9 and c.g > 0.9 and c.b > 0.9:
					white += 1
				if c.r > 0.6 and c.r > c.b * 1.3 and c.g < 0.5:
					red += 1
		assert_int(white).override_failure_message(n).is_greater(0)
		assert_int(red).override_failure_message(n).is_equal(0)


func test_toggle_compares_now_and_bright() -> void:
	var tt := load("res://data/feel/test_toggles.tres") as TestTogglesData
	var hit := tt.items.filter(func(it: Dictionary) -> bool: return it["id"] == &"waki_fx_look")
	assert_int(hit.size()).is_equal(1)
	assert_array(hit[0]["names"]).contains_exactly(["지금", "밝게"])
	assert_int(hit[0]["default"]).is_equal(0)  # 사용자 12-14: 지금이 기본
	assert_str((hit[0]["values"][0] as Resource).resource_path).is_equal(SET)
	assert_str((hit[0]["values"][1] as Resource).resource_path).is_equal(BRIGHT)
	assert_str((load("res://data/enemies/waegun_commander.tres") as Resource).get("attack_fx").resource_path).is_equal(SET)
