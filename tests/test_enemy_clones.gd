extends GdUnitTestSuite
## 분신 (노량 붉은 자객, CloneData·EnemyClones): 영웅이 다가오면 가짜 둘 + 진짜는 세 자리 가운데 하나, 가짜는 치지 않고
## 한 대 맞으면 연기로 사라짐 (처치 신호 없음), 진짜가 쓰러지면 가짜도 사라짐, 진짜만 발밑 그림자.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const ASSASSIN := preload("res://data/enemies/noryang_assassin.tres")

var sp: EnemySpawner
var player: Player


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.set_process(false)
	sp.set_physics_process(false)
	add_child(sp)


func _real(at: Vector2) -> Enemy:
	var e := sp.spawn_at(ASSASSIN, at)
	e.set_physics_process(false)
	return e


func _decoys() -> Array:
	return sp.get_children().filter(func(c: Node) -> bool: return c is Enemy and EnemyClones.is_decoy(c) and not c.is_queued_for_deletion())


func test_assassin_has_clones() -> void:
	assert_object(ASSASSIN.clones).is_not_null()
	assert_int(ASSASSIN.clones.count).is_equal(2)


func test_decoy_data_is_harmless() -> void:
	var d := EnemyClones.decoy_data(ASSASSIN)
	assert_int(d.contact_damage).is_equal(0)
	assert_int(d.xp).is_equal(0)
	assert_int(d.attack.damage).is_equal(0)
	assert_float(d.attack.trigger_range).is_equal(0.0)
	assert_object(d.clones).is_null()
	assert_float(d.move_speed).is_equal(ASSASSIN.move_speed)  # 걸음은 같음
	assert_object(EnemyClones.decoy_data(ASSASSIN)).is_same(d)  # 한 번만 만듦


func test_split_makes_two_and_shuffles() -> void:
	player.global_position = Vector2(0, 0)
	var e := _real(Vector2(0, -200))
	var n := e.get_node(String(EnemyClones.NODE)) as EnemyClones
	n.split(player.global_position)
	var ds := _decoys()
	assert_int(ds.size()).is_equal(2)
	var spots := [Vector2(0, -200), Vector2(120, -200), Vector2(-120, -200)]
	for x: Enemy in ds + [e]:
		assert_bool(spots.any(func(s: Vector2) -> bool: return s.distance_to(x.global_position) < 2.0)).is_true()
	for x: Enemy in ds:
		assert_bool(x.health.killable).is_false()
		assert_float(x.modulate.a).is_less(1.0)  # 가짜는 살짝 비침
	assert_float(e.modulate.a).is_equal(1.0)


func test_decoy_vanishes_on_hit_without_kill() -> void:
	player.global_position = Vector2.ZERO
	var e := _real(Vector2(0, -200))
	(e.get_node(String(EnemyClones.NODE)) as EnemyClones).split(Vector2.ZERO)
	var d: Enemy = _decoys()[0]
	var killed := [false]
	d.killed.connect(func(_x: Enemy) -> void: killed[0] = true)
	d.health.damage(5)
	assert_bool(d.is_queued_for_deletion()).is_true()
	assert_bool(killed[0]).is_false()


func test_decoy_vanishes_on_lethal_hit() -> void:  # 체력 이상 한 방: damaged 없이 not_killable만 (독립 검토)
	var e := _real(Vector2(0, -200))
	(e.get_node(String(EnemyClones.NODE)) as EnemyClones).split(Vector2.ZERO)
	var d: Enemy = _decoys()[0]
	d.health.damage(d.health.current + 50)
	assert_bool(d.is_queued_for_deletion()).is_true()


func test_real_retreat_clears_decoys() -> void:
	var e := _real(Vector2(0, -200))
	var n := e.get_node(String(EnemyClones.NODE)) as EnemyClones
	n.split(Vector2.ZERO)
	e.set_meta(EnemyDeathPose.META, true)
	n._physics_process(0.016)
	assert_int(_decoys().size()).is_equal(0)


func test_real_death_clears_decoys() -> void:
	var e := _real(Vector2(0, -200))
	var n := e.get_node(String(EnemyClones.NODE)) as EnemyClones
	n.split(Vector2.ZERO)
	assert_int(_decoys().size()).is_equal(2)
	e.health.damage(9999)
	n._physics_process(0.016)
	assert_int(_decoys().size()).is_equal(0)


func test_splits_when_hero_near_then_waits() -> void:
	player.global_position = Vector2.ZERO
	var e := _real(Vector2(0, -600))
	var n := e.get_node(String(EnemyClones.NODE)) as EnemyClones
	n._physics_process(0.1)
	assert_int(_decoys().size()).is_equal(0)  # 멀면 안 나뉨
	e.global_position = Vector2(0, -200)
	n._physics_process(0.1)
	assert_int(_decoys().size()).is_equal(2)
	n._life = 0.0
	n._physics_process(0.1)  # 남는 시간 끝: 사라짐
	assert_int(_decoys().size()).is_equal(0)
	n._physics_process(0.1)
	assert_int(_decoys().size()).is_equal(0)  # every초 기다림


func test_freed_decoy_is_dropped_without_error() -> void:  # 18.8 지옥 노량 시뮬: filter 결과를 Array[Enemy]에 넣다 SCRIPT ERROR (assign으로)
	var e := _real(Vector2(0, -200))
	var n := e.get_node(String(EnemyClones.NODE)) as EnemyClones
	n.split(Vector2.ZERO)
	var ds := _decoys()
	(ds[0] as Node).free()
	n._physics_process(0.016)
	assert_int(n._decoys.size()).is_equal(1)
	assert_bool(n._decoys.is_typed()).is_true()


func test_clear_skips_freed_decoy() -> void:  # 19.0 노량 보통 시뮬: 풀린 가짜에 vanish → SCRIPT ERROR로 _clear가 멈춰 남은 가짜가 안 사라짐
	var e := _real(Vector2(0, -200))
	var n := e.get_node(String(EnemyClones.NODE)) as EnemyClones
	n.split(Vector2.ZERO)
	assert_int(n._decoys.size()).is_equal(2)
	var last: Enemy = n._decoys[1]
	(n._decoys[0] as Node).free()
	n._clear()
	assert_bool(last.is_queued_for_deletion()).is_true()
	assert_int(n._decoys.size()).is_equal(0)


## 분신이 산 채 진짜가 트리에서 빠질 때: 잔상 노드를 만들다 못 붙여 남기지 않는다 (22.1, 21.1부터 있던 누수).
func test_leaving_tree_with_live_decoys_leaves_no_orphan() -> void:
	player.global_position = Vector2.ZERO
	var e := _real(Vector2(0, -200))
	(e.get_node(String(EnemyClones.NODE)) as EnemyClones).split(Vector2.ZERO)
	assert_int(_decoys().size()).is_equal(2)
	var before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var sp := e.get_parent()
	sp.remove_child(e)
	e.free()
	assert_int(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - before).override_failure_message("잔상 노드가 남음").is_equal(0)

