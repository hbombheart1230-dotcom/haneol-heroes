extends GdUnitTestSuite
## 떠돌이 졸병의 작은 대형 (GruntSquads, 사용자 12-25 "규칙없이 다 달려들어서"): 몇씩 모여 활꼴로 서서 돌고, 한 무리씩 들어와 치고 물러난다.

const HERO := Vector2(1000, 1000)
const DT := 1.0 / 60.0

var sd: GruntSquadData
var men: Array[EnemyBrain] = []
var strikes := {}  # 적 → 친 횟수
var cool := {}
var ground := PackedVector2Array()
var _swing := {}


func before_test() -> void:
	AttackTokens.clear()
	sd = GruntSquadData.get_default().duplicate()
	men.clear()
	strikes.clear()
	cool.clear()
	_swing.clear()
	ground = PackedVector2Array()


func after_test() -> void:
	AttackTokens.clear()


func _brain(beh: EnemyBehaviourData, id: int, melee: bool) -> EnemyBrain:
	var b := EnemyBrain.new(Enemy.AI, beh, id, melee)
	b.squads = sd
	return b


func _add(id: int, at: Vector2) -> EnemyBrain:
	var b := _brain(null, id, true)
	b.me = at
	strikes[id] = 0
	cool[id] = 0.0
	men.append(b)
	return b


## 판 한 걸음: 알리고, 걷고, 차례인 적은 170px 안에서 0.6초 내려친 뒤 1.8초 쉰다 (만주 졸병 값).
func _tick(now: float, hero: Vector2 = HERO) -> void:
	for b in men:
		cool[b.id] = maxf(cool[b.id] - DT, 0.0)
		b.ready_in = cool[b.id]
		GruntSquads.report(b.id, sd, now, hero, ground, b.me, b.ready_in, strikes[b.id])
	for b in men:
		if _swing.get(b.id, 0.0) > 0.0:
			_swing[b.id] -= DT
			continue
		var to := hero - b.me
		b.me += b.steer(to.normalized(), to.length()) * 221.0 * DT
		if not b.on_ring and cool[b.id] <= 0.0 and b.me.distance_to(hero) <= 170.0:
			strikes[b.id] += 1
			cool[b.id] = 1.8 + 0.9
			_swing[b.id] = 0.9


func _run(from: float, secs: float) -> void:
	for t in int(secs / DT):
		_tick(from + t * DT)


func _squads() -> Array:
	var out := []
	for b in men:
		var s := GruntSquads.squad_of(b.id)
		if not out.has(s):
			out.append(s)
	return out


func test_strays_gather_in_small_groups() -> void:
	for i in 10:
		_add(i, HERO + Vector2(500, 0).rotated(0.25 * i))
	_tick(0.0)
	assert_int(_squads().size()).is_equal(3)  # 4 + 4 + 2
	for s: GruntSquads.Squad in _squads():
		assert_int(s.ids.size()).is_between(2, sd.wait.count)


func test_only_one_group_is_ever_inside() -> void:
	for i in 12:
		_add(i, HERO + Vector2(520, 0).rotated(0.4 * i))
	var seen := {}
	for t in 900:
		_tick(t * DT)
		var inside := _squads().filter(func(s: GruntSquads.Squad) -> bool: return s.inside)
		assert_int(inside.size()).is_less_equal(1)
		for s: GruntSquads.Squad in inside:
			seen[s] = true
	assert_int(seen.size()).is_equal(3)  # 15초 안에 세 무리 모두 차례가 온다
	for id: int in strikes:
		assert_int(strikes[id]).is_greater_equal(1)


## 기다리는 무리는 활꼴로: 때리지 못할 거리에서, 이웃과 몸 하나 넘게, 멈춰 서지 않는다.
func test_waiting_group_stands_in_an_arc_and_keeps_moving() -> void:
	for i in 4:
		_add(i, HERO + Vector2(500, 30 * i - 45))
	for b in men:
		cool[b.id] = 99.0  # 아직 칠 때가 아니다
	_run(0.0, 4.0)
	for b in men:
		assert_float(b.me.distance_to(HERO)).is_between(sd.near - 20.0, sd.far + 30.0)
		assert_bool(b.on_ring).is_true()
		for o in men:
			if o != b:
				assert_float(o.me.distance_to(b.me)).is_greater(48.0)
	var from := men[0].me
	_run(4.0, 0.5)
	assert_float(men[0].me.distance_to(from)).is_greater(6.0)


## 영웅이 조금 움직여도 줄은 따라 뛰지 않고 버틴다. 두 줄은 겹쳐 서지 않는다.
func test_lines_hold_their_ground_and_stand_apart() -> void:
	for i in 8:
		_add(i, HERO + Vector2(480, 20 * i - 70))
		cool[i] = 99.0
	_run(0.0, 5.0)
	var a := GruntSquads.squad_of(0)
	var b: GruntSquads.Squad = _squads().filter(func(s: GruntSquads.Squad) -> bool: return s != a)[0]
	assert_float(a.anchor.distance_to(b.anchor)).is_greater(200.0)
	var from := a.anchor
	var to := (a.anchor - HERO).normalized()
	for t in 30:
		_tick(5.0 + t * DT, HERO - to * 20.0)
	assert_float(a.anchor.distance_to(from)).is_less(30.0)


func test_a_group_leaves_once_all_have_struck() -> void:
	for i in 4:
		_add(i, HERO + Vector2(400, 40 * i - 60))
	var left := -1.0
	var was := false
	for t in 600:
		_tick(t * DT)
		var inside := GruntSquads.is_inside(0)
		if was and not inside:
			left = t * DT
			break
		was = inside
	assert_float(left).is_greater(0.0)
	assert_int(strikes.values().min()).is_equal(1)
	assert_int(strikes.values().max()).is_equal(1)


## 영웅이 구석이면 열린 쪽에만 선다.
func test_in_a_corner_they_stand_on_the_open_side() -> void:
	ground = PackedVector2Array([Vector2(970, 970), Vector2(2000, 970), Vector2(2000, 2000), Vector2(970, 2000)])
	for i in 4:
		_add(i, HERO + Vector2(-20, 200 + 20 * i))
		cool[i] = 99.0
	_run(0.0, 4.0)
	for b in men:
		assert_float(b.me.x).is_greater(965.0)
		assert_float(b.me.y).is_greater(965.0)


func test_the_group_the_hero_walks_into_fights_back() -> void:
	for i in 8:
		_add(i, HERO + (Vector2(265, 0) if i < 4 else Vector2(-265, 0)) + Vector2(0, 60 * (i % 4) - 90))
		cool[i] = 99.0
	_tick(0.0)
	_tick(0.02)
	assert_bool(GruntSquads.is_inside(0)).is_false()
	for t in 20:
		_tick(1.0 + t * DT, HERO + Vector2(200, 0))
	assert_bool(GruntSquads.is_inside(0)).is_true()
	assert_bool(GruntSquads.is_inside(4)).is_false()


func test_the_last_one_joins_another_group() -> void:
	for i in 8:
		_add(i, HERO + (Vector2(265, 0) if i < 4 else Vector2(-265, 0)) + Vector2(0, 60 * (i % 4) - 90))
		cool[i] = 99.0
	_tick(0.0)
	for i: int in [1, 2, 3, 4]:
		men.filter(func(b: EnemyBrain) -> bool: return b.id == i)[0].forget()
		men = men.filter(func(b: EnemyBrain) -> bool: return b.id != i)
	_tick(0.02)
	_tick(0.04)
	assert_int(_squads().size()).is_equal(1)


func test_just_hit_one_stays_in_the_combo() -> void:
	var b := _add(1, HERO + Vector2(-180, 0))
	_tick(0.0)
	b.hit_age = 0.2
	assert_vector(b.steer(Vector2.RIGHT, 180.0)).is_equal(Vector2.RIGHT)


func test_off_level_and_other_kinds_keep_their_own_moves() -> void:
	var swarm := EnemyBehaviourData.new()
	swarm.uses_token = false
	var hop := EnemyBehaviourData.new()
	hop.style = EnemyBehaviourData.Style.HOP
	var hide := EnemyBehaviourData.new()
	hide.style = EnemyBehaviourData.Style.AMBUSH
	for beh: EnemyBehaviourData in [swarm, hop, hide]:
		assert_bool(_brain(beh, 1, true).in_squad()).is_false()
	var plain := _brain(null, 1, true)
	assert_bool(plain.in_squad()).is_true()
	plain.grunt = false  # 정예·중장·대형 구성원
	assert_bool(plain.in_squad()).is_false()
	sd.level = 1
	assert_bool(_brain(null, 1, true).in_squad()).is_false()  # 보통은 끔


func test_default_data_keeps_waiting_groups_on_the_phone() -> void:
	assert_bool(EnemyAIData.on(sd.level, 0)).is_true()
	assert_float(sd.far).is_less_equal(330.0)  # 세로 폰 반너비 330 안
	assert_float(sd.near - sd.inside.radius).is_greater(110.0)  # 들어온 무리와 기다리는 무리가 눈에 갈린다
	assert_float(sd.wait.spacing).is_greater(sd.body_gap)


## 진짜 적: 기다리는 동안 스스로 예고를 시작하지 않는다.
func test_a_waiting_enemy_does_not_start_an_attack() -> void:
	var e: Enemy = load("res://scenes/enemy.tscn").instantiate()
	e.data = load("res://data/enemies/chaser.tres")
	add_child(auto_free(e))
	e.brain.on_ring = true
	assert_bool(e.attack.hush_hold.call()).is_true()
	e.brain.on_ring = false
	assert_bool(e.attack.hush_hold.call()).is_false()


func test_overlap_counts_starts_within_a_second() -> void:
	var at: Array[float] = [0.0, 0.1, 0.9, 5.0]
	var o := CrowdTally.overlap(at)
	assert_float(o[0]).is_equal_approx(3.0 / 4.0, 0.001)
	assert_float(o[1]).is_equal_approx(1.0 / 4.0, 0.001)
	assert_float(o[2]).is_equal_approx(1.0 / 4.0, 0.001)
