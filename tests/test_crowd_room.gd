extends GdUnitTestSuite
## 겹친 순간 재기 (CrowdRoom, 재는 도구): 빈 자리 셈과 겹침 하나의 기록.

const HERO := Vector2(1000, 1000)

var none: Array[Vector2] = []


func before_test() -> void:
	GruntSquads._ground = PackedVector2Array()


## 영웅에게서 off만큼 떨어져 서서 aim을 내리치려는 졸병 (예고 반지름 50).
func _foe(off: Vector2, aim: Vector2) -> Enemy:
	var e: Enemy = load("res://scenes/enemy.tscn").instantiate()
	e.data = load("res://data/enemies/chaser.tres")
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = HERO + off
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SLAM
	d.radius = 50.0
	e.attack.data = d
	e.attack.target_point = aim
	return e


func test_nothing_in_the_air_is_all_free() -> void:
	assert_array(CrowdRoom.room(HERO, [], none)).is_equal([100, 0, 100])


## 반지름 50이 가운데를 덮으면 가운데와 40의 고리 (17자리)가 막히고, 가장 가까운 빈 자리는 80이다.
func test_a_circle_on_the_hero_takes_the_inner_ring() -> void:
	var live := [[_foe(Vector2(90, 0), HERO), "tr", "s1"]]
	assert_array(CrowdRoom.room(HERO, live, none)).is_equal([65, 80, 65])


## 걸을 수 없는 곳은 빈 자리가 아니다.
func test_ground_outside_is_not_free() -> void:
	GruntSquads._ground = PackedVector2Array([HERO + Vector2(5, -500), HERO + Vector2(500, -500), HERO + Vector2(500, 500), HERO + Vector2(5, 500)])
	var r := CrowdRoom.room(HERO, [], none)
	assert_int(r[0]).is_less(50)
	assert_int(r[1]).is_equal(40)
	GruntSquads._ground = PackedVector2Array()


## 넷이 함께 떠 있을 때만 적고, 한 겹침은 한 줄이다.
func test_four_tells_make_one_record() -> void:
	var c := CrowdRoom.new()
	var live := []
	for i in 4:
		live.append([_foe(Vector2(90, 0).rotated(PI * 0.5 * i), HERO), "tr", "s%d" % (i / 2)])
	c.tick(1.0, HERO, live.slice(0, 3), none)
	assert_array(c._open).is_empty()
	c.tick(1.1, HERO, live, none)
	c.tick(1.2, HERO, live, none)
	c.tick(1.3, HERO, [], none)
	assert_int(c._out.size()).is_equal(1)
	assert_str(c._out[0]).starts_with("1.10:0.20:65:80:65:80:65:2:0:0:0:0:tr.0.s0.0.0.1,")
