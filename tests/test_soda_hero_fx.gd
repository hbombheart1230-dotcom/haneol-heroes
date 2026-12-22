extends GdUnitTestSuite
## 대마도 소다 영웅급 기술 효과 (메인 12-13, 12-14 4기술: ① 해적칼 쓸기 먹 연기 부채꼴 · ② 올가미 줄 띠, 기본 영웅급): 간판 '화약 항아리' = 가운데 빈 항아리 조각·화약 연기 고리, 필살 '연막 낙하' = 가운데 빈 먹 연기 고리.
## 빨강(예고 전용)·금색(무력화 전용) 없음, 빛무리 없음. 겉모습만 (판정·시간은 test_boss_* 몫).

const BOSS := "res://data/enemies/tsushima_pirate_chief.tres"
const JAR := "res://data/vfx/enemy/tsushima_jar_ring.tres"
const SMOKE := "res://data/vfx/enemy/tsushima_smoke_ring.tres"
const ART := ["smoke_ring", "jar_ring", "sweep", "snare"]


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


func test_jar_and_smoke_rings_and_names() -> void:
	for id in ["T_jar"]:  # 4기술 (12-14): 항아리 하나 (옛 항아리→돌진 이음은 뺌)
		var d := _attack(id)
		assert_object(d).override_failure_message(id).is_not_null()
		assert_object(d.impact_vfx).is_same(load(JAR))
		assert_str(d.move_name).is_equal("화약 항아리")
		assert_int(d.move_rank).is_equal(EnemyAttackData.MoveRank.SIGNATURE)
	var b := _attack("Beat_smoke_leap")
	assert_object(b.impact_vfx).is_same(load(SMOKE))
	assert_str(b.move_name).is_equal("연막 낙하")
	assert_bool(BossMoveName.is_big_beat(b)).is_true()
	var fx := load("res://data/vfx/enemy/tsushima_fx.tres") as EnemyFxSet
	assert_int(fx.grade).is_equal(EnemyFxSet.Grade.HERO)  # 기본 영웅급 (메인 12-14 '영웅급으로 올려 전부')
	# 12-22 대장 원소 늘 켬: 제 칸 그림이 화약 그림으로 갈아 끼워져 나온다
	assert_str(EnemyAttackFx.pick(_attack("T_jar"), fx, EnemyFxSet.Slot.IMPACT).decal.resource_path).is_equal("res://assets/vfx/enemy/soda/powder/jar_ring.png")
	assert_str(EnemyAttackFx.pick(b, fx, EnemyFxSet.Slot.IMPACT).decal.resource_path).is_equal("res://assets/vfx/enemy/soda/powder/smoke_ring.png")
	assert_object(fx.hero_slot(EnemyFxSet.Slot.STRIKE, int(EnemyAttackData.Kind.CONE))).is_not_null()  # ① 해적칼 쓸기
	assert_object(fx.hero_slot(EnemyFxSet.Slot.STRIKE, int(EnemyAttackData.Kind.THRUST)).strip).is_not_null()  # ② 올가미 줄
	fx.grade = EnemyFxSet.Grade.STRONG
	assert_object(EnemyAttackFx.pick(_attack("T_jar"), fx, EnemyFxSet.Slot.IMPACT)).is_not_same(load(JAR))
	assert_object(fx.hero_slot(EnemyFxSet.Slot.STRIKE, int(EnemyAttackData.Kind.CONE))).is_null()
	fx.grade = EnemyFxSet.Grade.HERO
	assert_int(b.move_rank).is_equal(EnemyAttackData.MoveRank.PILSAL)
	for p in [JAR, SMOKE]:
		var v := load(p) as SkillVfxData
		assert_float(v.decal_size).is_greater_equal(360.0)  # 영웅 기술 그림 크기
		assert_float(v.glow).is_equal(0.0)
		assert_float(v.decal_time).is_less_equal(0.35)  # 맞는 순간만 짧게


func test_art_has_no_red_or_gold_and_hollow() -> void:
	for n in ART:
		var img := (load("res://assets/vfx/enemy/tsushima_hero/%s.png" % n) as Texture2D).get_image()
		img.resize(128, 128)
		var bad := 0
		for y in 128:
			for x in 128:
				var c := img.get_pixel(x, y)
				if c.a < 0.16:
					continue
				if c.r > 0.6 and c.r > c.g * 1.6 and c.r > c.b * 1.4:
					bad += 1  # 빨강
				elif c.r > 0.66 and c.g > 0.47 and c.b < 0.35:
					bad += 1  # 금색
		assert_int(bad).override_failure_message(n).is_equal(0)
		if n in ["sweep", "snare"]:
			continue  # 부채꼴·줄은 가운데가 비지 않아도 됨
		assert_float(img.get_pixel(64, 64).a).override_failure_message(n).is_less(0.05)
		assert_float(img.get_pixel(64 + 24, 64).a).override_failure_message(n).is_less(0.05)
