extends GdUnitTestSuite
## BossStaging.group_cached()는 같은 물리 틀에서 옛 group()과 같은 목록 (대장전 걸음 비용, 12-29).
## 같은 틀 안에서 적이 죽거나 새로 나와도 뒤 중간 우두머리가 옛 값을 보지 않는다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")

var sp: EnemySpawner


func before_test() -> void:
	BossSim.reset_globals()
	var player: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	sp.elite_data = ResourceLoader.load("res://data/enemies/waegun_elite.tres", "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData


func after_test() -> void:
	BossSim.reset_globals()


func _ids(list: Array) -> Array:
	return list.map(func(e: Enemy) -> int: return e.get_instance_id())


func _same(stagings: Array) -> void:
	for s: BossStaging in stagings:
		assert_array(_ids(s.group_cached())).is_equal(_ids(s.group()))


func _three() -> Array:
	var out: Array = []
	for i in 3:
		var m := sp.spawn_elite(Vector2(100 * i, -150))
		assert_object(BossStaging.of(m)).is_not_null()
		out.append(BossStaging.of(m))
	return out


func test_same_as_group_for_each_member() -> void:
	var st := _three()
	assert_int(st[0].group().size()).is_equal(2)
	_same(st)


func test_death_mid_frame_is_seen_by_the_next_member() -> void:
	var st := _three()
	_same(st)  # 목록을 이 틀에 담는다
	var victim: Enemy = st[2].boss
	victim.health.damage(victim.health.max * 10)
	assert_bool(victim.health.is_dead()).is_true()
	_same([st[0]])  # 같은 틀, 앞 중간 우두머리가 이미 봤어도
	_same([st[1]])
	assert_array(_ids(st[0].group_cached())).not_contains(_ids([victim]))


func test_new_member_mid_frame_is_seen() -> void:
	var st := _three()
	_same(st)
	var m := sp.spawn_elite(Vector2(0, 100))
	st.append(BossStaging.of(m))
	_same(st)
	assert_int(st[0].group_cached().size()).is_equal(3)


## 비워 둘 예고 자리는 물리 걸음마다 센다: 같은 그리기 틀의 뒤 걸음에서 하나가 겨누기 시작하면 바로 줄어든다 (12-30).
func test_the_reserve_is_counted_every_step() -> void:
	var st := _three()
	st[0]._physics_process(1.0 / 60.0)
	assert_int(WindupReserve.slots()).is_equal(WindupReserve.for_group([st[0].boss] + st[0].group(), st[0].feel.group_windup_cap))
	var was := WindupReserve.slots()
	assert_int(was).is_greater(0)
	st[1].boss.attack.state = EnemyAttack.State.WINDUP
	st[0]._physics_process(1.0 / 60.0)
	assert_int(WindupReserve.slots()).is_equal(was - 1)
	st[1].boss.attack.state = EnemyAttack.State.READY
