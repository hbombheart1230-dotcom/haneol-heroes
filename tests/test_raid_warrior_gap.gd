extends GdUnitTestSuite
## 돌격 무사와 40초 (사용자 12-28: 다 피해도 내닫기가 바닥나 21초를 버티다 짐): 큰 뛰어들기 사이에 때릴 틈이 몇 초인가.
## 영웅은 칠 때마다 비켜났다가, 예고가 없으면 붙는다. 때릴 틈 = 몸이 맞고(뛰는 동안은 안 맞음) 예고도 없는 시간.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const RAID := preload("res://data/enemies/my_raid_warrior.tres")
const DT := 1.0 / 60.0
const SECONDS := 40.0

var player: Player
var sp: EnemySpawner
var now := 0.0


func before_test() -> void:
	BossSim.reset_globals()
	now = 100.0
	EnemyAttack.clock = func() -> float: return now
	player = auto_free(Player.new())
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


func after_test() -> void:
	EnemyAttack.clock = Callable()
	BossSim.reset_globals()


## 34까지의 자료: 뛰어들기 하나, 회복 1.1초·쉼 1.6초, '피한 자리 다시' 있음, 작은 내려찍기는 꾸러미가 만든다.
func _before() -> EnemyData:
	var d := RAID.duplicate() as EnemyData
	var leap := RAID.patterns[0].duplicate() as EnemyAttackData
	leap.recovery = 1.1
	leap.cooldown = 1.6
	leap.kit_no_read = false
	var list: Array[EnemyAttackData] = [leap]
	d.patterns = list
	d.attack = leap
	return d


## {"big": 큰 공격 수, "all": 친 수, "open": 큰 공격 사이 때릴 틈들, "rest": 큰 공격 뒤 다음 예고까지, "far": 가장 먼 시작 거리 (작은 공격)}
func _fight(d: EnemyData) -> Dictionary:
	var e := sp.spawn_at(d, Vector2(300, 0))
	e.set_physics_process(false)
	player.global_position = Vector2.ZERO
	var out := {"big": 0, "all": 0, "open": [], "rest": [], "far": 0.0}
	var open := 0.0
	var big_at := -1.0
	var strikes := e.attack.strikes
	for i in int(SECONDS / DT):
		now += DT
		var a := e.attack
		var was := a.state
		if was == EnemyAttack.State.WINDUP and a.windup_left() < 0.1:
			var out_way := e.global_position.direction_to(a.target_point).orthogonal()
			player.global_position = a.target_point + (out_way if out_way != Vector2.ZERO else Vector2.LEFT) * 320.0  # 칠 자리와 몸에서 모두 비켜난다
		elif was != EnemyAttack.State.WINDUP and e.global_position.distance_to(player.global_position) > 130.0:
			player.global_position = player.global_position.move_toward(e.global_position, 390.0 * DT)  # 다가간다
		e._physics_process(DT)
		if was == EnemyAttack.State.READY and a.state == EnemyAttack.State.WINDUP:
			if big_at >= 0.0:
				out["rest"].append(now - big_at)
				big_at = -1.0
			if not a.data.leap:
				out["far"] = maxf(out["far"], e.global_position.distance_to(player.global_position))
		if a.strikes != strikes:
			strikes = a.strikes
			out["all"] += 1
			if a.last_struck.has_meta(CommanderKit.BIG):
				if out["big"] > 0:
					out["open"].append(open)
				out["big"] += 1
				open = 0.0
				big_at = now
		if a.state != EnemyAttack.State.WINDUP and e.health.damageable:
			open += DT
	assert_int(player.get_node("Health").current).is_equal(player.get_node("Health").max)  # 다 피했다
	e.free()
	return out


static func _avg(list: Array) -> float:
	return list.reduce(func(s: float, x: float) -> float: return s + x, 0.0) / maxf(list.size(), 1.0)


func test_there_is_a_real_opening_between_leaps() -> void:
	var old := _fight(_before())
	var new := _fight(RAID)
	for r: Array in [["전", old], ["후", new]]:
		var o: Dictionary = r[1]
		print("[돌격 무사 40초] %s: 큰 공격 %d, 친 수 %d, 큰 공격 사이 때릴 틈 평균 %.2f 최소 %.2f, 큰 공격 뒤 다음 예고까지 최소 %.2f, 작은 공격 가장 먼 시작 %.0f"
			% [r[0], o["big"], o["all"], _avg(o["open"]), o["open"].min(), o["rest"].min(), o["far"]])
	assert_int(new["big"]).is_greater(3)  # 여전히 뛰어든다
	assert_float(new["rest"].min()).is_greater_equal(2.39)  # 뛰어든 뒤 2.4초는 새 예고가 없다
	assert_float(old["rest"].min()).is_less(1.5)
	assert_float(new["open"].min()).is_greater(_avg(old["open"]))
	assert_float(new["far"]).is_less_equal(201.0)


## 숨을 고르는 동안: 제자리에 서 있고, 맞는다.
func test_he_stands_and_can_be_hit_while_resting() -> void:
	var e := sp.spawn_at(RAID, Vector2(300, 0))
	e.set_physics_process(false)
	for i in 600:
		now += DT
		if e.attack.windup_left() < 0.1:
			player.global_position = e.global_position + Vector2(-320, 0)
		e._physics_process(DT)
		if e.attack.strikes > 0:
			break
	assert_int(e.attack.strikes).is_equal(1)
	var at := e.global_position
	for i in 130:
		now += DT
		e._physics_process(DT)
		assert_int(e.attack.state).is_equal(EnemyAttack.State.RECOVER)
	assert_bool(e.health.damageable).is_true()
	assert_float(e.global_position.distance_to(at)).is_less(20.0)


## 갑옷이 깨져 회복이 끊기고 다음 공격을 재촉받아도, 내려친 뒤 2.4초 안에는 새 예고가 없다.
func test_a_break_does_not_cut_the_rest_short() -> void:
	var e := sp.spawn_at(RAID, Vector2(300, 0))
	e.set_physics_process(false)
	for i in 600:
		now += DT
		if e.attack.windup_left() < 0.1:
			player.global_position = e.global_position + Vector2(-320, 0)
		e._physics_process(DT)
		if e.attack.strikes > 0:
			break
	assert_int(e.attack.strikes).is_equal(1)
	e.attack.cancel()
	var t := 0.0
	while t < 5.0 and e.attack.state != EnemyAttack.State.WINDUP:
		now += DT
		t += DT
		player.global_position = e.global_position + Vector2(-100, 0)
		e.attack.hurry(0.2)
		e._physics_process(DT)
	assert_float(t).is_between(2.35, 4.5)


## 성질의 고리(발 걸기·한 발 더)가 뛰어들기에 붙어 와도 꾸러미를 지나면 없다. 빠른 베기의 고리는 그대로.
func test_no_trait_link_after_the_leap() -> void:
	var src: Array = []
	for a: EnemyAttackData in RAID.patterns:
		var c := a.duplicate() as EnemyAttackData
		c.follow_up = RAID.patterns[1].duplicate()
		c.follow_up.set_meta(TraitLink.META, true)
		c.follow_gap = 0.3
		src.append(c)
	var out := CommanderKit.shape(src, CommanderKit.Tier.ELITE, CommanderKit.data(), 2)
	assert_object((out[0] as EnemyAttackData).follow_up).is_null()
	assert_object((out[1] as EnemyAttackData).follow_up).is_not_null()
