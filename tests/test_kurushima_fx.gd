extends GdUnitTestSuite
## 명량 구루시마 기술 효과 세트 (12-13): 제 붓 그림 아틀라스 (울돌목 소용돌이·포탄 터짐·갈고리 사슬·물보라 칼). 겉모습만.

const BOSS := "res://data/enemies/myeongnyang_kurushima.tres"
const SET := "res://data/vfx/enemy/kurushima_fx.tres"
const CANNON := "res://data/vfx/enemy/kurushima_cannon.tres"
const KIND := EnemyAttackData.Kind
const SLOT := EnemyFxSet.Slot


func _attack(id: String) -> EnemyAttackData:
	var boss := load(BOSS) as EnemyData
	for p in boss.patterns:
		if p and p.resource_name == id:
			return p
	return null


## 갈고리·찌르기는 사슬 띠, 부채꼴은 물보라 칼, 함성 기술(내려찍기 꼴)은 소용돌이 예고 + 포탄 터짐.
func test_set_uses_own_atlas_per_skill_shape() -> void:
	var fx := load(SET) as EnemyFxSet
	var atlas := load("res://assets/vfx/enemy/kurushima_fx.png")
	for slot_kind in [[SLOT.STRIKE, KIND.PULL], [SLOT.STRIKE, KIND.THRUST], [SLOT.STRIKE, KIND.CONE], [SLOT.WINDUP, KIND.SLAM], [SLOT.IMPACT, KIND.SLAM]]:
		var v := fx.get_slot(slot_kind[0], slot_kind[1])
		assert_object(v).override_failure_message(str(slot_kind)).is_not_null()
		var tex: AtlasTexture = (v.strip if v.strip else v.decal) as AtlasTexture
		assert_object(tex.atlas).override_failure_message(str(slot_kind)).is_same(atlas)


## 포탄 표시(셋·여섯)는 붓 그림을 몸 위 층에 (갑판이 바닥 층을 덮음), 주황 불똥은 뺌 (빨강 쪽 색 없음).
func test_cannon_marks_draw_brush_burst_on_top() -> void:
	var boss := load(BOSS) as EnemyData
	var cannon := load(CANNON)
	var found := 0
	for a in [_attack("cannon")]:
		if a and a.marks:
			assert_object(a.marks.top_vfx).is_same(cannon)
			assert_object(a.marks.vfx).is_null()
			found += 1
	assert_int(found).is_equal(1)
	var c := (cannon as SkillVfxData)
	assert_bool(c.gold_ring).is_false()
	assert_object(boss.attack_fx).is_same(load(SET))


func test_mark_plays_on_enemy_layer() -> void:
	var fb: Feedback = auto_free(Feedback.new())
	fb.fx = FxLayer.new()
	fb.add_child(fb.fx)
	add_child(fb)
	var m := BossMarkData.new()
	m.radius = 90.0
	EnemyAttackFx.mark(m, Vector2.ZERO, Vector2.RIGHT)  # 그림 없으면 아무것도 안 함
	assert_bool(fb.has_meta(EnemyAttackFx.LAYER_META)).is_false()
	m.top_vfx = load(CANNON)
	EnemyAttackFx.mark(m, Vector2.ZERO, Vector2.RIGHT)
	assert_int(EnemyAttackFx.layer().count()).is_greater_equal(1)
	assert_int(fb.decals.count() if fb.decals else 0).is_equal(0)


## 세기 단계 (시험 스위치 '구루시마 효과' 지금 / 강하게 / 영웅급, 기본 영웅급 — 메인 12-14 "대장 모두 영웅급"): 지금 = 세기 1, 강하게 = hit_boost 1.3,
## 영웅급 = 강하게 + 기술 4개 큰 그림 (뱃칼 물살 초승달·화포 포탄 터짐·뱃전 갈고리 쇠사슬·물때 포격 물기둥). 예고(windup)는 세기 없이 그대로.
func test_grade_default_hero_and_toggle_listed() -> void:
	var fx := load(SET) as EnemyFxSet
	assert_float(fx.hit_boost).is_equal_approx(1.3, 0.001)
	assert_int(fx.grade).is_equal(EnemyFxSet.Grade.HERO)
	assert_object(fx.hero).is_not_null()
	assert_object(fx.hero_mark).is_not_null()
	var found := false
	for it in (load(TestToggles.PATH) as TestTogglesData).items:
		if it["id"] == &"kurushima_fx":
			found = true
			assert_str(it["res"]).is_equal(SET)
			assert_str(String(it["prop"])).is_equal("grade")
			assert_int(int(it["values"][int(it["default"])])).is_equal(EnemyFxSet.Grade.HERO)
			assert_int((it["names"] as Array).size()).is_equal(3)
	assert_bool(found).is_true()


## 단계마다: 지금은 세기 1·영웅 칸 없음, 강하게는 세기만, 영웅급은 영웅 칸·물기둥 (같은 자원을 바꿨다 되돌림).
func test_grade_steps() -> void:
	var fx := load(SET) as EnemyFxSet
	var keep := fx.grade
	var pull := int(EnemyAttackData.Kind.PULL)
	fx.grade = EnemyFxSet.Grade.NOW
	assert_float(fx.boost()).is_equal_approx(1.0, 0.001)
	assert_object(fx.hero_slot(EnemyFxSet.Slot.STRIKE, pull)).is_null()
	fx.grade = EnemyFxSet.Grade.STRONG
	assert_float(fx.boost()).is_equal_approx(1.3, 0.001)
	assert_object(fx.mark_vfx(null)).is_null()
	fx.grade = EnemyFxSet.Grade.HERO
	assert_object(fx.hero_slot(EnemyFxSet.Slot.STRIKE, pull)).is_not_null()
	assert_object(fx.mark_vfx(null)).is_same(fx.hero_mark)
	fx.grade = keep


func test_boosted_is_bigger_layered_and_cached() -> void:
	var v := load(CANNON) as SkillVfxData
	assert_object(EnemyAttackFx.boosted(v, 1.0)).is_same(v)
	var b := EnemyAttackFx.boosted(v, 1.3)
	assert_object(b).is_not_same(v)
	assert_object(EnemyAttackFx.boosted(v, 1.3)).is_same(b)
	assert_float(b.decal_size).is_equal_approx(v.decal_size * 1.3, 0.01)
	assert_int(b.decal_layers).is_equal(maxi(v.decal_layers, 1) + 1)
	assert_bool(b.gold_ring).is_false()
	assert_float(v.decal_size).is_equal_approx(220.0, 0.01)  # 원본 자원은 그대로


## 판정에 맞춘 그림(부채꼴 초승달)은 세기를 올려도 크기 그대로, 겹·빛만 (Codex 12-13 대마도 두목: 판정 밖 영웅을 덮음).
func test_boost_keeps_fitted_crescent_size() -> void:
	var v := load(CANNON) as SkillVfxData
	var b := EnemyAttackFx.boosted(v, 1.3, true)
	assert_float(b.decal_size).is_equal_approx(v.decal_size, 0.01)
	assert_int(b.decal_layers).is_equal(maxi(v.decal_layers, 1) + 1)
	assert_object(b).is_not_same(EnemyAttackFx.boosted(v, 1.3))
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.CONE
	d.radius = 200.0
	var p := EnemyAttackFx.plan(EnemyFxSet.Slot.STRIKE, d, Vector2.ZERO, Vector2(0, 200), Vector2.DOWN)
	assert_bool(bool(p.get("keep_size", false))).is_true()
