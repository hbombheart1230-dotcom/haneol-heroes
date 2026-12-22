extends GdUnitTestSuite
## 대장 띠 공격의 붓 한 획 (12-22 모양 바꾸기, 사용자 승인): 묵포공 덮치기·갈로한 활 뒤 찌르기·구루시마 뱃칼 찌르기.
## 획의 끝·폭 = 판정 띠, 0.35초 안, 영웅 뒤. 옛 청록 사슬 띠·보라 터짐은 안 나오고, 원소를 빌리는 정예·중장은 그대로.

const BOSS := {
	"mukpo": ["res://data/vfx/enemy/mukpo_fx.tres", EnemyAttackData.Kind.CHARGE, 300.0, 110.0],
	"limanju": ["res://data/vfx/enemy/limanju_fx.tres", EnemyAttackData.Kind.CHARGE, 620.0, 110.0],
	"jungnim": ["res://data/vfx/enemy/jungnim_fx.tres", EnemyAttackData.Kind.CHARGE, 460.0, 110.0],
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


## 죽림공: 낫 움켜잡기(찌르기)는 제 그림 그대로, 덮치기 양옆 띠는 잎이 띠 안에서만 흩날린다 (고리 아님).
func test_jungnim_leaves_fill_side_bands() -> void:
	var fx := load("res://data/vfx/enemy/jungnim_fx.tres") as EnemyFxSet
	assert_object(BossElementFx.own_band(fx, _atk(EnemyAttackData.Kind.THRUST, 400.0, 80.0))).is_null()
	var m: BossMarkData = null
	for p: EnemyAttackData in (load("res://data/enemies/chochungdo2_mantis.tres") as EnemyData).patterns:
		if p and p.move_name == "뛰어 덮치기":
			m = p.marks
	assert_object(m).is_not_null()
	assert_bool(m.band_fx).is_true()
	assert_object(m.top_vfx).is_null()
	var bits := BandScatterFx.bits(m.band_length, m.band_width, m.scatter_count, m.scatter_size)
	assert_int(bits.size()).is_equal(m.scatter_count)
	var reach := m.scatter_size.x * 0.5
	var left := 0
	for b in bits:
		for at: Vector2 in [b["from"], b["to"]]:
			assert_float(absf(at.x) + reach).is_less_equal(m.band_length * 0.5 + 0.01)
			assert_float(absf(at.y) + reach).is_less_equal(m.band_width * 0.5 + 0.01)
		left += int(((b["from"] as Vector2) + (b["to"] as Vector2)).x < 0.0)  # 날아가는 길의 가운데로 (시작은 일부러 뒤쪽)
	assert_int(left).is_between(12, 28)  # 띠 앞뒤를 고르게
