extends GdUnitTestSuite
## 봇 22 후보 (12-26): 날아오는 화살을 보고 옆으로 걷기 (BotArrow).

const DT := 1.0 / 60.0

var _keep: Dictionary
var _seed: int


func before_test() -> void:
	BossSim.reset_globals()
	_keep = BotHands.P
	_seed = BotRng.game_seed
	BotRng.game_seed = 11
	BotHands.P = BotProfile.of("human")
	BotArrow.reset()


func after_test() -> void:
	BotHands.P = _keep
	BotRng.game_seed = _seed
	BotArrow.reset()
	BossSim.reset_globals()


func test_off_unless_asked() -> void:
	assert_bool(BotArrow.ON).is_false()


func test_path_and_need() -> void:
	assert_bool(BotArrow.path(Vector2.ZERO, Vector2.RIGHT, 800.0, Vector2(400, 20), 36.0)[0]).is_true()
	assert_bool(BotArrow.path(Vector2.ZERO, Vector2.RIGHT, 800.0, Vector2(400, 40), 36.0)[0]).is_false()
	assert_bool(BotArrow.path(Vector2.ZERO, Vector2.RIGHT, 800.0, Vector2(-400, 0), 36.0)[0]).is_false()  # 지나간 화살
	assert_float(BotArrow.path(Vector2.ZERO, Vector2.RIGHT, 800.0, Vector2(436, 0), 36.0)[1]).is_equal_approx(0.5, 0.001)
	assert_float(BotArrow.need(0.0, 36.0, 360.0, 0.0)).is_greater(BotArrow.need(30.0, 36.0, 360.0, 0.0))


## 멀리서 온 화살은 비키고, 코앞이거나 못 봤거나 반응이 늦으면 맞는다.
func test_steps_off_only_when_seen_in_time() -> void:
	assert_bool(_hit(500.0, 0.2, 0.0)).is_false()
	assert_bool(_hit(500.0, 0.2, 1.0)).is_true()
	assert_bool(_hit(500.0, 0.9, 0.0)).is_true()
	assert_bool(_hit(120.0, 0.2, 0.0)).is_true()


## 비켜 설 자리가 알아챈 예고 안이면 다른 쪽으로 가고, 모으기 잠금이면 안 비킨다.
func test_respects_other_dangers_and_walk_lock() -> void:
	var w := _world(500.0, 0.1, 0.0)
	var p: Player = w["p"]
	BotArrow.tick(w["bot"], [], [], 0.0)
	var free := BotArrow.tick(w["bot"], [], [], 0.2)
	assert_float(free.length()).is_equal_approx(1.0, 0.001)
	var danger := EnemyAttack.new()
	danger.data = EnemyAttackData.new()
	danger.data.kind = EnemyAttackData.Kind.SLAM
	danger.data.radius = 40.0
	danger.target_point = p.global_position + free * 60.0
	assert_bool(danger.contains(p.global_position + free * 46.0)).is_true()
	assert_vector(BotArrow.tick(w["bot"], [], [{"a": danger}], 0.2)).is_equal_approx(-free, Vector2.ONE * 0.001)
	p.walk_locked = true
	assert_vector(BotArrow.tick(w["bot"], [], [], 0.2)).is_equal(Vector2.ZERO)


func _world(dist: float, react: float, miss: float) -> Dictionary:
	BotArrow.reset()
	BotHands.P["react"] = [react, react]
	BotHands.P["miss"] = miss
	BotHands.P["crowd"] = 0.0
	BotHands.P.erase("react_tail")
	BotHands.P["walk_err"] = 0.0
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	var p := Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = preload("res://data/heroes/yi_sun_sin.tres")
	host.add_child(p)
	p.set_physics_process(false)
	var a := EnemyArrow.new()
	a.speed = 800.0
	a.global_position = Vector2(-dist, 0.0)
	host.add_child(a)
	a.set_physics_process(false)
	var bot := StageSim.new(self)
	bot.player = p
	return {"p": p, "a": a, "bot": bot}


## 화살 하나를 끝까지 날린다: 닿았나 (걸음은 영웅 빠르기 그대로, 가속 없이).
func _hit(dist: float, react: float, miss: float) -> bool:
	var w := _world(dist, react, miss)
	var p: Player = w["p"]
	var a: EnemyArrow = w["a"]
	var now := 0.0
	for i in 90:
		p.global_position += BotArrow.tick(w["bot"], [], [], now) * p.move_speed * DT
		a.global_position += a.direction * a.speed * DT
		now += DT
		if a.global_position.distance_to(p.global_position) <= a.radius + a.player_radius:
			return true
	return false
