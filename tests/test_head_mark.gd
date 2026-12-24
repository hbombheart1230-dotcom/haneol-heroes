extends GdUnitTestSuite
## 머리 위 작은 표식 (HeadMark, 12-24): 큰 적에게만 · 한 번에 하나 · 앞선 것이 이김.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")


func _enemy(id: String) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load("res://data/enemies/%s.tres" % id)
	add_child(auto_free(e))
	e.set_physics_process(false)
	return e


func test_front_kind_wins_and_time_runs_out() -> void:
	var u := {HeadMark.Kind.CUTS: INF, HeadMark.Kind.HURT_MORE: 5.0, HeadMark.Kind.PAIR: 1.0}
	assert_int(HeadMark.pick(u, 0.5)).is_equal(HeadMark.Kind.PAIR)
	assert_int(HeadMark.pick(u, 2.0)).is_equal(HeadMark.Kind.HURT_MORE)
	assert_int(HeadMark.pick(u, 6.0)).is_equal(HeadMark.Kind.CUTS)
	assert_int(HeadMark.pick({}, 0.0)).is_equal(-1)


func test_only_big_enemies_wear_marks() -> void:
	assert_bool(HeadMark.put(_enemy("waegun_soldier"), HeadMark.Kind.HURT_MORE, 2.0)).is_false()
	for id in ["waegun_elite", "waegun_commander", "tsushima_pirate_chief"]:
		var e := _enemy(id)
		assert_bool(HeadMark.put(e, HeadMark.Kind.HURT_MORE, 2.0)).override_failure_message(id).is_true()
		assert_object(HeadMark.of(e)).is_not_null()


func test_reserved_kinds_do_not_show_without_art() -> void:
	var e := _enemy("waegun_commander")
	for k in [HeadMark.Kind.WET, HeadMark.Kind.SLOW]:
		assert_bool(HeadMark.put(e, k, 2.0)).is_false()
	assert_object(HeadMark.of(e)).is_null()


func test_more_damage_mark_comes_with_the_damage() -> void:
	var e := _enemy("waegun_commander")
	assert_bool(DamageMark.put(e, 0.1, 2.0)).is_true()
	assert_int(HeadMark.pick(HeadMark.of(e)._until, EnemyAttack.now_sec())).is_equal(HeadMark.Kind.HURT_MORE)


func test_hold_turns_off() -> void:
	var e := _enemy("waegun_commander")
	assert_bool(HeadMark.hold(e, HeadMark.Kind.BUGS, true)).is_true()
	HeadMark.hold(e, HeadMark.Kind.BUGS, false)
	assert_int(HeadMark.pick(HeadMark.of(e)._until, 0.0)).is_equal(-1)


func test_colours_keep_the_rules() -> void:
	var d := HeadMarkData.get_default()
	for c: Color in [d.hurt_color, d.cut_color, d.cut_ready, d.pair_color]:
		assert_bool(c.r > 0.6 and c.g < 0.4 and c.b < 0.4).is_false()  # 빨강은 예고만
		assert_bool(c.r > 0.4 and c.b > 0.5 and c.g < c.r * 0.7).is_false()  # 보라는 사임당 나비만
