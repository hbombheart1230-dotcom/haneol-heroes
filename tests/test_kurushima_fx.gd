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
