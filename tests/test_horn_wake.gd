extends GdUnitTestSuite
## 요동 뿔나팔이 아군을 깨우는 그림 (36, 지옥에서만): 부는 동안 결이 자라 깨우는 순간 닿고, 깨어난 적마다 발밑 자국 하나. 기절이 줄어드는 몫은 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")

var sp: EnemySpawner
var player: Player


func before_test() -> void:
	player = auto_free(Player.new())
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


## 부는 시간의 k만큼 분 때로.
func _blow(horn: Enemy, k: float) -> void:
	var at := horn.attack
	at.data = horn.data.aura.wake_attack
	at.state = EnemyAttack.State.WINDUP
	at._windup_total = at.data.windup
	at._timer = at.data.windup * (1.0 - k)
	EnemyAura.tick(horn)
	for fx in _shown(horn):
		fx._process(0.0)


func _strike(horn: Enemy) -> void:
	horn.attack.state = EnemyAttack.State.RECOVER
	EnemyAura.wake(horn, 0.5)


func _drawn(fx: HornWakeFx, i: int = 0) -> float:
	return AuraStrokes.drawn(fx.strokes.items[i])


func test_marks_only_the_woken() -> void:
	var horn := _spawn("yodong_horn", Vector2.ZERO)
	var a := _spawn("yodong_soldier", Vector2(100, 0), 2.0)
	var b := _spawn("yodong_soldier", Vector2(-100, 0), 2.0)
	var awake := _spawn("yodong_soldier", Vector2(0, 100))
	var far := _spawn("yodong_soldier", Vector2(0, 600), 2.0)
	horn.data.aura.wake_look.foot.len_jitter = 0.0
	_strike(horn)
	horn.data.aura.wake_look.foot.len_jitter = 0.18
	assert_float(a._stun_left).is_equal_approx(1.0, 0.001)
	assert_float(b._stun_left).is_equal_approx(1.0, 0.001)
	assert_float(far._stun_left).is_equal_approx(2.0, 0.001)
	assert_float(awake._stun_left).is_equal(0.0)
	var fx := _shown(horn)
	assert_int(fx.size()).is_equal(1)  # 분 적이 없으면 발밑 자국만
	var foot := (fx[0] as HornWakeFx).strokes.items
	assert_int(foot.size()).is_equal(2)
	for i in 2:
		var o: Vector2 = foot[i]["o"]
		var to: Vector2 = foot[i]["to"]
		var e: Enemy = [a, b][i]
		assert_float(o.y).is_equal_approx(e.global_position.y + e.body_radius * horn.data.aura.wake_look.foot_down, 0.01)  # 그림자 자리
		assert_float(minf(o.x, o.x + to.x)).is_less(e.global_position.x)
		assert_float(maxf(o.x, o.x + to.x)).is_greater(e.global_position.x)
	assert_float(float(foot[0]["w"])).is_not_equal(float(foot[1]["w"]))


## 부는 동안 자라고, 깨우는 순간부터 arrive초 안에 다 닿는다. 말린 머리는 한 가닥뿐.
func test_sound_grows_and_lands_with_the_wake() -> void:
	var horn := _spawn("yodong_horn", Vector2.ZERO)
	for i in 5:
		_spawn("yodong_soldier", Vector2.from_angle(TAU * i / 5.0) * 150.0, 2.0)
	var d := horn.data.aura.wake_look
	_blow(horn, 0.1)
	var fx := _shown(horn)
	assert_int(fx.size()).is_equal(2)
	assert_int((fx[0] as HornWakeFx).strokes.items.size()).is_equal(1)
	assert_object((fx[0] as HornWakeFx)._tex).is_same(d.curl.painted)
	assert_int((fx[1] as HornWakeFx).strokes.items.size()).is_equal(d.ways.size() - 1)
	assert_object((fx[1] as HornWakeFx)._tex).is_same(d.plain.painted)
	var early := _drawn(fx[0])
	_blow(horn, 1.0)
	assert_int(_shown(horn).size()).is_equal(2)  # 새로 놓지 않는다
	assert_float(_drawn(fx[0])).is_greater(early)
	assert_float(_drawn(fx[0])).is_equal_approx(d.grown, 0.01)
	_strike(horn)
	fx[0]._process(d.arrive)
	fx[1]._process(d.arrive)
	assert_float(_drawn(fx[0])).is_equal_approx(1.0, 0.01)
	assert_float(_drawn(fx[1], 1)).is_equal_approx(1.0, 0.01)
	fx[0]._process(1.0)
	assert_bool(fx[0].is_queued_for_deletion()).is_true()


## 진짜 차례대로 (겨눔 → 침 → 깨움): 치는 틱에 기절이 절반, 결은 닿고 발밑 자국이 찍힌다.
func test_real_blow_lands_on_the_strike() -> void:
	var horn := _spawn("yodong_horn", Vector2.ZERO)
	player.global_position = Vector2(0, 600)
	var a := _spawn("yodong_soldier", Vector2(120, 0), 9.0)
	var b := _spawn("yodong_soldier", Vector2(-120, 0), 9.0)
	horn.attack.data = horn.data.aura.wake_attack
	horn.attack.state = EnemyAttack.State.READY
	assert_bool(horn.attack.begin_windup(horn.global_position, player)).is_true()
	var t := 0
	while a._stun_left > 8.0 and t < 90:
		horn._physics_process(1.0 / 60.0)
		for fx in _shown(horn):
			fx._process(1.0 / 60.0)
		t += 1
	assert_int(t).is_between(50, 58)  # 0.9초
	assert_float(a._stun_left).is_equal_approx(4.5, 0.001)
	assert_float(b._stun_left).is_equal_approx(4.5, 0.001)
	var fx := _shown(horn)
	assert_int(fx.size()).is_equal(3)  # 말린 결, 곧은 결, 발밑
	for i in 6:
		for f in fx:
			f._process(1.0 / 60.0)
	assert_float(_drawn(fx[0])).is_equal_approx(1.0, 0.02)


## 부는 사이 밀려난 적은 따라가고, 스스로 깬 적에게 가던 결은 옅어진다.
func test_sound_follows_and_forgets() -> void:
	var horn := _spawn("yodong_horn", Vector2.ZERO)
	var a := _spawn("yodong_soldier", Vector2(150, 0), 2.0)
	var b := _spawn("yodong_soldier", Vector2(-150, 0), 2.0)
	_blow(horn, 0.1)
	var fx := _shown(horn)
	var who := (fx[1] as HornWakeFx)._to[0].get_ref() as Enemy
	who.global_position += Vector2(0, 60)
	_blow(horn, 0.8)
	var it: Dictionary = (fx[1] as HornWakeFx).strokes.items[0]
	assert_float(((it["o"] as Vector2) + (it["to"] as Vector2)).distance_to(who.global_position)).is_less(who.body_radius + 15.0)
	who._stun_left = 0.0
	_strike(horn)
	fx[1]._process(horn.data.aura.wake_look.arrive)
	assert_float(float(it["a"])).is_equal(0.0)
	assert_float((b if who == a else a)._stun_left).is_equal_approx(1.0, 0.001)


## 불다 끊기면 결은 자라지 않고 사라진다.
func test_cut_horn_drops_the_sound() -> void:
	var horn := _spawn("yodong_horn", Vector2.ZERO)
	for i in 2:
		_spawn("yodong_soldier", Vector2(100 - 200 * i, 0), 2.0)
	_blow(horn, 0.1)
	_blow(horn, 0.5)
	var fx := _shown(horn)[0] as HornWakeFx
	var was := _drawn(fx)
	horn.attack.cancel()
	fx._process(0.05)
	assert_float(_drawn(fx)).is_equal_approx(was, 0.001)
	fx._process(horn.data.aura.wake_look.cut)
	assert_bool(fx.is_queued_for_deletion()).is_true()


## 다 불어 갈 때 기절한 적에게는 결이 자라다 만 채 튀어나오지 않는다 (깨우면 발밑 자국은 찍힌다).
func test_late_sleeper_gets_no_sound() -> void:
	var horn := _spawn("yodong_horn", Vector2.ZERO)
	var s := _spawn("yodong_soldier", Vector2(100, 0))
	_blow(horn, 0.1)
	s._stun_left = 2.0
	_blow(horn, 0.6)
	assert_int(_shown(horn).size()).is_equal(0)
	_strike(horn)
	assert_int(_shown(horn).size()).is_equal(1)


## 보통·어려움: 부는 시간은 그대로, 그림은 없다. 기절도 그대로.
func test_nothing_where_it_does_not_wake() -> void:
	for mode in 2:
		sp.difficulty_mode = mode
		var horn := _spawn("yodong_horn", Vector2(900 * mode, 0))
		var s := _spawn("yodong_soldier", Vector2(900 * mode + 100, 0), 2.0)
		assert_float(horn.data.aura.wake_attack.windup).is_equal_approx(0.9, 0.001)
		_blow(horn, 0.1)
		_blow(horn, 0.6)
		_strike(horn)
		assert_float(s._stun_left).is_equal(2.0)
		assert_int(_shown(horn).size()).is_equal(0)


## 많이 깨워도 획 수는 정해져 있고 (재료의 상한 안), 다 마르면 사라진다.
func test_crowd_is_capped_and_fades() -> void:
	var horn := _spawn("yodong_horn", Vector2.ZERO)
	for i in 14:
		_spawn("yodong_soldier", Vector2.from_angle(TAU * i / 14.0) * 150.0, 2.0)
	_strike(horn)
	var d := horn.data.aura.wake_look
	var fx := _shown(horn)[0] as HornWakeFx
	assert_int(d.foot_max).is_less_equal(d.foot.max_count)
	assert_int(d.ways.size() - 1).is_less_equal(d.plain.max_count)
	assert_int(fx.strokes.items.size()).is_equal(d.foot_max)
	fx._process(0.4)
	assert_bool(fx.is_queued_for_deletion()).is_false()
	fx._process(1.0)
	assert_bool(fx.is_queued_for_deletion()).is_true()


func test_shader_is_warmed() -> void:
	assert_object(FxWarmup.flow_shader(HornWakeData.new())).is_same(HornWakeFx.SHADER)
