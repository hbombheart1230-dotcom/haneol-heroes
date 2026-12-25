extends GdUnitTestSuite
## 떠돌이 졸병의 작은 대형 (GruntSquads, 사용자 12-25 "규칙없이 다 달려들어서"): 몇씩 모여 활꼴로 서서 돌고, 한 무리씩 들어와 치고 물러난다.

const HERO := Vector2(1000, 1000)
const DT := 1.0 / 60.0

var sd: GruntSquadData
var men: Array[EnemyBrain] = []
var strikes := {}  # 적 → 친 횟수
var cool := {}
var ground := PackedVector2Array()
var mode := 0
var _swing := {}
var swings: Array[float] = []
var attacks := {}  # 적 → EnemyAttack (예고 수만)


func before_test() -> void:
	AttackTokens.clear()
	sd = GruntSquadData.get_default().duplicate()
	men.clear()
	strikes.clear()
	cool.clear()
	_swing.clear()
	swings.clear()
	ground = PackedVector2Array()
	mode = 0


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
	attacks[id] = EnemyAttack.new(EnemyAttackData.new())
	cool[id] = 0.0
	men.append(b)
	return b


## 판 한 걸음: 알리고, 걷고, 차례인 적은 170px 안에서 0.6초 내려친 뒤 1.8초 쉰다 (만주 졸병 값).
func _tick(now: float, hero: Vector2 = HERO) -> void:
	for b in men:
		cool[b.id] = maxf(cool[b.id] - DT, 0.0)
		b.ready_in = cool[b.id]
		GruntSquads.report(b.id, sd, now, hero, ground, b.me, b.ready_in, strikes[b.id], [], mode, attacks[b.id])
	for b in men:
		if _swing.get(b.id, 0.0) > 0.0:
			_swing[b.id] -= DT
			continue
		var to := hero - b.me
		b.me += b.steer(to.normalized(), to.length()) * 221.0 * DT
		if cool[b.id] <= 0.0 and b.me.distance_to(hero) <= 170.0 and not b.on_ring and not GruntTurns.holds(b.id, sd, now):
			swings.append(now)
			strikes[b.id] += 1
			attacks[b.id].windup_serial += 1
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


func _inside() -> Array:
	return _squads().filter(func(s: GruntSquads.Squad) -> bool: return s.inside)


func _twelve() -> void:
	for i in 12:
		_add(i, HERO + Vector2(520, 0).rotated(0.4 * i))


## 보통: 앞 무리에 안 친 졸병이 next_left 이하로 남았거나 next_after가 지났을 때만 다음 무리가 들어온다. 많아야 두 무리.
func test_the_next_group_comes_as_the_last_one_strikes() -> void:
	_twelve()
	var seen := {}
	var handed := 0
	var empty := 0
	for t in 900:
		var before := _inside() if t > 0 else []
		_tick(t * DT)
		var now := _inside()
		assert_int(now.size()).is_less_equal(2)
		for s: GruntSquads.Squad in now:
			seen[s] = true
		empty += int(t > 180 and now.is_empty())
		if before.size() == 1 and now.size() == 2:
			handed += 1
			assert_bool(GruntTurns.left(before[0], sd) <= sd.next_left[0] or t * DT - before[0].since >= sd.next_after[0]).is_true()
	assert_int(handed).is_greater(0)
	assert_int(seen.size()).is_equal(3)  # 15초 안에 세 무리 모두 차례가 온다
	assert_int(empty).is_less(180)  # 12초 가운데 아무도 안 들어온 때가 3초 아래
	for id: int in strikes:
		assert_int(strikes[id]).is_greater_equal(1)


## 어려움은 보통보다 일찍 이어받고 비지 않는다. 지옥은 두 무리가 90도 넘게 다른 쪽에서 함께 들어온다.
func test_harder_modes_press_more_and_from_two_sides() -> void:
	var both := []  # 두 무리가 함께 들어와 있던 틱
	var pairs := 0
	var same_side := 0
	for m in 3:
		before_test()
		mode = m
		both.append(0)
		_twelve()
		for t in 1200:
			var was := _inside().size() if t > 0 else 0
			_tick(t * DT)
			var now := _inside()
			both[m] += int(now.size() >= 2)
			if m == 2 and was < 2 and now.size() == 2:
				if absf(angle_difference(now[0].theta, now[1].theta)) > PI * 0.5:
					pairs += 1
				else:
					same_side += 1
	assert_int(pairs).is_greater(same_side * 2)
	# 넷짜리 무리는 영웅 둘레에 둘이면 꽉 차서, 셋까지 들어올 수 있는 어려움도 여기서는 둘 안팎이다: 비지 않는지와 자료의 차례만 본다
	assert_int(both[1]).is_greater(960)  # 함께 들어온 무리가 한꺼번에 빠져 비지 않는다 (20초 가운데 16초 넘게 둘 이상)
	for v: PackedFloat32Array in [sd.next_left, sd.most]:
		assert_bool(v[0] < v[1] and v[1] <= v[2]).is_true()
	assert_float(sd.next_after[1]).is_less(sd.next_after[0])
	assert_int(both[2]).is_greater(600)  # 지옥은 짝을 맞추느라 조금 기다려도 절반 넘게 두 쪽에서 누른다


## 구석: 앞 무리가 자리를 다 쓰고 있으면 새 무리는 줄에서 기다리고, 앞 무리는 그대로 남는다. 넓은 데서는 들어온다.
func test_in_a_corner_a_new_group_waits_for_room() -> void:
	for corner: bool in [true, false]:
		before_test()
		if corner:
			ground = PackedVector2Array([Vector2(970, 970), Vector2(2000, 970), Vector2(2000, 2000), Vector2(970, 2000)])
		for i in 8:  # 앞 무리는 영웅 곁, 새 무리는 제 줄에 다 선 채. 모두 멈춰 있다 (안 치고 안 움직인다)
			var side := (1.4 if corner else PI) + (i - 5.5) * 0.27
			_add(i, HERO + (Vector2(95, 0).rotated(0.4 * i + 0.1) if i < 4 else Vector2(265, 0).rotated(side)))
			_swing[i] = 99.0
		_tick(0.0)
		var a := GruntSquads.squad_of(0)
		var b := GruntSquads.squad_of(7)
		assert_object(a).is_not_same(b)
		GruntTurns.enter(a, true, sd, 0.0)
		b.anchor = GruntSquads._mid(b)
		for t in range(1, 110):  # 다음 무리가 들어올 때(next_after)를 넘긴 1.8초
			_tick(t * DT)
		assert_bool(b.inside).is_equal(not corner)
		assert_bool(a.inside).is_true()
		for t in range(110, 150 if corner else 110):  # 구석에서도 끝내 조용하면 겹치지 않고 앞 무리와 바꾼다
			_tick(t * DT)
		assert_bool(b.inside and a.inside != corner).is_true()


## 지옥: 함께 들어온 두 무리가 아무도 못 치고 시간이 다 돼도 한 틱에 함께 빠지지 않는다.
func test_a_pair_never_leaves_together() -> void:
	mode = 2
	for i in 8:
		_add(i, HERO + Vector2(265, 0).rotated((0.0 if i < 4 else PI) + (i % 4 - 1.5) * 0.27))
		_swing[i] = 99.0
	var was := 0
	var seen := 0
	for t in 600:
		_tick(t * DT)
		var n := _inside().size()
		assert_bool(was == 2 and n == 0).is_false()
		was = n
		seen += int(n == 2)
	assert_int(seen).is_greater(0)


## 안전장치: 들어온 무리가 내내 못 치면 quiet초 뒤 다음 무리를 앞당겨 들인다. 끄면 (0) 안 들어온다. 모두 멈춰야 하는 때도.
func test_a_quiet_crowd_sends_in_the_next_group_early() -> void:
	for how in 3:
		before_test()
		sd.most = PackedFloat32Array([1.0])
		sd.in_max = 99.0
		sd.quiet = 0.0 if how == 1 else 1.6
		for i in 8:
			_add(i, HERO + Vector2(265, 0).rotated((0.0 if i < 4 else PI) + (i % 4 - 1.5) * 0.27))
			_swing[i] = 99.0
		var both := -1.0
		for t in 300:
			if how == 2:
				GruntSquads.hush(t * DT)
			_tick(t * DT)
			if both < 0.0 and _inside().size() == 2:
				both = t * DT
		if how == 0:
			assert_float(both).is_between(1.5, 2.5)
		else:
			assert_float(both).is_equal(-1.0)


## 밖의 적(호위 …)이 부탁한 자리: 줄 끝, 다른 졸병과 몸 하나 넘게. 부르지 않으면 놓는다.
func test_a_guest_gets_a_place_at_the_end_of_the_line() -> void:
	assert_vector(GruntSquads.ask_place(99, HERO)).is_equal(Vector2.INF)  # 줄이 없다
	for i in 3:
		_add(i, HERO + Vector2(265, 60 * i - 60))
		cool[i] = 99.0
	_tick(0.0)
	var at := Vector2.ZERO
	for t in 120:
		_tick(0.02 + t * DT)
		at = GruntSquads.ask_place(99, HERO + Vector2(300, 100))
	for b in men:
		assert_float(b.me.distance_to(at)).is_greater(48.0)
	assert_float(at.distance_to(HERO)).is_between(sd.near - 20.0, sd.far + 40.0)
	assert_int(GruntSquads.squad_of(0).ids.size()).is_equal(3)
	_run(2.1, 1.0)
	assert_int(GruntSquads.squad_of(0).guests.size()).is_equal(0)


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


## 다 친 무리는 줄에 이어받을 무리가 있으면 물러나고, 혼자면 남아서 싸운다.
func test_a_group_leaves_once_all_have_struck() -> void:
	for many: bool in [true, false]:
		before_test()
		for i in (12 if many else 4):
			_add(i, HERO + Vector2(400, 0).rotated(0.12 * i + 1.6 * (i / 4)))
		var left := 0
		var was := false
		for t in 900:
			_tick(t * DT)
			var inside := GruntSquads.is_inside(0)
			left += int(was and not inside)
			was = inside
		assert_bool(left > 0).is_equal(many)
		if not many:
			assert_int(strikes.values().min()).is_greater_equal(2)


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
		_tick(1.6 + t * DT, HERO + Vector2(200, 0))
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


## 진짜 적: 영웅을 보면 무리에 들고, 풀숲에 속아 다른 것을 쫓으면 빠진다.
func test_a_real_enemy_joins_a_squad_only_for_the_hero() -> void:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	p.set_physics_process(false)
	var e: Enemy = load("res://scenes/enemy.tscn").instantiate()
	e.data = load("res://data/enemies/chaser.tres")
	add_child(auto_free(e))
	e.global_position = p.global_position + Vector2(500, 0)
	e.target = p
	EnemySteer.sense(e)
	assert_object(GruntSquads.squad_of(e.brain.id)).is_not_null()
	e.brain.steer(Vector2.LEFT, 500.0)
	assert_bool(e.brain.on_ring).is_true()
	e.target = auto_free(Node2D.new())
	EnemySteer.sense(e)
	assert_object(GruntSquads.squad_of(e.brain.id)).is_null()
	assert_bool(e.brain.on_ring).is_false()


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
