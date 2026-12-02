extends GdUnitTestSuite
## 중간·정예 '한 수' (build/plan/boss_identity_options.md): 전장마다 같은 자리 적이 서로 다른 수를 가진다.

const GUN := "res://data/enemies/waegun_gunner_captain.tres"
const KHITAN_BOW := "res://data/enemies/khitan_bow_captain.tres"
const JURCHEN_BOW := "res://data/enemies/jurchen_bow_captain.tres"
const HOPPER := "res://data/enemies/cc_hopper_captain.tres"


static func _last(first: EnemyAttackData) -> EnemyAttackData:
	var a := first
	while a.follow_up:
		a = a.follow_up
	return a


## 활·총 대장 넷: 같은 3연사 틀이지만 판마다 한 수가 하나씩, 서로 겹치지 않는다.
func test_ranged_captains_each_have_own_move() -> void:
	var gun := load(GUN) as EnemyData
	var kb := load(KHITAN_BOW) as EnemyData
	var jb := load(JURCHEN_BOW) as EnemyData
	var hop := load(HOPPER) as EnemyData
	# 한산: 북 박자 + 쏜 뒤 자리 옮기기
	assert_bool(gun.fire_on_beat).is_true()
	assert_float(gun.behaviour.shift_after_volley).is_greater(0.0)
	# 만주: 첫 발 예고 때 화살 비 표시
	assert_object(kb.patterns[0].marks).is_not_null()
	assert_int(kb.patterns[0].marks.count).is_equal(2)
	# 경복궁: 끝 발이 맞으면 묶임 (느려짐)
	assert_float(_last(jb.patterns[0]).hit_slow).is_less(1.0)
	assert_float(_last(jb.patterns[0]).hit_slow_time).is_greater(0.0)
	# 초충도: 뛰며 쏘기
	assert_int(hop.behaviour.style).is_equal(EnemyBehaviourData.Style.HOP)
	# 서로 겹치지 않음
	for d: EnemyData in [kb, jb, hop]:
		assert_bool(d.behaviour != null and d.behaviour.shift_after_volley > 0.0).is_false()
	for d: EnemyData in [gun, jb, hop]:
		assert_object(d.patterns[0].marks).is_null()
	for d: EnemyData in [gun, kb, hop]:
		assert_float(_last(d.patterns[0]).hit_slow).is_equal(1.0)


## 쏜 뒤 자리 옮기기: 묶음 끝 한 발 회복 동안만 옆으로, 묶음마다 좌우가 바뀐다. 예고·중간 발 회복엔 안 움직인다.
func test_shift_after_volley_sidesteps_and_alternates() -> void:
	var beh := EnemyBehaviourData.new()
	beh.shift_after_volley = 0.9
	var b := EnemyBrain.new(EnemyAIData.new(), beh, 0, false)
	var last := EnemyAttackData.new()
	last.kind = EnemyAttackData.Kind.SHOOT
	var first := EnemyAttackData.new()
	first.kind = EnemyAttackData.Kind.SHOOT
	first.follow_up = last
	var atk := EnemyAttack.new(first)
	atk.state = EnemyAttack.State.RECOVER
	assert_vector(b.busy_dir(atk, Vector2.RIGHT)).is_equal(Vector2.ZERO)  # 중간 발 회복
	atk.data = last
	var s1 := b.busy_dir(atk, Vector2.RIGHT)
	assert_float(absf(s1.y)).is_equal_approx(0.9, 0.001)
	assert_float(s1.x).is_equal_approx(0.0, 0.001)
	assert_vector(b.busy_dir(atk, Vector2.RIGHT)).is_equal(s1)  # 한 회복 안에선 같은 쪽
	atk.state = EnemyAttack.State.WINDUP  # 다음 묶음 예고 (물러나기 없음)
	assert_vector(b.busy_dir(atk, Vector2.RIGHT)).is_equal(Vector2.ZERO)
	atk.state = EnemyAttack.State.RECOVER
	assert_vector(b.busy_dir(atk, Vector2.RIGHT)).is_equal(-s1)  # 다음 묶음은 반대쪽


## 칸이 없으면 지금 그대로 (다른 적 영향 0).
func test_no_shift_without_field() -> void:
	var b := EnemyBrain.new(EnemyAIData.new(), EnemyBehaviourData.new(), 0, false)
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SHOOT
	var atk := EnemyAttack.new(d)
	atk.state = EnemyAttack.State.RECOVER
	assert_vector(b.busy_dir(atk, Vector2.RIGHT)).is_equal(Vector2.ZERO)
