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


## 사용자 12-15 A: 몸 위 층에 (순신 기술 그림처럼 또렷이) — 몸을 덮지 않는 것은 시간 단계·가운데 빈 그림·우두머리 몸 비움 몫.
func test_waki_has_hero_set_on_top() -> void:
	var e := load(WAKI) as EnemyData
	var fx := load(SET) as EnemyFxSet
	assert_object(e.attack_fx).is_same(fx)
	assert_bool(fx.art_under_bodies).is_false()
	assert_float(fx.hit_boost).is_equal_approx(1.15, 0.001)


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


## 단계 (사용자 12-15 B, 순신 단계 효과처럼): 본 그림 → 잔향·둘째 그림 → 바닥 자국이 시간 순서로 (0초에 같이 뜨지 않음),
## 마지막 단계(옅어지는 바닥 자국)가 1.4~2.0초에 끝남 — 1.5초까지 보임 (Codex 12-15). 묵직함 > 밝음: 빛 ≤0.25, 한 겹, 먹 그림자, 녹슨 철 먹갈색 (빨강·금·보라 아님).
func test_skills_are_staged_over_time() -> void:
	var fx := load(SET) as EnemyFxSet
	var staged := 0
	for v: SkillVfxData in fx.strike + fx.impact:
		if v == null or not v.has_decal():
			continue
		assert_float(v.glow).is_less_equal(0.25)
		assert_int(v.decal_layers).is_equal(1)
		assert_float(v.decal_time).is_between(0.7, 0.9)
		assert_float(v.ground_time).is_equal(0.0)  # 그림과 같이 뜨는 바닥 자국 없음
		assert_bool(v.has_ink_shadow()).is_true()  # 먹 무게
		assert_float(v.color.h * 360.0).is_between(20.0, 40.0)  # 녹슨 철 먹갈색 (12-15 사용자 '적장 보라 바꿔': 보라는 사임당 몫, 빨강·금 아님)
		assert_float(v.color.s).is_less_equal(0.5)
		assert_float(v.color.r).is_less(0.6)
		if v.stack == null:
			continue
		staged += 1
		var last := 0.0
		var end := v.decal_time
		for i in v.stack.layers.size():
			var d := v.stack.delays[i]
			var g := v.stack.layers[i]
			assert_float(d).is_greater_equal(v.decal_time * 0.4)  # 본 그림이 자리 잡은 뒤
			assert_float(d).is_greater(last)  # 차례로
			last = d
			end = maxf(end, d + maxf(g.decal_time if g.has_decal() else 0.0, g.ground_time))
			assert_float(g.glow).is_less_equal(0.25)
			if g.ground_time > 0.0:
				assert_float(g.ground_color.a).is_less_equal(0.75)
		assert_float(end).is_between(1.4, 2.0)
	assert_int(staged).is_greater_equal(4)
