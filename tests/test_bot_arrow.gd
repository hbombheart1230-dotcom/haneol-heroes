extends GdUnitTestSuite
## 봇 22 후보 (12-26): 날아오는 화살을 보고 비키기 (BotArrow).

const DT := 1.0 / 60.0

var _keep: Dictionary
var _seed: int


func before_test() -> void:
	BossSim.reset_globals()
	_keep = BotHands.P
	_seed = BotRng.game_seed
	BotRng.game_seed = 11
	BotHands.P = BotProfile.of("human")
	BotFloorSee.keep_out = false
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
	assert_float(BotArrow.need(36.0, 360.0, 0.0)).is_equal_approx(0.1, 0.001)


## 멀리서 온 화살은 비키고, 코앞이거나 못 봤거나 반응이 늦으면 맞는다.
func test_steps_off_only_when_seen_in_time() -> void:
	assert_bool(_hit(500.0, 0.2, 0.0)).is_false()
	assert_bool(_hit(500.0, 0.2, 1.0)).is_true()
	assert_bool(_hit(500.0, 0.9, 0.0)).is_true()
	assert_bool(_hit(120.0, 0.2, 0.0)).is_true()


## 걸어서는 늦었고 내닫을 칸도 없으면 헛걸음하지 않는다. 칸이 있으면 튕긴다.
func test_too_late_to_walk_flicks_or_stays() -> void:
	var w := _world(170.0, 0.0, 0.0)
	var p: Player = w["p"]
	p.move_speed = 100.0
	p.dash.charges = 0
	assert_str(_tick(w, [], 0.0)).is_equal("")
	p.dash.charges = p.dash.max_charges
	assert_str(_tick(w, [], 0.0)).is_equal("dash")


## 안 걷는 손은 걷지 않고 끝 무렵에 튕긴다.
func test_non_walker_waits_then_flicks() -> void:
	var w := _world(700.0, 0.0, 0.0)
	BotHands.P["walk"] = false
	BotHands.P.erase("walk_p")
	assert_str(_tick(w, [], 0.0)).is_equal("")
	(w["a"] as EnemyArrow).global_position.x = -150.0
	assert_str(_tick(w, [], 0.0)).is_equal("dash")


## 알아채자마자 튕기는 버릇 (dash_at notice)은 화살에도 그대로다. 내닫아 설 자리가 화살 길이면 반대로 간다.
func test_notice_hand_flicks_at_once_to_the_clear_side() -> void:
	var w := _world(700.0, 0.0, 0.0)
	var p: Player = w["p"]
	BotHands.P["walk"] = false
	BotHands.P.erase("walk_p")
	BotHands.P["dash_at"] = "notice"
	BotHands.P["aim_err"] = 0.0
	var out := SimDodge.side(Vector2.RIGHT, Vector2(700.0, 0.0))
	_arrow(p.get_parent(), Vector2(-700.0, 0.0) + out * p.dash_distance)
	assert_str(_tick(w, [], 0.0)).is_equal("dash")
	assert_float(p.get_dash_direction().dot(out)).is_less(0.0)


## 화살은 적이 하나도 안 남아도 보인다. 보는 것은 움직일 수 없을 때도 한다 (반응 시계가 그때 시작).
func test_looks_while_busy() -> void:
	var w := _world(500.0, 0.3, 0.0)
	var p: Player = w["p"]
	p.walk_locked = true
	assert_str(_tick(w, [], 0.0)).is_equal("")
	p.walk_locked = false
	assert_str(_tick(w, [], 0.2)).is_equal("")  # 아직 반응 전
	assert_str(_tick(w, [], 0.31)).is_equal("walk")


## 비켜 설 자리가 알아챈 예고 안이거나 다른 화살 길이면 다른 쪽으로 간다.
func test_respects_other_dangers() -> void:
	var w := _world(500.0, 0.0, 0.0)
	var p: Player = w["p"]
	assert_str(_tick(w, [], 0.0)).is_equal("walk")
	var free := p.move_input
	assert_float(free.length()).is_equal_approx(1.0, 0.001)
	var danger := EnemyAttack.new()
	danger.data = EnemyAttackData.new()
	danger.data.kind = EnemyAttackData.Kind.SLAM
	danger.data.radius = 40.0
	danger.target_point = p.global_position + free * 60.0
	assert_bool(danger.contains(p.global_position + free * 46.0)).is_true()
	assert_str(_tick(w, [{"a": danger}], 0.0)).is_equal("walk")
	assert_vector(p.move_input).is_equal_approx(-free, Vector2.ONE * 0.001)
	_arrow(p.get_parent(), Vector2(-600.0, 0.0) + free * 50.0)
	assert_str(_tick(w, [], 0.0)).is_equal("walk")
	assert_vector(p.move_input).is_equal_approx(-free, Vector2.ONE * 0.001)


func _tick(w: Dictionary, seen: Array, now: float) -> String:
	return BotArrow.tick(w["bot"], BotArrow.look(w["bot"], [], 0, now), seen, now)


func _arrow(host: Node, at: Vector2) -> EnemyArrow:
	var a := EnemyArrow.new()
	a.speed = 800.0
	host.add_child(a)
	a.global_position = at
	a.set_physics_process(false)
	return a


func _world(dist: float, react: float, miss: float) -> Dictionary:
	BotArrow.reset()
	BotHands.P["react"] = [react, react]
	BotHands.P["miss"] = miss
	BotHands.P["crowd"] = 0.0
	BotHands.P.erase("react_tail")
	BotHands.P["walk_err"] = 0.0
	BotHands.P["walk_p"] = 1.0
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	var p := Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = preload("res://data/heroes/yi_sun_sin.tres")
	host.add_child(p)
	p.set_physics_process(false)
	var a := _arrow(host, Vector2(-dist, 0.0))
	var bot := StageSim.new(self)
	bot.player = p
	return {"p": p, "a": a, "bot": bot}


## 화살 하나를 끝까지 날린다: 닿았나 (걸음은 영웅 빠르기 그대로, 가속 없이).
func _hit(dist: float, react: float, miss: float) -> bool:
	var w := _world(dist, react, miss)
	var p: Player = w["p"]
	var a: EnemyArrow = w["a"]
	p.dash.charges = 0
	var now := 0.0
	for i in 90:
		p.global_position += (p.move_input if _tick(w, [], now) == "walk" else Vector2.ZERO) * p.move_speed * DT
		a.global_position += a.direction * a.speed * DT
		now += DT
		if a.global_position.distance_to(p.global_position) <= a.radius + a.player_radius:
			return true
	return false
