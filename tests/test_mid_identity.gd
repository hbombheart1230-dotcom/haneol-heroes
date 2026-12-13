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
	# 만주: 화살 비 둘 (중장 설계 12-13: 첫 발에서 떼어 ② 거리 기술로)
	assert_object(kb.patterns[1].marks).is_not_null()
	assert_int(kb.patterns[1].marks.count).is_equal(2)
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


## 경복궁 정예 '문지기 방패': 걸어올 땐 정면을 막고 (막힘 글자), 칠 때(예고·회복)는 방패를 내린다.
func test_gate_shield_blocks_front_until_it_attacks() -> void:
	var d := load("res://data/enemies/jurchen_elite.tres") as EnemyData
	assert_bool(d.behaviour.guard_opens_on_attack).is_true()
	var b := EnemyBrain.new(EnemyAIData.new(), d.behaviour, 0, false)
	var atk := EnemyAttack.new(EnemyAttackData.new())
	assert_bool(b.guarded(atk, Vector2.RIGHT, Vector2.RIGHT)).is_true()  # 걸어오는 중, 정면
	assert_bool(b.guarded(atk, Vector2.RIGHT, Vector2.LEFT)).is_false()  # 등
	assert_float(b.damage_mult(atk, Vector2.RIGHT, Vector2.RIGHT, 1.0)).is_equal_approx(d.behaviour.front_guard_mult, 0.001)
	atk.state = EnemyAttack.State.WINDUP
	assert_bool(b.guarded(atk, Vector2.RIGHT, Vector2.RIGHT)).is_false()  # 칠 때 열림
	assert_float(b.damage_mult(atk, Vector2.RIGHT, Vector2.RIGHT, 1.0)).is_equal_approx(1.0, 0.001)
	assert_array(HitBonus.label(HitBonus.GUARD, ImpactFeelData.new())).contains(["막힘"])


## 예전 방패 무사(한산 중장병)는 그대로: 공격 중에도 막는다.
func test_old_shield_unchanged() -> void:
	var beh := load("res://data/enemies/behaviour/waegun_shield.tres") as EnemyBehaviourData
	assert_bool(beh.guard_opens_on_attack).is_false()
	var b := EnemyBrain.new(EnemyAIData.new(), beh, 0, true)
	var atk := EnemyAttack.new(EnemyAttackData.new())
	atk.state = EnemyAttack.State.WINDUP
	assert_bool(b.guarded(atk, Vector2.RIGHT, Vector2.RIGHT)).is_true()


static func _has(list: Array[EnemyAttackData], pred: Callable) -> bool:
	for a in list:
		var x := a
		while x:
			if pred.call(x):
				return true
			x = x.follow_up
	return false


## 정예 넷: 한산 뱃전 뛰어들기(뛰어오름), 만주 꺾는 돌진 두 번, 경복궁 문지기 방패, 초충도 굴착 솟기(땅에 숨음). 첫 단계부터 보인다.
func test_elites_each_have_own_move() -> void:
	var wa := load("res://data/enemies/waegun_elite.tres") as EnemyData
	var kh := load("res://data/enemies/elite_warrior.tres") as EnemyData
	var ju := load("res://data/enemies/jurchen_elite.tres") as EnemyData
	var cc := load("res://data/enemies/cc_mantis.tres") as EnemyData
	var jump := func(a: EnemyAttackData) -> bool: return a.leap and a.leap_style == EnemyAttackData.LeapStyle.JUMP
	var burrow := func(a: EnemyAttackData) -> bool: return a.leap and a.leap_style == EnemyAttackData.LeapStyle.BURROW
	var turn := func(a: EnemyAttackData) -> bool: return a.kind == EnemyAttackData.Kind.CHARGE and a.chain_turn_max_deg > 0.0
	assert_bool(_has(wa.patterns, jump)).is_true()
	assert_bool(_has(cc.patterns, burrow)).is_true()
	assert_bool(_has(kh.patterns, turn)).is_true()
	assert_float(ju.behaviour.front_guard_deg).is_greater(0.0)
	for d: EnemyData in [kh, ju, cc]:
		assert_bool(_has(d.patterns, jump)).is_false()
	for d: EnemyData in [wa, kh, ju]:
		assert_bool(_has(d.patterns, burrow)).is_false()
	for d: EnemyData in [wa, ju, cc]:
		assert_bool(_has(d.patterns, turn)).is_false()


## 뛰며 쏘기: 영웅 쪽이 아니라 옆으로, 뛸 때마다 좌우가 바뀐다 (거리 유지).
func test_captain_hops_around_not_in() -> void:
	var beh := (load(HOPPER) as EnemyData).behaviour
	assert_bool(beh.hop_around).is_true()
	var b := EnemyBrain.new(EnemyAIData.new(), beh, 0, false)
	var sides: Array[float] = []
	var prev := Vector2.ZERO
	for i in 400:
		var v := b.tick_hop(0.016, Vector2.RIGHT, false)
		if v != Vector2.ZERO and prev == Vector2.ZERO:  # 새 뛰기 시작
			assert_float(absf(v.normalized().x)).is_less(sin(deg_to_rad(beh.hop_swerve_deg)) + 0.01)  # 다가오는 성분 작음
			sides.append(signf(v.y))
		prev = v
	assert_int(sides.size()).is_greater_equal(2)
	assert_float(sides[0]).is_not_equal(sides[1])
