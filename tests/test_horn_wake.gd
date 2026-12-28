extends GdUnitTestSuite
## 요동 뿔나팔이 아군을 깨운 순간의 그림 (36): 정말 깨웠을 때만 (지옥), 깨어난 적마다 발밑 자국 하나. 기절이 줄어드는 몫은 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")

var sp: EnemySpawner


func before_test() -> void:
	var player: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = load("res://data/heroes/gwanggaeto.tres")
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	sp.difficulty_mode = 2
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	BossSim.reset_globals()


func _spawn(id: String, at: Vector2, stun: float = 0.0) -> Enemy:
	var e := sp.spawn_at(load("res://data/enemies/%s.tres" % id) as EnemyData, at)
	e.set_physics_process(false)
	e._stun_left = stun
	return e


func _shown(e: Enemy) -> Array:
	return e.get_parent().get_children().filter(func(c: Node) -> bool: return c is HornWakeFx)


func test_marks_only_the_woken() -> void:
	var horn := _spawn("yodong_horn", Vector2.ZERO)
	var a := _spawn("yodong_soldier", Vector2(100, 0), 2.0)
	var b := _spawn("yodong_soldier", Vector2(-100, 0), 2.0)
	var awake := _spawn("yodong_soldier", Vector2(0, 100))
	var far := _spawn("yodong_soldier", Vector2(0, 600), 2.0)
	EnemyAura.wake(horn, 0.5)
	assert_float(a._stun_left).is_equal_approx(1.0, 0.001)
	assert_float(b._stun_left).is_equal_approx(1.0, 0.001)
	assert_float(far._stun_left).is_equal_approx(2.0, 0.001)
	assert_float(awake._stun_left).is_equal(0.0)
	var fx := _shown(horn)
	assert_int(fx.size()).is_equal(2)  # 소리 결, 발밑 자국
	assert_int((fx[0] as HornWakeFx).strokes.items.size()).is_equal(2)
	var foot := (fx[1] as HornWakeFx).strokes.items
	assert_int(foot.size()).is_equal(2)
	for i in 2:
		var mid: Vector2 = (foot[i]["o"] as Vector2) + (foot[i]["to"] as Vector2) * 0.5
		assert_float(mid.distance_to([a, b][i].global_position)).is_less(a.body_radius * 1.6)


func test_nothing_without_a_wake() -> void:
	var horn := _spawn("yodong_horn", Vector2.ZERO)
	_spawn("yodong_soldier", Vector2(100, 0))
	EnemyAura.wake(horn, 0.5)
	assert_int(_shown(horn).size()).is_equal(0)
	sp.difficulty_mode = 1  # 어려움: 외쳐도 깨우지 않으니 그림도 없다
	var hard := _spawn("yodong_horn", Vector2(900, 0))
	var s := _spawn("yodong_soldier", Vector2(1000, 0), 2.0)
	EnemyAura.wake(hard, 0.5)
	assert_float(s._stun_left).is_equal(2.0)
	assert_int(_shown(hard).size()).is_equal(0)


## 많이 깨워도 획 수는 정해져 있고 (재료의 상한 안), 다 마르면 사라진다.
func test_crowd_is_capped_and_fades() -> void:
	var horn := _spawn("yodong_horn", Vector2.ZERO)
	for i in 14:
		_spawn("yodong_soldier", Vector2.from_angle(TAU * i / 14.0) * 150.0, 2.0)
	EnemyAura.wake(horn, 0.5)
	var d := horn.data.aura.wake_look
	var want := [d.sound_max, d.foot_max]
	for i in 2:
		var fx := _shown(horn)[i] as HornWakeFx
		assert_int(want[i]).is_less_equal([d.sound, d.foot][i].max_count)
		assert_int(fx.strokes.items.size()).is_equal(want[i])
		fx._process(0.4)
		assert_bool(fx.is_queued_for_deletion()).is_false()
		fx._process(1.0)
		assert_bool(fx.is_queued_for_deletion()).is_true()


func test_shader_is_warmed() -> void:
	assert_object(FxWarmup.flow_shader(HornWakeData.new())).is_same(HornWakeFx.SHADER)
