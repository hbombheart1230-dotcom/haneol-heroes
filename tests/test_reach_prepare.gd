extends GdUnitTestSuite
## 주머니 지도(ReachField)를 일꾼 스레드에서 미리 (PocketGuard.prepare): 구역을 넘은 뒤 첫 등장 틀에 만들면 S20에서 120~200ms 끊겼다.
## 미리 만든 지도는 그 자리에서 만든 것과 같고, 막는 원이 다시 지어지면 새로 건다.

const HANSAN := "res://data/stages/hansan_1592.tres"


func _guard() -> Array:
	var st := load(HANSAN) as StageTheme
	var obs: Obstacles = auto_free(Obstacles.new())
	add_child(obs)
	obs.build(st.map_blockers)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.walk_area = st.walk_area
	sp.pockets.obstacles = obs
	return [sp, obs, st]


func test_prepared_field_matches_a_direct_build() -> void:
	var g := _guard()
	var sp: EnemySpawner = g[0]
	var obs: Obstacles = g[1]
	sp.pockets.prepare()
	assert_int(sp.pockets._task).is_greater_equal(0)
	var f := sp.pockets.field()
	assert_int(sp.pockets._task).is_equal(-1)
	var direct := ReachField.build(obs.circles, sp.walk_area, sp.arena_rect, Enemy.ai_data().pocket_hero_r)
	assert_that(f._reach).is_equal(direct._reach)
	assert_that(f._main).is_equal(direct._main)
	assert_object(sp.pockets.field()).is_same(f)


## 원을 다시 지으면 틀 끝에 새로 걸고, 같은 틀에 여러 번 바뀌어도 한 번만.
func test_obstacle_rebuild_queues_one_prepare() -> void:
	var g := _guard()
	var sp: EnemySpawner = g[0]
	var obs: Obstacles = g[1]
	sp.pockets.field()
	await get_tree().process_frame
	obs.add_circle(Vector3(0, 0, 40))
	obs.add_circle(Vector3(100, 0, 40))
	assert_bool(sp.pockets._soon).is_true()
	await get_tree().process_frame
	assert_bool(sp.pockets._soon).is_false()
	assert_int(sp.pockets._task_key[0]).is_equal(obs.version)
	var f := sp.pockets.field()
	var direct := ReachField.build(obs.circles, sp.walk_area, sp.arena_rect, Enemy.ai_data().pocket_hero_r)
	assert_that(f._reach).is_equal(direct._reach)


## 지도가 이미 맞으면 다시 걸지 않는다.
func test_prepare_does_nothing_when_field_is_current() -> void:
	var g := _guard()
	var sp: EnemySpawner = g[0]
	sp.pockets.field()
	sp.pockets.prepare()
	assert_int(sp.pockets._task).is_equal(-1)
