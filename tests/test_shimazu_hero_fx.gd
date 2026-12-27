extends GdUnitTestSuite
## 시마즈 영웅급 기술 효과 (메인 12-13, 12-14 4기술: ① 칼 베기 쪽빛 먹 부채꼴 · 사지 돌파 고리 + 둘레 말뚝): 돌진은 찢긴 먹 돌파 띠 + 빈 가운데 창·방패 깨짐 고리, '불판자 길'은 빈 가운데 판자 고리.
## 빨강(예고 전용)·금색(무력화 전용) 없음. 이름: 필살 '사지 돌파', 간판 '불판자 길'. 겉모습만 (판정·시간은 test_boss_* 몫).

const BOSS := "res://data/enemies/noryang_shimazu.tres"
const SET := "res://data/vfx/enemy/shimazu_fx.tres"
const PLANKS := "res://data/vfx/enemy/shimazu_planks.tres"
const ART := ["rush_band", "break_ring", "planks_ring", "cut", "siege", "post"]
const SOLID := ["cut", "post"]  # 가운데가 비지 않아도 되는 그림 (부채꼴 베기·둘레 표시 말뚝)
const SIEGE := "res://data/vfx/enemy/shimazu_siege.tres"
const POST := "res://data/vfx/enemy/shimazu_post.tres"
const KIND := EnemyAttackData.Kind
const SLOT := EnemyFxSet.Slot


## 데이터 안의 공격 하나 (sub_resource id로): 우두머리 데이터에 매달린 자원을 따라가며 찾는다.
func _attack(id: String) -> EnemyAttackData:
	var seen := {}
	var todo: Array = [load(BOSS)]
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


func test_hero_grade_charge_art() -> void:
	var fx := load(SET) as EnemyFxSet
	assert_object((load(BOSS) as EnemyData).attack_fx).is_same(fx)
	assert_int(fx.grade).is_equal(EnemyFxSet.Grade.HERO)  # 기본 영웅급 (메인 12-14 '영웅급으로 올려 전부')
	fx.grade = EnemyFxSet.Grade.STRONG
	assert_object(fx.hero_slot(SLOT.STRIKE, int(KIND.CHARGE))).is_null()
	assert_bool(fx.own_allowed(load(PLANKS))).is_false()
	assert_bool(fx.own_allowed(load(SIEGE))).is_false()
	assert_object(fx.mark_vfx(null)).is_null()
	fx.grade = EnemyFxSet.Grade.HERO
	assert_bool(fx.own_allowed(load(PLANKS))).is_true()
	assert_bool(fx.own_allowed(load(SIEGE))).is_true()
	assert_object(fx.mark_vfx(null)).is_same(load(POST))  # 사지 돌파 둘레 표시 6 = 창·방패 말뚝
	assert_object(fx.hero_slot(SLOT.STRIKE, int(KIND.CONE))).is_not_null()  # ① 칼 베기
	var rush := fx.hero_slot(SLOT.STRIKE, int(KIND.CHARGE))
	assert_object(rush).is_not_null()
	assert_object(rush.strip).is_not_null()
	var ring := fx.hero_slot(SLOT.IMPACT, int(KIND.CHARGE))
	assert_object(ring).is_not_null()
	assert_float(ring.decal_size).is_greater_equal(360.0)  # 영웅 기술 그림 크기
	assert_float(ring.glow).is_equal(0.0)  # 빛무리가 붉은 몸 위에서 분홍으로 번지지 않게
	fx.grade = EnemyFxSet.Grade.STRONG
	assert_object(EnemyAttackFx.pick(_attack("S_planks"), fx, SLOT.IMPACT)).is_not_same(load(PLANKS))
	assert_object(EnemyAttackFx.pick(_attack("Beat_break1"), fx, SLOT.IMPACT)).is_not_same(load(SIEGE))
	fx.grade = EnemyFxSet.Grade.HERO
	# 12-22 대장 원소 늘 켬: 제 칸 그림이 불 그림으로 갈아 끼워져 나온다
	assert_str(EnemyAttackFx.pick(_attack("Beat_break1"), fx, SLOT.IMPACT).decal.resource_path).is_equal("res://assets/vfx/enemy/shimazu/fire/siege_ring.png")
	assert_str(EnemyAttackFx.pick(_attack("S_planks"), fx, SLOT.IMPACT).decal.resource_path).is_equal("res://assets/vfx/enemy/shimazu/fire/planks_ring.png")


func test_planks_own_ring_and_names() -> void:
	for id in ["S_planks", "S_planks3"]:
		var d := _attack(id)
		assert_object(d).override_failure_message(id).is_not_null()
		assert_object(d.impact_vfx).is_same(load(PLANKS))
		assert_str(d.move_name).is_equal("불판자 길")
		assert_int(d.move_rank).is_equal(EnemyAttackData.MoveRank.SIGNATURE)
	var b := _attack("Beat_break1")
	assert_bool(BossMoveName.is_big_beat(b)).is_true()  # 필살 이름은 큰 박자 외침 글자 몫
	assert_str(b.move_name).is_equal("사지 돌파")
	assert_int(b.move_rank).is_equal(EnemyAttackData.MoveRank.PILSAL)


func test_art_has_no_red_or_gold_and_hollow_rings() -> void:
	for n in ART:
		var img := (load("res://assets/vfx/enemy/shimazu_hero/%s.png" % n) as Texture2D).get_image()
		var sq := img.get_height() == img.get_width()
		img.resize(128, 128 if sq else 44)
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
		if sq and not SOLID.has(n):  # 고리 가운데(반지름 35% 안)는 비어 영웅이 보임
			assert_float(img.get_pixel(64, 64).a).override_failure_message(n).is_less(0.05)
			assert_float(img.get_pixel(64 + 20, 64).a).override_failure_message(n).is_less(0.05)


func test_every_hero_piece_wears_fire() -> void:  # 12-28 돌진 띠 하나가 빠져 쪽빛 불꽃으로 나와 순신 획과 닮았다
	var hero := load("res://data/vfx/enemy/shimazu_hero_fx.tres") as EnemyFxSet
	var fire := (load(SET) as EnemyFxSet).element
	for v: SkillVfxData in hero.strike + hero.impact + ([hero.phase] as Array[SkillVfxData]):
		if v == null:
			continue
		var w := fire.swap_art(v)
		var art := w.strip if w.strip else w.decal
		assert_str(art.resource_path).contains("/shimazu/fire/")
		if w.count > 0:
			assert_float(w.color.r).is_greater(w.color.b)  # 튀는 조각도 쪽빛 아님
	assert_object(EnemyAttackFx.pick(_rush(), load(SET), SLOT.STRIKE).strip).is_not_null()


func _rush() -> EnemyAttackData:
	for p in (load(BOSS) as EnemyData).patterns:
		if p.kind == KIND.CHARGE:
			return p
	for ph in (load(BOSS) as EnemyData).phases:
		for p in ph.patterns:
			if p.kind == KIND.CHARGE:
				return p
	return null
