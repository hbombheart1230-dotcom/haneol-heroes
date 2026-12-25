extends GdUnitTestSuite
## 중장이 같은 공격을 잇달아 내지 않는다 (BossPatternPicker.pick_fresh, 12-25). 전에는 바로 앞 '타'의 종류만 봐서 모리는 칼 던지기 88%,
## 4군 기마는 말 위 베기 75%였다 (보통 네 판). 대장은 그대로.

const K := EnemyAttackData.Kind


func _atk(kind: int, reach: float, tail: EnemyAttackData = null) -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = kind
	d.trigger_range = reach
	d.damage = 5
	d.follow_up = tail
	return d


func _pick(list: Array, last: int, head: EnemyAttackData, dist: float, stop := 0.0) -> Array:
	var out: Array = []
	for i in 20:
		var got := BossPatternPicker.pick_fresh(list, last, head, dist, i / 20.0, stop)
		if not out.has(got):
			out.append(got)
	return out


## 모리: 던지기의 끝 타는 바닥 터짐(SLAM)이라 던지기가 또 뽑혔다.
func test_a_volley_that_ends_in_another_kind_is_not_repeated() -> void:
	var throw := _atk(K.SHOOT, 480.0, _atk(K.SLAM, 900.0))
	var cut := _atk(K.THRUST, 300.0)
	assert_array(_pick([cut, throw], K.SLAM, throw, 200.0)).is_equal([cut])
	assert_array(_pick([cut, throw], K.THRUST, cut, 200.0)).is_equal([throw])


## 4군 기마: 베기의 끝 타가 돌진이라 돌진이 빠지고 베기만 남았다.
func test_the_only_other_attack_is_used_even_if_its_kind_was_the_last_hit() -> void:
	var cut := _atk(K.CONE, 200.0, _atk(K.CHARGE, 300.0))
	var ride := _atk(K.CHARGE, 300.0)
	assert_array(_pick([cut, ride], K.CHARGE, cut, 150.0)).is_equal([ride])


## 모두 같은 종류인 중장 (쓰시마 모래·두꺼비: 장판과 북이 다 내려치기)도 번갈아.
func test_same_kind_lists_take_turns() -> void:
	var sand := _atk(K.SLAM, 420.0)
	var drum := _atk(K.SLAM, 320.0)
	assert_array(_pick([sand, drum], K.SLAM, sand, 200.0)).is_equal([drum])


## 안 닿으면 다른 공격을 골라 두고 걸어 들어간다 (가운데 거리에서 같은 공격으로 굳지 않는다 — 독립 검토).
## 거리를 두는 중장은, 멈추는 자리에서도 다른 것이 안 닿을 때만 닿는 것을 또 쓴다.
func test_walkers_step_in_and_only_standoff_mids_repeat_what_reaches() -> void:
	var throw := _atk(K.SHOOT, 480.0)
	var cut := _atk(K.THRUST, 300.0)
	assert_array(_pick([cut, throw], K.SHOOT, throw, 420.0)).is_equal([cut])
	assert_array(_pick([cut, throw], K.SHOOT, throw, 420.0, 340.0)).is_equal([throw])
	assert_array(_pick([cut, throw], K.SHOOT, throw, 420.0, 280.0)).is_equal([cut])  # 280까지 들어오면 닿는다
	assert_array(_pick([throw], K.SHOOT, throw, 100.0)).is_equal([throw])


## 멈추는 자리에서 안 닿는 것만 남았으면, 종류가 바로 앞 타와 같아도 닿는 다른 것을 낸다 (요동 나팔수: 330에서 서 있던 틈).
func test_standoff_mids_do_not_wait_for_a_horn_that_cannot_reach() -> void:
	var horn := _atk(K.SHOCKWAVE, 310.0)
	var small := _atk(K.SHOCKWAVE, 310.0)
	var stone := _atk(K.SLAM, 400.0)
	assert_array(_pick([horn, small, stone], K.SLAM, horn, 330.0, 360.0)).is_equal([stone])


## 큰 공격과 거기서 나온 작은 공격은 같은 동작이라, 다른 종류가 있으면 멀어도 그것을 고른다.
func test_a_smaller_copy_of_the_same_move_is_not_an_answer() -> void:
	var bash := _atk(K.SHOCKWAVE, 200.0)
	var rush := _atk(K.CHARGE, 440.0)
	var small := _atk(K.CHARGE, 340.0)
	assert_array(_pick([bash, rush, small], K.CHARGE, rush, 280.0)).is_equal([bash])


## 멀 때만·다시 쓰기 기다림은 그대로 지킨다.
func test_min_range_and_reuse_still_hold() -> void:
	var a := _atk(K.CONE, 300.0)
	var far := _atk(K.CHARGE, 500.0)
	far.min_range = 250.0
	var slow := _atk(K.SLAM, 300.0)
	slow.reuse_after = 20.0
	assert_array(_pick([a, far], K.CONE, a, 100.0)).is_equal([a])
	assert_object(BossPatternPicker.pick_fresh([a, slow], K.CONE, a, 100.0, 0.0, 0.0, {BossPatternPicker.key_of(slow): 5.0}, 10.0)).is_same(a)
	assert_object(BossPatternPicker.pick_fresh([a, slow], K.CONE, a, 100.0, 0.0, 0.0, {BossPatternPicker.key_of(slow): 5.0}, 30.0)).is_same(slow)


## 첫 타만 적는다 (이어치기 다음 타는 아님). 표시가 없는 적(대장)은 예전 고르기와 똑같다.
func test_bosses_pick_exactly_as_before() -> void:
	var throw := _atk(K.SHOOT, 480.0, _atk(K.SLAM, 900.0))
	var cut := _atk(K.THRUST, 300.0)
	var a := EnemyAttack.new(cut)
	a.set_patterns([cut, throw])
	a.last_kind = K.SLAM
	a.set_meta(BossPatternPicker.HEAD, throw)
	for i in 20:
		assert_object(BossPatternPicker.next_of(a, 200.0, i / 20.0)).is_same(BossPatternPicker.pick([cut, throw], K.SLAM, 200.0, i / 20.0))
	a.set_meta(BossPatternPicker.FRESH_HEAD, 0.0)
	for i in 20:
		assert_object(BossPatternPicker.next_of(a, 200.0, i / 20.0)).is_same(cut)


func test_begin_remembers_the_first_hit_only() -> void:
	var tail := _atk(K.SLAM, 900.0)
	var a := EnemyAttack.new(_atk(K.SHOOT, 480.0, tail))
	var head := a.data
	var p: Player = auto_free(Player.new())
	add_child(p)
	assert_bool(a.begin_windup(Vector2(50, 0), p)).is_true()
	assert_object(a.get_meta(BossPatternPicker.HEAD)).is_same(head)
	a.cancel()
	a.data = tail
	a._chained = true
	assert_bool(a.begin_windup(Vector2(50, 0), p)).is_true()
	assert_object(a.get_meta(BossPatternPicker.HEAD)).is_same(head)
	a.cancel()


## 사슬 가운데서 끊긴 뒤 뒤 타부터 다시 시작해도 '바로 앞 공격'은 그 사슬의 첫 타다.
func test_a_broken_chain_keeps_its_head() -> void:
	var tail := _atk(K.SLAM, 900.0)
	var throw := _atk(K.SHOOT, 480.0, tail)
	var a := EnemyAttack.new(throw)
	var p: Player = auto_free(Player.new())
	add_child(p)
	assert_bool(a.begin_windup(Vector2(50, 0), p)).is_true()
	a.cancel()
	a.data = tail  # 뒤 타의 예고가 끊겼다: data는 그대로, 이어치기 표시는 꺼짐
	assert_bool(a.begin_windup(Vector2(50, 0), p)).is_true()
	assert_object(a.get_meta(BossPatternPicker.HEAD)).is_same(throw)
	a.cancel()
	var other := _atk(K.CONE, 900.0)
	a.data = other
	assert_bool(a.begin_windup(Vector2(50, 0), p)).is_true()
	assert_object(a.get_meta(BossPatternPicker.HEAD)).is_same(other)
	a.cancel()


## 바꿔 끼웠다 되돌리는 문도 고르기와 같은 규칙.
func test_restore_does_not_throw_a_fair_pick_away() -> void:
	var cut := _atk(K.CONE, 200.0, _atk(K.CHARGE, 300.0))
	var ride := _atk(K.CHARGE, 300.0)
	var a := EnemyAttack.new(cut)
	a.set_patterns([cut, ride])
	a.last_kind = K.CHARGE
	a.set_meta(BossPatternPicker.HEAD, cut)
	a.set_meta(BossPatternPicker.FRESH_HEAD, 0.0)
	AttackSwap.restore(a, ride)
	assert_object(a.data).is_same(ride)


## 진짜 자료의 중장: 어느 거리에서도 다른 공격이 있으면 첫 타가 이어지지 않는다 (거리를 두는 중장이 하나만 닿는 때만 빼고).
func test_real_mids_never_repeat_at_any_distance() -> void:
	for id: String in ["myeong_shadow", "fg_rider", "my_vice_admiral", "elite_warrior", "jurchen_elite", "waegun_elite", "cc_mantis", "myeong_inferno", "jurchen_horn", "silla_shaman", "yodong_horn"]:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		var stop := d.preferred_range + EnemySteer.RANGE_BAND if d.preferred_range > 0.0 else 0.0
		var list := d.patterns
		for head: EnemyAttackData in list:
			var tail := head
			while tail.follow_up:
				tail = tail.follow_up
			for dist: float in [80.0, 150.0, 250.0, 350.0, 450.0]:
				if list.any(func(x: EnemyAttackData) -> bool: return x != head and dist >= x.min_range and x.reuse_after <= 0.0):
					assert_bool(_pick(list, BossPatternPicker.shape_of(tail), head, dist, stop).has(head)).override_failure_message("%s %.0f" % [id, dist]).is_false()


## 무대에 붙는 중장에만 켜진다.
func test_only_mid_bosses_get_the_rule() -> void:
	var p: Player = auto_free(Player.new())
	add_child(p)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = p
	add_child(sp)
	sp.set_physics_process(false)
	for c: Array in [["myeong_shadow", true], ["waegun_commander", false]]:
		var e := sp.spawn_at(load("res://data/enemies/%s.tres" % c[0]), Vector2(200, 0))
		BossStaging.attach(sp, e)
		assert_bool(e.attack.has_meta(BossPatternPicker.FRESH_HEAD)).override_failure_message(c[0]).is_equal(c[1])
