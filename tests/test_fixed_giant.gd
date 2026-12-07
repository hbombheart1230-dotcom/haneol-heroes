extends GdUnitTestSuite
## 고정 거대형 (FixedGiant, 명량 구루시마): 조류가 영웅을 밀고, 물때(큰 박자 시작)마다 뒤집히며,
## 정해진 포격을 친 뒤 open_time초 동안만 제대로 맞고 (그 밖엔 × closed_mult), 쓰러지면 조류를 거둔다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/myeongnyang_kurushima.tres")

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 300)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyAttack.clock = Callable()


func _giant() -> Array:
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	var d := FixedGiantData.new()
	d.current_speed = 70.0
	d.current_dir = Vector2.RIGHT
	d.open_after = PackedStringArray(["cannon"])
	d.open_time = 3.0
	d.closed_mult = 0.0
	return [b, FixedGiant.attach(b, sp, d)]


func test_current_pushes_hero_and_flips_on_beat() -> void:
	var r := _giant()
	var b: Enemy = r[0]
	var g: FixedGiant = r[1]
	g.tick(0.05)
	assert_vector(FixedGiant.drift(player)).is_equal(Vector2(70, 0))
	var bb := BossBigBeat.attach(b, BOSS.boss_feel.big_beat)
	bb.state = BossBigBeat.State.DOWN  # 물때가 실제로 시작됨 (started)
	g.tick(0.05)
	assert_vector(FixedGiant.drift(player)).is_equal(Vector2(-70, 0))
	g.tick(0.05)
	assert_vector(FixedGiant.drift(player)).is_equal(Vector2(-70, 0))  # 큰 박자 동안 한 번만
	bb.state = BossBigBeat.State.WAIT
	g.tick(0.05)
	bb.state = BossBigBeat.State.RUN  # 외침만 (예고 시작 전): 뒤집지 않음
	g.tick(0.05)
	assert_vector(FixedGiant.drift(player)).is_equal(Vector2(-70, 0))
	bb.state = BossBigBeat.State.DOWN
	g.tick(0.05)
	assert_vector(FixedGiant.drift(player)).is_equal(Vector2(70, 0))


func test_deck_opens_only_after_cannon_strike() -> void:
	var r := _giant()
	var b: Enemy = r[0]
	var g: FixedGiant = r[1]
	g.tick(0.05)
	assert_float(FixedGiant.mult(b)).is_equal(0.0)  # 뱃전이 높을 땐 안 맞음
	var cannon: EnemyAttackData = null
	for a: EnemyAttackData in BOSS.patterns:
		if a.resource_name == "cannon":
			cannon = a
	assert_object(cannon).is_not_null()
	b.attack.data = cannon
	b.attack._since_strike = 5.0
	g.tick(0.05)  # 아직 안 침
	assert_bool(g.is_open()).is_false()
	b.attack._since_strike = 0.0  # 막 쳤다
	g.tick(0.05)
	assert_bool(g.is_open()).is_true()
	assert_float(FixedGiant.mult(b)).is_equal(1.0)
	assert_int(int(b.get_meta(FixedGiant.OPENS, 0))).is_equal(1)
	for i in 30:
		b.attack._since_strike += 0.05
		g.tick(0.05)
	assert_float(g.sink_k).is_equal(1.0)  # 내려앉음 (그림)
	assert_float(FixedGiant.sink(b)).is_greater(0.0)
	for i in 40:
		b.attack._since_strike += 0.05
		g.tick(0.05)
	assert_bool(g.is_open()).is_false()  # 3초 뒤 다시 닫힘
	assert_float(FixedGiant.mult(b)).is_equal(0.0)


func test_other_attack_does_not_open_and_death_clears_current() -> void:
	var r := _giant()
	var b: Enemy = r[0]
	var g: FixedGiant = r[1]
	g.tick(0.05)
	b.attack.data = BOSS.patterns[0]  # 팔 휘두르기
	b.attack._since_strike = 0.0
	g.tick(0.05)
	assert_bool(g.is_open()).is_false()
	b.health.kill()
	g.tick(0.05)
	assert_bool(player.has_meta(FixedGiant.CURRENT)).is_false()
	assert_float(FixedGiant.mult(null)).is_equal(1.0)  # 고정 거대형이 아니면 1
