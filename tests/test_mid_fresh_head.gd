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


func _pick(list: Array, last: int, head: EnemyAttackData, dist: float) -> Array:
	var out: Array = []
	for i in 20:
		var got := BossPatternPicker.pick_fresh(list, last, head, dist, i / 20.0)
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


## 닿는 것이 하나뿐이면 서서 기다리지 않고 같은 것을 또 쓴다. 다 멀면 예전 고르기 그대로 (다가가는 수).
func test_never_stands_idle_for_an_attack_that_cannot_reach() -> void:
	var throw := _atk(K.SHOOT, 480.0)
	var cut := _atk(K.THRUST, 300.0)
	assert_array(_pick([cut, throw], K.SHOOT, throw, 420.0)).is_equal([throw])
	assert_object(BossPatternPicker.pick_fresh([cut, throw], K.SLAM, throw, 900.0, 0.0)).is_same(BossPatternPicker.pick([cut, throw], K.SLAM, 900.0, 0.0))
	assert_array(_pick([throw], K.SHOOT, throw, 100.0)).is_equal([throw])


## 멀 때만·다시 쓰기 기다림은 그대로 지킨다.
func test_min_range_and_reuse_still_hold() -> void:
	var a := _atk(K.CONE, 300.0)
	var far := _atk(K.CHARGE, 500.0)
	far.min_range = 250.0
	var slow := _atk(K.SLAM, 300.0)
	slow.reuse_after = 20.0
	assert_array(_pick([a, far], K.CONE, a, 100.0)).is_equal([a])
	assert_object(BossPatternPicker.pick_fresh([a, slow], K.CONE, a, 100.0, 0.0, {BossPatternPicker.key_of(slow): 5.0}, 10.0)).is_same(a)
	assert_object(BossPatternPicker.pick_fresh([a, slow], K.CONE, a, 100.0, 0.0, {BossPatternPicker.key_of(slow): 5.0}, 30.0)).is_same(slow)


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
	a.set_meta(BossPatternPicker.FRESH_HEAD, true)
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
