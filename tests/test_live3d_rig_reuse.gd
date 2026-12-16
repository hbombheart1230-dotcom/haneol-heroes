extends GdUnitTestSuite
## 3D 정예 리그 다시 쓰기 (S20 12-15: 노량·명량에서 같은 정예가 물결 내내 거듭 나올 때마다 새 리그 → 등장 프레임 170~315ms).
## 판 시작 예열이 일반 정예는 리그 2개를 숨겨 두고, 쓰러져 지워지는 적의 리그는 처음대로 돌려 다시 숨긴다 (설정마다 KEEP까지).

const Switch := preload("res://scripts/art/live3d/live3d_switch.gd")
const Lib := preload("res://scripts/art/live3d/live3d_library.gd")
const Warm := preload("res://scripts/art/live3d/live3d_warm_rig.gd")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const ELITE := "res://data/enemies/ny_drum_signal.tres"
const BOSS := "res://data/enemies/noryang_shimazu.tres"

var _was: Variant


func before_test() -> void:
	_was = ProjectSettings.get_setting(Switch.SETTING, true)
	ProjectSettings.set_setting(Switch.SETTING, true)


func after_test() -> void:
	EnemySprite3D.warm([])
	Warm.clear_current()
	ProjectSettings.set_setting(Switch.SETTING, _was)


func test_warm_count_two_for_plain_elites_only() -> void:
	assert_int(EnemySprite3D.warm_count(load(ELITE))).is_equal(2)
	assert_int(EnemySprite3D.warm_count(load(BOSS))).is_equal(1)


func test_dead_elite_rig_returns_reset_and_is_reused() -> void:
	var d := await _warm(ELITE, 2)
	var a := _enemy(ELITE)
	var b := _enemy(ELITE)
	var c := _enemy(ELITE)  # 셋째는 숨긴 것이 없어 새로 만든다
	var ra: Node = EnemySprite3D.rig_of(a)
	assert_object(ra).is_not_null()
	assert_object(EnemySprite3D.rig_of(c)).is_not_null()
	assert_int(Warm.count(d)).is_equal(0)
	var base: Vector2i = ra.viewport.size
	ra.widen(d.wide_view if d.wide_view > 1.0 else 1.6)  # 쓰러진 몸처럼 화면을 넓혀 둔다
	a.queue_free()
	await get_tree().process_frame
	assert_int(Warm.count(d)).is_equal(1)
	assert_bool(is_instance_valid(ra)).is_true()
	assert_bool(ra.parked()).is_true()
	assert_bool(ra.can_process()).is_false()
	assert_object(ra.viewport.size).is_equal(base)
	var again := _enemy(ELITE)
	assert_object(EnemySprite3D.rig_of(again)).is_same(ra)  # 새로 만들지 않고 그대로
	assert_bool(ra.parked()).is_false()
	assert_object(ra.get_parent()).is_same(again)
	for e: Enemy in [b, c, again, _enemy(ELITE)]:
		e.queue_free()
	await get_tree().process_frame
	assert_int(Warm.count(d)).is_equal(Warm.KEEP)  # 넷이 쓰러져도 설정마다 KEEP까지만 쥔다


func test_rig_freed_when_stage_is_gone() -> void:
	var d := await _warm(ELITE, 2)
	var a := _enemy(ELITE)
	var ra: Node = EnemySprite3D.rig_of(a)
	EnemySprite3D.warm([])  # 다음 판: 지난 예열 노드를 지운다
	EnemySprite3D.warm_rigs(self)
	await get_tree().process_frame
	a.queue_free()
	await get_tree().process_frame
	assert_bool(is_instance_valid(ra)).is_false()  # 둘 곳이 없으면 고아로 남기지 않고 지운다
	assert_int(Warm.count(d)).is_equal(0)


## 그 적 하나로 판 시작 예열을 돌려 숨긴 리그가 want개 될 때까지 기다린다.
func _warm(path: String, want: int) -> Live3DHeroData:
	var e: EnemyData = load(path)
	var d := EnemySprite3D.live_data(e)
	Lib._cache.clear()
	Lib._partial.clear()
	EnemySprite3D.warm([e])
	var holder := auto_free(Node.new()) as Node
	add_child(holder)
	EnemySprite3D.warm_rigs(holder)
	var t0 := Time.get_ticks_msec()
	while Warm.count(d) < want and Time.get_ticks_msec() - t0 < 10000:
		await get_tree().process_frame
	assert_int(Warm.count(d)).is_equal(want)
	return d


func _enemy(path: String) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load(path)
	add_child(auto_free(e))
	return e
