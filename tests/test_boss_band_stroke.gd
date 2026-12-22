extends GdUnitTestSuite
## 대장 띠 공격의 붓 한 획 (12-22 모양 바꾸기, 사용자 승인): 묵포공 덮치기·갈로한 활 뒤 찌르기·구루시마 뱃칼 찌르기.
## 획의 끝·폭 = 판정 띠, 0.35초 안, 영웅 뒤. 옛 청록 사슬 띠·보라 터짐은 안 나오고, 원소를 빌리는 정예·중장은 그대로.

const BOSS := {
	"mukpo": ["res://data/vfx/enemy/mukpo_fx.tres", EnemyAttackData.Kind.CHARGE, 300.0, 110.0],
	"galohan": ["res://data/vfx/enemy/galohan_fx.tres", EnemyAttackData.Kind.THRUST, 640.0, 90.0],
	"kurushima": ["res://data/vfx/enemy/kurushima_fx.tres", EnemyAttackData.Kind.THRUST, 320.0, 110.0],
}


func _atk(kind: int, length: float, width: float) -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = kind
	d.length = length
	d.width = width
	return d


func test_band_is_one_stroke_to_hit_edge() -> void:
	var parent: Node2D = auto_free(Node2D.new())
	add_child(parent)
	for id: String in BOSS:
		var c: Array = BOSS[id]
		var fx := load(c[0]) as EnemyFxSet
		var d := _atk(c[1], c[2], c[3])
		var s := BossElementFx.own_band(fx, d)
		assert_object(s).override_failure_message(id).is_not_null()
		assert_float(s.life()).override_failure_message(id).is_less_equal(0.351)
		assert_bool(s.under_bodies).is_true()
		var f := ElementStrokeFx.band(parent, s, Vector2(10, 20), Vector2.RIGHT, d.length, d.width)
		assert_vector(f.global_position + f.point(0.0)).is_equal_approx(Vector2(10, 20), Vector2(0.5, 0.5))
		assert_vector(f.global_position + f.point(1.0)).is_equal_approx(Vector2(10.0 + d.length, 20), Vector2(0.5, 0.5))
		assert_float(f.width * maxf(s.grow, 1.0)).is_less_equal(d.width + 0.01)
		assert_bool(BossElementFx.no_mark(fx, d)).override_failure_message(id).is_true()
		assert_object(EnemyAttackFx.pick(d, fx, EnemyFxSet.Slot.STRIKE)).override_failure_message(id).is_null()
		assert_object(EnemyAttackFx.pick(d, fx, EnemyFxSet.Slot.IMPACT)).override_failure_message(id).is_null()


## 원소를 빌리는 벌(제 element 없음)과, 돌진 칸이 따로 있는 갈로한 말 돌진은 예전 그대로.
func test_borrowers_and_own_charge_unchanged() -> void:
	var borrow := EnemyFxSet.new()
	borrow.stage_element = true
	var was := EnemyFxSet.stage_now
	EnemyFxSet.stage_now = load("res://data/vfx/element/mukpo_bees.tres")
	assert_object(BossElementFx.own_band(borrow, _atk(EnemyAttackData.Kind.CHARGE, 300.0, 110.0))).is_null()
	assert_bool(BossElementFx.no_mark(borrow, _atk(EnemyAttackData.Kind.THRUST, 300.0, 110.0))).is_false()
	EnemyFxSet.stage_now = was
	var galo := load("res://data/vfx/enemy/galohan_fx.tres") as EnemyFxSet
	assert_object(BossElementFx.own_band(galo, _atk(EnemyAttackData.Kind.CHARGE, 300.0, 100.0))).is_null()
