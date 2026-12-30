extends GdUnitTestSuite
## 지옥 대장: 20초 넘게 안 나온 뽑힌 기술을 먼저 고른다 (DrawnMoveDue, 메인 12-28). 보통·어려움은 고르기가 전과 똑같다.

const K := EnemyAttackData.Kind


func _atk(kind: int, reach: float, drawn := "", tail: EnemyAttackData = null) -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = kind
	d.trigger_range = reach
	d.draw_name = drawn
	d.follow_up = tail
	return d


func _boss(list: Array[EnemyAttackData], mode: int, big := true) -> Enemy:
	var e: Enemy = auto_free(Enemy.new())
	e.data = EnemyData.new()
	e.data.is_boss = big
	e.data.patterns = list
	e.attack = EnemyAttack.new(list[0])
	e.attack.patterns = list
	e.attack.data = list[0]
	e.difficulty_mode = mode
	DrawnMoveDue.setup(e)
	return e


func test_only_hell_commanders_turn_it_on() -> void:
	var list: Array[EnemyAttackData] = [_atk(K.CONE, 500.0), _atk(K.SLAM, 200.0, "ㄱ")]
	for m in [0, 1]:
		assert_bool(_boss(list, m).attack.has_meta(DrawnMoveDue.META)).is_false()
	assert_bool(_boss(list, 2, false).attack.has_meta(DrawnMoveDue.META)).is_false()
	assert_bool(_boss([_atk(K.CONE, 500.0)] as Array[EnemyAttackData], 2).attack.has_meta(DrawnMoveDue.META)).is_false()
	assert_bool(_boss(list, 2).attack.has_meta(DrawnMoveDue.META)).is_true()


## 보통·어려움: 오래돼도 고르기가 옛 규칙(pick)과, 시작 문이 옛 셈과 글자까지 같다. 아무 표시도 남기지 않는다.
func test_normal_and_hard_stay_exactly_as_before() -> void:
	var p := _hero()
	for mode in [0, 1]:
		var list: Array[EnemyAttackData] = [_atk(K.CONE, 300.0), _atk(K.SLAM, 200.0, "ㄱ"), _atk(K.CHARGE, 300.0)]
		var a := _boss(list, mode).attack
		a.age = 90.0
		for i in 240:
			var dist := 80.0 + 10.0 * (i % 60)
			assert_object(BossPatternPicker.next_of(a, dist, i / 240.0)).is_same(BossPatternPicker.pick(list, a.last_kind, dist, i / 240.0))
			a._cooldown = 0.5 if i % 7 == 0 else 0.0
			a.hold_left = 0.2 if i % 11 == 0 else 0.0
			a._chained = i % 5 == 0
			var calls: Array[String] = []
			a.start_check = func(_p: Vector2) -> bool:
				calls.append("start")
				return i % 3 != 0
			a.big_defer = func() -> bool:
				calls.append("big")
				return i % 4 == 0
			p.global_position = Vector2(dist, 0)
			var was := a.data
			var old: bool = a._cooldown <= 0.0 and a.hold_left <= 0.0 and (a._chained or dist <= a.data.trigger_range + a._walkup()) \
				and EnemyAttackPhase.gates_open(a, Vector2.ZERO)
			var asked := calls.duplicate()
			calls.clear()
			assert_bool(EnemyAttackPhase.may_start(a, Vector2.ZERO, p)).is_equal(old)
			assert_array(calls).is_equal(asked)  # 문을 묻는 차례와 횟수도 같다
			assert_object(a.data).is_same(was)
		for key: StringName in [DrawnMoveDue.META, DrawnMoveDue.PUT, DrawnMoveDue.WAS, DrawnMoveDue.HOLD]:
			assert_bool(a.has_meta(key)).is_false()


func _hero() -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/yi_sun_sin.tres") as HeroData
	add_child(p)
	p.set_physics_process(false)
	return p


func test_after_the_wait_in_reach_it_comes_first_even_if_the_kind_repeats() -> void:
	var due := _atk(K.SLAM, 200.0, "ㄱ")
	var list: Array[EnemyAttackData] = [_atk(K.CONE, 500.0), due]
	var a := _boss(list, 2).attack
	a.last_kind = K.SLAM
	a.age = DrawnMoveDue.WAIT
	assert_object(DrawnMoveDue.pick(a, 150.0)).is_null()
	a.age = DrawnMoveDue.WAIT + 0.1
	assert_bool(DrawnMoveDue.take(a, Vector2.ZERO, 150.0)).is_true()
	assert_object(a.data).is_same(due)


## 대장마다 제 기다림 (BossDrawPool.due_wait): 오이당만 10초, 나머지는 20초.
func test_a_commander_can_have_its_own_wait() -> void:
	var due := _atk(K.SLAM, 200.0, "ㄱ")
	var e := _boss([_atk(K.CONE, 500.0), due] as Array[EnemyAttackData], 2)
	e.data.boss_feel = BossFeelData.new()
	e.data.boss_feel.draw_pool = BossDrawPool.new()
	e.data.boss_feel.draw_pool.due_wait = 10.0
	DrawnMoveDue.setup(e)
	e.attack.age = 10.0
	assert_object(DrawnMoveDue.pick(e.attack, 150.0)).is_null()
	e.attack.age = 10.1
	assert_object(DrawnMoveDue.pick(e.attack, 150.0)).is_same(due)
	assert_float((load("res://data/enemies/draw/oidang_pool.tres") as BossDrawPool).due_wait).is_equal(10.0)
	assert_float((load("res://data/enemies/draw/kurushima_pool.tres") as BossDrawPool).due_wait).is_equal(0.0)


## 바꾸지 않는 때: 안 닿음, 이어치기 중, 큰 박자로 잠김, 고르기 밖에서 끼운 것, 시작 문이 닫힘. 골라 둔 것이 그대로 남아 쫓아다니지 않는다.
func test_leaves_the_chosen_move_alone() -> void:
	var plain := _atk(K.CONE, 500.0)
	var list: Array[EnemyAttackData] = [plain, _atk(K.SLAM, 200.0, "ㄱ")]
	var a := _boss(list, 2).attack
	a.age = 30.0
	assert_bool(DrawnMoveDue.take(a, Vector2.ZERO, 260.0)).is_false()
	a._chained = true
	assert_bool(DrawnMoveDue.take(a, Vector2.ZERO, 150.0)).is_false()
	a._chained = false
	a.set_meta(BossBigBeat.LOCK, true)
	assert_bool(DrawnMoveDue.take(a, Vector2.ZERO, 150.0)).is_false()
	a.remove_meta(BossBigBeat.LOCK)
	a.start_check = func(_p: Vector2) -> bool: return false
	assert_bool(DrawnMoveDue.take(a, Vector2.ZERO, 150.0)).is_false()
	assert_object(a.data).is_same(plain)
	a.start_check = Callable()
	a.data = _atk(K.CONE, 500.0)
	assert_bool(DrawnMoveDue.take(a, Vector2.ZERO, 150.0)).is_false()


## 사이에 낀 칼질은 '바로 앞 기술'이 아니다 (시마즈: 뽑힌 것 → 칼질 → 뽑힌 것).
func test_a_plain_swing_between_does_not_reset_the_order() -> void:
	var one := _atk(K.SLAM, 300.0, "ㄱ")
	var swing := _atk(K.CONE, 200.0)
	swing.set_meta(CommanderBasic.MARK, true)
	var a := _boss([_atk(K.CONE, 500.0), one, _atk(K.CHARGE, 300.0, "ㄴ")] as Array[EnemyAttackData], 2).attack
	a.age = 40.0
	assert_bool(DrawnMoveDue.take(a, Vector2.ZERO, 100.0)).is_true()
	one = a.data
	for d: EnemyAttackData in [one, swing]:
		a.data = d
		a.set_meta(BossPatternPicker.HEAD, d)
		DrawnMoveDue.note(a)
		assert_object(DrawnMoveDue.pick(a, 100.0)).is_null()


## 제자리 기술은 닿는 거리 안에서만, 다가서는 기술(돌진·뛰어들기, 그것으로 이어지는 것)은 1.3배까지. 너무 가까우면 안 쓰는 것도 지킨다.
func test_reach() -> void:
	var still := _atk(K.SLAM, 200.0, "ㄱ")
	var step := _atk(K.THRUST, 200.0, "ㄱ", _atk(K.CHARGE, 300.0))
	for c in [[still, 199.0, true], [still, 201.0, false], [step, 259.0, true], [step, 261.0, false]]:
		var a := _boss([_atk(K.CONE, 500.0), c[0]] as Array[EnemyAttackData], 2).attack
		a.age = 30.0
		assert_bool(DrawnMoveDue.pick(a, c[1]) != null).override_failure_message(str(c)).is_equal(c[2])
	step.min_range = 150.0
	var b := _boss([_atk(K.CONE, 500.0), step] as Array[EnemyAttackData], 2).attack
	b.age = 30.0
	assert_object(DrawnMoveDue.pick(b, 100.0)).is_null()


## 둘이 함께 밀렸으면 더 오래 안 나온 것부터, 연달아 둘은 없다. 예고가 나오면 다시 20초.
func test_oldest_first_and_never_two_in_a_row() -> void:
	var one := _atk(K.SLAM, 300.0, "ㄱ")
	var two := _atk(K.CHARGE, 300.0, "ㄴ")
	var plain := _atk(K.CONE, 500.0)
	var a := _boss([plain, one, two] as Array[EnemyAttackData], 2).attack
	a.age = 5.0
	a.data = one
	DrawnMoveDue.note(a)
	a.age = 40.0
	assert_bool(DrawnMoveDue.take(a, Vector2.ZERO, 100.0)).is_true()
	assert_object(a.data).is_same(two)
	a.set_meta(BossPatternPicker.HEAD, two)
	DrawnMoveDue.note(a)
	assert_object(DrawnMoveDue.pick(a, 100.0)).is_null()
	a.data = plain
	a.set_meta(BossPatternPicker.HEAD, plain)
	DrawnMoveDue.note(a)
	assert_object(DrawnMoveDue.pick(a, 100.0)).is_same(one)


## 저절로 골라진 뽑힌 기술 다음에는 앞세울 수 있다 (모용희: 거의 모든 기술이 뽑힌 것이라 차례가 안 왔다).
func test_a_drawn_move_picked_by_itself_does_not_block() -> void:
	var one := _atk(K.SLAM, 300.0, "ㄱ")
	var two := _atk(K.CHARGE, 300.0, "ㄴ")
	var a := _boss([_atk(K.CONE, 500.0), one, two] as Array[EnemyAttackData], 2).attack
	a.age = 40.0
	a.data = two
	a.set_meta(BossPatternPicker.HEAD, two)
	DrawnMoveDue.note(a)
	assert_object(DrawnMoveDue.pick(a, 100.0)).is_same(one)


## 큰 한 방은 처음 물으면 잠깐 미뤄진다: 그동안 골라 둔 것이 먼저 나가지 않고, 오래 막히면 골라 둔 것이 나간다.
func test_it_waits_out_the_short_hush_before_a_big_blow() -> void:
	var due := _atk(K.SLAM, 200.0, "ㄱ")
	var plain := _atk(K.CONE, 500.0)
	var a := _boss([plain, due] as Array[EnemyAttackData], 2).attack
	a.age = 30.0
	a.big_defer = func() -> bool: return a.data == due and a.age < 30.25
	assert_bool(DrawnMoveDue.take(a, Vector2.ZERO, 150.0)).is_false()
	assert_object(a.data).is_same(plain)
	assert_bool(DrawnMoveDue.waiting(a)).is_true()
	a.age = 30.3
	assert_bool(DrawnMoveDue.take(a, Vector2.ZERO, 150.0)).is_true()
	assert_object(a.data).is_same(due)
	var b := _boss([plain, due] as Array[EnemyAttackData], 2).attack
	b.age = 30.0
	b.big_defer = func() -> bool: return b.data == due
	DrawnMoveDue.take(b, Vector2.ZERO, 150.0)
	b.age = 30.0 + DrawnMoveDue.HOLD_MAX + 0.01
	assert_bool(DrawnMoveDue.take(b, Vector2.ZERO, 150.0)).is_false()
	assert_bool(DrawnMoveDue.waiting(b)).is_false()


## 앞세웠는데 예고가 거절됐으면 (띠·아군 장면) 다음 틱에 골라 둔 것으로 돌아온다: 그것만 들고 쫓지 않는다.
func test_a_refused_start_gives_the_chosen_move_back() -> void:
	var due := _atk(K.SLAM, 200.0, "ㄱ")
	var plain := _atk(K.CONE, 500.0)
	var a := _boss([plain, due] as Array[EnemyAttackData], 2).attack
	a.age = 30.0
	assert_bool(DrawnMoveDue.take(a, Vector2.ZERO, 150.0)).is_true()
	DrawnMoveDue.settle(a)
	assert_bool(DrawnMoveDue.take(a, Vector2.ZERO, 400.0)).is_false()
	assert_object(a.data).is_same(plain)
	assert_bool(a.has_meta(DrawnMoveDue.PUT)).is_false()


## 공격이 하나 더 생기지 않는다: 골라 둔 것이 아직 안 닿아 걸어가는 중이면 앞세우지 않고, 닿는 순간 바꿔 끼운다 (12-28 셈: 끼어들어 지옥 피해 +23%).
func test_it_never_adds_an_attack_while_the_chosen_one_is_walking_in() -> void:
	var due := _atk(K.SLAM, 300.0, "ㄱ")
	var plain := _atk(K.CONE, 150.0)
	var a := _boss([plain, due] as Array[EnemyAttackData], 2).attack
	a.age = 30.0
	a._cooldown = 0.0
	a.hold_left = 0.0
	var p := _hero()
	p.global_position = Vector2(280, 0)
	assert_bool(EnemyAttackPhase.may_start(a, Vector2.ZERO, p)).is_false()
	assert_object(a.data).is_same(plain)
	p.global_position = Vector2(140, 0)
	assert_bool(EnemyAttackPhase.may_start(a, Vector2.ZERO, p)).is_true()
	assert_object(a.data).is_same(due)


## 예고가 거절된 사이 단계·광폭으로 목록이 바뀌었거나 다른 공격이 끼었으면 옛것을 되살리지 않는다 (독립 검토 12-28).
func test_a_phase_or_a_shove_after_a_refusal_is_not_undone() -> void:
	var due := _atk(K.SLAM, 200.0, "ㄱ")
	var plain := _atk(K.CONE, 500.0)
	var shove := _atk(K.CHARGE, 400.0)
	for swapped in [false, true]:
		var a := _boss([plain, due] as Array[EnemyAttackData], 2).attack
		a.age = 30.0
		assert_bool(DrawnMoveDue.take(a, Vector2.ZERO, 150.0)).is_true()
		if swapped:
			assert_bool(AttackSwap.to(a, shove)).is_true()
		else:
			a.patterns = [shove] as Array[EnemyAttackData]
			a.data = shove
		DrawnMoveDue.settle(a)
		assert_object(a.data).is_same(shove)
		assert_bool(a.has_meta(DrawnMoveDue.WAS)).is_false()


## 고르기 밖에서 끼운 것은 목록에 있는 기술이어도 밀어내지 않는다 (와키자카 군기 꽂기·먼바람·버릇 읽기). 예고가 나오면 풀린다.
func test_a_forced_move_from_the_list_is_kept() -> void:
	var due := _atk(K.SLAM, 200.0, "ㄱ")
	var flag := _atk(K.CONE, 500.0)
	var a := _boss([_atk(K.CHARGE, 500.0), due, flag] as Array[EnemyAttackData], 2).attack
	a.age = 30.0
	assert_bool(AttackSwap.to(a, flag)).is_true()
	assert_bool(DrawnMoveDue.take(a, Vector2.ZERO, 150.0)).is_false()
	assert_object(a.data).is_same(flag)
	a.set_meta(BossPatternPicker.HEAD, flag)
	DrawnMoveDue.note(a)
	assert_bool(DrawnMoveDue.take(a, Vector2.ZERO, 150.0)).is_true()


## 기다리던 것이 닿지 않게 되거나 다른 공격이 끼면 곧바로 그만 기다린다.
func test_the_wait_ends_when_there_is_nothing_to_wait_for() -> void:
	var due := _atk(K.SLAM, 200.0, "ㄱ")
	var shove := _atk(K.CHARGE, 400.0)
	for far in [false, true]:
		var a := _boss([_atk(K.CONE, 500.0), due] as Array[EnemyAttackData], 2).attack
		a.age = 30.0
		a.big_defer = func() -> bool: return a.data == due
		DrawnMoveDue.take(a, Vector2.ZERO, 150.0)
		assert_bool(DrawnMoveDue.waiting(a)).is_true()
		if far:
			DrawnMoveDue.take(a, Vector2.ZERO, 400.0)
		else:
			AttackSwap.to(a, shove)
		assert_bool(DrawnMoveDue.waiting(a)).is_false()


## 시마즈·갈다합·묵포공은 광폭 기술이 공격 목록 안에 있다: 그것도 밀어내지 않는다 (독립 검토 12-28).
func test_a_frenzy_move_in_the_list_is_kept() -> void:
	var due := _atk(K.SLAM, 200.0, "ㄱ")
	var fury := _atk(K.CONE, 500.0)
	var a := _boss([fury, due] as Array[EnemyAttackData], 2).attack
	a.age = 30.0
	fury.set_meta(BossFrenzySkill.MARK, true)
	assert_bool(DrawnMoveDue.take(a, Vector2.ZERO, 150.0)).is_false()
	assert_object(a.data).is_same(fury)
	assert_bool(DrawnMoveDue.waiting(a)).is_false()
	fury.remove_meta(BossFrenzySkill.MARK)
	assert_bool(DrawnMoveDue.take(a, Vector2.ZERO, 150.0)).is_true()


## 앞세울 큰 한 방이 기다리는 동안 주변 적이 숨죽인다 (골라 둔 것이 작은 기술이어도). 작은 것을 기다릴 때는 아니다.
func test_others_hush_while_a_big_one_waits() -> void:
	for dmg in [BigHit.DATA.min_damage, BigHit.DATA.min_damage - 1]:
		var due := _atk(K.SLAM, 200.0, "ㄱ")
		due.damage = dmg
		var plain := _atk(K.CONE, 500.0)
		plain.damage = 1
		var b := _boss([plain, due] as Array[EnemyAttackData], 2)
		assert_bool(BigHit.applies_to(b)).is_true()
		b.attack.age = 30.0
		b.attack.big_defer = func() -> bool: return b.attack.data == due
		assert_bool(BossHush.big_tell(b)).is_false()
		DrawnMoveDue.take(b.attack, Vector2.ZERO, 150.0)
		assert_object(b.attack.data).is_same(plain)
		assert_bool(BossHush.big_tell(b)).is_equal(dmg == BigHit.DATA.min_damage)
		b.attack.age = 30.0 + DrawnMoveDue.HOLD_MAX + 0.01
		assert_bool(BossHush.big_tell(b)).is_false()


## 시작 문이 앞세울 것을 다른 것으로 바꿔 끼웠다가 닫혀도 (적장 사냥) 그 표시가 남지 않는다: 문이 열리면 바로 나간다.
func test_a_swap_inside_the_gate_leaves_no_mark() -> void:
	var due := _atk(K.SLAM, 200.0, "ㄱ")
	var plain := _atk(K.CONE, 500.0)
	var a := _boss([plain, due] as Array[EnemyAttackData], 2).attack
	a.age = 30.0
	a.big_defer = func() -> bool: return a.data == due and a.age < 30.1 and AttackSwap.to(a, plain)
	assert_bool(DrawnMoveDue.take(a, Vector2.ZERO, 150.0)).is_false()
	assert_object(a.data).is_same(plain)
	assert_bool(a.has_meta(DrawnMoveDue.FORCED)).is_false()
	a.age = 30.2
	assert_bool(DrawnMoveDue.take(a, Vector2.ZERO, 150.0)).is_true()
	assert_object(a.data).is_same(due)
