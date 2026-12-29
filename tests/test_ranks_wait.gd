extends GdUnitTestSuite
## 대장전 대형이 적장을 덜 치게 하지 않는다 (37): 미리 떠나고, 닿는 자리에서 차례를 기다리고, 오래 못 닿으면 한 번에 하나만 곧장 들어간다.

const ENEMY := preload("res://scenes/enemy.tscn")

var _now := 0.0


func before_test() -> void:
	_now = 100.0
	EnemyAttack.clock = func() -> float: return _now
	CommanderSpacing.override = CommanderSpacing.data().duplicate() as CommanderSpacingData
	CommanderSpacing.override.rank_give_up = 1.0
	CommanderSpacing.override.rank_early = 1.0
	CommanderSpacing.override.rank_stay = true
	CommanderMoves.reset()


func after_test() -> void:
	EnemyAttack.clock = Callable()
	CommanderSpacing.override = null
	CommanderMoves.reset()


## 영웅 하나와 중장 여럿 (모두 칠 채비, 사거리 밖).
func _world(at: Array) -> Array:
	var root: Node2D = auto_free(Node2D.new())
	add_child(root)
	var p := Player.new()
	root.add_child(p)
	p.set_physics_process(false)
	var who: Array[Enemy] = []
	for q: Vector2 in at:
		var e := ENEMY.instantiate() as Enemy
		e.data = load("res://data/enemies/waegun_heavy.tres") as EnemyData
		e.target = p
		e.position = q
		root.add_child(e)
		e.set_physics_process(false)
		e.attack._cooldown = 0.0
		who.append(e)
	return [p, who]


func _pass(e: Enemy, p: Player, secs: float) -> bool:
	var out := false
	for i in int(secs * 60.0):
		_now += 1.0 / 60.0
		out = RanksStrike.press(e, p)
	return out


func test_goes_straight_in_after_a_second() -> void:
	var w := _world([Vector2(300, 0)])
	var e: Enemy = w[1][0]
	assert_bool(_pass(e, w[0], 0.8)).is_false()
	assert_bool(_pass(e, w[0], 0.4)).is_true()
	assert_bool(RanksStrike.pressing(e)).is_true()


func test_only_one_at_a_time() -> void:
	var w := _world([Vector2(300, 0), Vector2(-300, 0)])
	var a: Enemy = w[1][0]
	var b: Enemy = w[1][1]
	for i in 90:
		_now += 1.0 / 60.0
		RanksStrike.press(a, w[0])
		RanksStrike.press(b, w[0])
	assert_bool(RanksStrike.pressing(a)).is_true()
	assert_bool(RanksStrike.pressing(b)).is_false()
	a.attack.state = EnemyAttack.State.WINDUP  # 앞선 하나가 치는 동안도 기다린다
	assert_bool(_pass(b, w[0], 1.0)).is_false()
	a.attack.state = EnemyAttack.State.READY  # 치고 나왔다 (들어가던 표시는 끝났다)
	assert_bool(_pass(b, w[0], 0.1)).is_true()


func test_never_presses_while_resting_or_in_reach() -> void:
	var w := _world([Vector2(300, 0), Vector2(120, 0)])
	var far: Enemy = w[1][0]
	far.attack._cooldown = 100.0
	assert_bool(_pass(far, w[0], 2.0)).is_false()
	assert_bool(_pass(w[1][1], w[0], 2.0)).is_false()


func test_leaves_early_when_far() -> void:
	var w := _world([Vector2(400, 0), Vector2(120, 0)])
	for e: Enemy in w[1]:
		e.attack._cooldown = 1.0
	assert_bool(RanksStrike.leaves(w[1][0], w[0], 143.0)).is_true()
	assert_bool(RanksStrike.leaves(w[1][1], w[0], 143.0)).is_false()


## 대장이 표를 쥐고 있어도 정예가 제 표로 들어온다 (표가 하나면 그동안 자리에 서 있기만 했다). 대장 홀로 규칙은 그대로.
func test_boss_ticket_does_not_stop_the_elite() -> void:
	var w := _world([])
	var p: Player = w[0]
	var who: Array[Enemy] = []
	for c: Array in [["waegun_commander", Vector2(0, -260)], ["waegun_elite", Vector2(0, 420)]]:
		var e := ENEMY.instantiate() as Enemy
		e.data = load("res://data/enemies/%s.tres" % c[0]) as EnemyData
		e.target = p
		e.position = c[1]
		p.get_parent().add_child(e)
		e.set_physics_process(false)
		e.attack._cooldown = 0.0
		who.append(e)
	CommanderFormation.refresh(get_tree(), p)
	assert_bool(BossRanks.on(CommanderFormation.members)).is_true()
	for e in who:
		CommanderEngage.steer(e, p, CommanderMoves.data(), Vector2.ZERO, _now)
	assert_bool(CommanderEngage.has_ticket(who[0])).is_true()
	assert_bool(CommanderEngage.has_ticket(who[1])).is_true()


## 난이도마다 제 값 (12-30): 보통만 끄거나 줄여도 어려움·지옥은 그대로다.
func test_each_mode_uses_its_own_values() -> void:
	var d := CommanderSpacing.override
	d.rank_on_by_mode = PackedInt32Array([0, 1, 1])
	d.rank_early_by_mode = PackedFloat32Array([0.0, 0.5, 1.0])
	d.rank_stay_by_mode = PackedInt32Array([1, 0, 1])
	var w := _world([Vector2(400, 0), Vector2(120, 0)])
	var far: Enemy = w[1][0]
	var near: Enemy = w[1][1]
	var boss := ENEMY.instantiate() as Enemy
	boss.data = load("res://data/enemies/jurchen_chieftain.tres") as EnemyData
	boss.target = w[0]
	boss.position = Vector2(0, -300)
	(w[0] as Player).get_parent().add_child(boss)
	boss.set_physics_process(false)
	var on: Array[bool] = []
	var leaves: Array[bool] = []
	var stays: Array[bool] = []
	for mode in 3:
		for e: Enemy in [boss, far, near]:
			e.difficulty_mode = mode
		_now += 1.0
		CommanderFormation.reset()
		CommanderFormation.refresh(get_tree(), w[0])
		on.append(BossRanks.on(CommanderFormation.members))
		far.attack._cooldown = CommanderMoves.data().engage_lead + 0.7  # 걸을 시간 (1.6초 넘음)의 반이면 떠나고, 몫이 0이면 안 떠난다
		leaves.append(RanksStrike.leaves(far, w[0], 143.0))
		stays.append(RanksStrike.stays(near, w[0]))
	assert_array(on).is_equal([false, true, true])
	assert_array(leaves).is_equal([false, true, true])
	assert_array(stays).is_equal([true, false, true])


## 파일의 기본값은 난이도를 나누기 전과 같다: 켬 · 1.0 · 켬이 세 난이도 모두. 한 값 스위치를 끄면 모두 꺼진다.
func test_the_defaults_change_nothing() -> void:
	var d := (load(CommanderSpacing.PATH) as CommanderSpacingData).duplicate() as CommanderSpacingData
	for mode in 3:
		assert_bool(d.ranks(mode)).is_true()
		assert_float(d.early(mode)).is_equal(1.0)
		assert_bool(d.stay(mode)).is_true()
	d.rank_on = false
	d.rank_early = 0.0
	d.rank_stay = false
	for mode in 3:
		assert_bool(d.ranks(mode)).is_false()
		assert_float(d.early(mode)).is_equal(0.0)
		assert_bool(d.stay(mode)).is_false()
