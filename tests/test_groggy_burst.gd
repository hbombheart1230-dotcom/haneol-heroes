extends GdUnitTestSuite
## 그로기 끝 밀쳐내기 (BossGroggyBurst, GroggyBurstData) + 화면 끝 밀침 (HeroKnock EDGE, HeroKnockRun.edge_px·ray_to_edge):
## 그로기가 끝나면 터뜨림 예고, 휘청 끝엔 없음, 스위치 끄면 없음, 틈이 안 나면 접음. 맞으면 화면 끝까지 가서 한 번 튕기고 짧게 휘청.
## 숫자는 데이터에서 읽는다.

const DT := 1.0 / 60.0
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")

var player: Player
var sp: EnemySpawner
var now := 100.0
var _was_enabled := true


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	var v := Node2D.new()
	v.name = "PlayerView"
	player.add_child(v)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 150)
	player.health.max = 200
	player.health.current = 200
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	now = 100.0
	EnemyAttack.clock = func() -> float: return now
	_was_enabled = GroggyBurstData.get_default().enabled


func after_test() -> void:
	GroggyBurstData.get_default().enabled = _was_enabled
	EnemyAttack.active_windups = 0
	EnemyAttack.clock = Callable()
	GameTime.reset()


func _boss() -> Enemy:
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	b.attack.state = EnemyAttack.State.READY
	b.attack.hold_left = 0.0
	b.attack._cooldown = 0.0
	b.attack.last_kind = -1
	return b


func _run(p: Player, seconds: float) -> Vector2:
	var pos := Vector2.ZERO
	var t := 0.0
	while t < seconds:
		t += DT
		pos += p.compute_velocity(DT) * DT
	return pos


func test_data_small_damage_edge_knock() -> void:
	var d := GroggyBurstData.get_default()
	assert_bool(d.enabled).is_true()
	assert_object(d.attack).is_not_null()
	assert_int(d.attack.hero_knock).is_equal(HeroKnockData.Knock.EDGE)
	assert_float(d.attack.frame_hp_frac).is_between(0.03, 0.07)  # 체력 5% 안팎
	assert_float(d.attack.windup).is_between(0.3, 0.5)  # 짧은 예고
	assert_int(HeroKnockData.get_default().knock_for(d.attack, true, false)).is_equal(HeroKnockData.Knock.EDGE)


func test_groggy_end_starts_burst_windup() -> void:
	var b := _boss()
	var f := BossFrame.of(b)
	b.set_meta(BossFrame.GROGGY, true)
	BossFrame.end_break(b)
	assert_bool(b.has_meta(BossGroggyBurst.PENDING)).is_true()
	BossGroggyBurst.tick(b, f)
	assert_bool(b.has_meta(BossGroggyBurst.PENDING)).is_false()
	assert_object(b.attack.data).is_same(GroggyBurstData.get_default().attack)
	assert_int(b.attack.state).is_equal(EnemyAttack.State.WINDUP)
	assert_int(int(b.get_meta(BossGroggyBurst.COUNT, 0))).is_equal(1)


func test_plain_break_end_no_burst() -> void:
	var b := _boss()
	BossFrame.end_break(b)  # 휘청 (그로기 아님)
	assert_bool(b.has_meta(BossGroggyBurst.PENDING)).is_false()


func test_switch_off_no_burst() -> void:
	GroggyBurstData.get_default().enabled = false
	var b := _boss()
	b.set_meta(BossFrame.GROGGY, true)
	BossFrame.end_break(b)
	assert_bool(b.has_meta(BossGroggyBurst.PENDING)).is_false()


func test_waits_for_dash_then_gives_up() -> void:
	var b := _boss()
	var f := BossFrame.of(b)
	b.set_meta(BossFrame.GROGGY, true)
	BossFrame.end_break(b)
	player.grant_invulnerability(5.0)  # 무적인 동안은 걸지 않고 기다림
	BossGroggyBurst.tick(b, f)
	assert_bool(b.has_meta(BossGroggyBurst.PENDING)).is_true()
	assert_int(b.attack.state).is_equal(EnemyAttack.State.READY)
	now += GroggyBurstData.get_default().start_window + 0.01
	BossGroggyBurst.tick(b, f)
	assert_bool(b.has_meta(BossGroggyBurst.PENDING)).is_false()  # 접음
	assert_int(b.attack.state).is_equal(EnemyAttack.State.READY)


func test_hit_starts_edge_knock() -> void:
	var b := _boss()
	EnemyActions.control(b, GroggyBurstData.get_default().attack, player)
	assert_bool(player.knock.flying()).is_true()
	assert_int(player.knock.kind).is_equal(HeroKnockData.Knock.EDGE)
	assert_bool(player.knock.holds_camera()).is_true()
	assert_float(player.knock.dir().y).is_greater(0.9)  # 우두머리 반대쪽 (영웅이 아래)


func test_edge_travel_bounce_stagger() -> void:
	var d := HeroKnockData.get_default()
	var p := player
	p.knock.start(HeroKnockData.Knock.EDGE, Vector2.RIGHT, d, 400.0)
	var out := _run(p, d.edge_time + DT * 0.5)
	assert_float(out.x).is_equal_approx(400.0, 3.0)
	assert_int(p.knock.walls).is_equal(1)  # 화면 끝에서 스스로 박힘
	assert_bool(p.knock.take_wall()).is_true()
	assert_bool(p.knock.take_wall()).is_false()  # 한 번만
	var back := _run(p, d.edge_bounce_time + DT)
	assert_float(back.x).is_equal_approx(-d.edge_bounce_px, 3.0)
	assert_int(p.knock.phase).is_equal(HeroKnock.Phase.DOWN)
	_run(p, d.edge_stagger + DT)
	assert_bool(p.knock.active()).is_false()  # 짧은 비틀거림 뒤 바로 움직임 (묶기 없음)
	assert_float(d.edge_stagger).is_less(d.down_time)
	assert_int(p.knock.walls).is_equal(1)


func test_edge_blocked_early_bounces_once() -> void:
	var d := HeroKnockData.get_default()
	var p := player
	p.knock.start(HeroKnockData.Knock.EDGE, Vector2.LEFT, d, 500.0)
	_run(p, d.edge_time * 0.3)
	assert_bool(p.knock.wall_hit()).is_true()  # 전장 끝에 먼저 막힘
	_run(p, d.edge_bounce_time + DT)
	assert_int(p.knock.walls).is_equal(1)
	assert_bool(p.knock.wall_hit()).is_false()


func test_edge_distance_clamped() -> void:
	var d := HeroKnockData.get_default()
	player.knock.start(HeroKnockData.Knock.EDGE, Vector2.RIGHT, d, 5.0)
	assert_float(_run(player, d.edge_time + DT * 0.5).x).is_equal_approx(d.edge_min_px, 3.0)


func test_ray_to_edge() -> void:
	var r := Rect2(-100, -200, 200, 400)
	assert_float(HeroKnockRun.ray_to_edge(Vector2.ZERO, Vector2.RIGHT, r)).is_equal_approx(100.0, 0.01)
	assert_float(HeroKnockRun.ray_to_edge(Vector2.ZERO, Vector2.UP, r)).is_equal_approx(200.0, 0.01)
	assert_float(HeroKnockRun.ray_to_edge(Vector2(50, 0), Vector2(1, 1), r)).is_equal_approx(sqrt(2.0) * 50.0, 0.01)
	assert_float(HeroKnockRun.ray_to_edge(Vector2(500, 0), Vector2.RIGHT, r)).is_equal(0.0)
	assert_float(HeroKnockRun.ray_to_edge(Vector2.ZERO, Vector2.ZERO, r)).is_equal(0.0)


func test_expired_pure() -> void:
	assert_bool(BossGroggyBurst.expired(10.0, 10.5, 1.0)).is_false()
	assert_bool(BossGroggyBurst.expired(10.0, 11.2, 1.0)).is_true()


func test_push_bounce_rules() -> void:
	var b := _boss()
	var f := BossFrame.of(b)
	assert_bool(HeroKnockRun.push_bounces(b, f.brace.attack)).is_true()  # 버티기 털기
	if f.check_shove_attack:
		assert_bool(HeroKnockRun.push_bounces(b, f.check_shove_attack)).is_true()  # 셈 시작 밀치기
	var other := EnemyAttackData.new()
	other.push_distance = 200.0
	assert_bool(HeroKnockRun.push_bounces(b, other)).is_false()
	var frenzy := other.duplicate() as EnemyAttackData
	frenzy.set_meta(HeroKnockRun.PUSH_BOUNCE, true)
	assert_bool(HeroKnockRun.push_bounces(b, frenzy)).is_true()  # 광폭 밀기 (BossFrenzyShove가 표시)
	frenzy.wall_slam_root = 0.6
	assert_bool(HeroKnockRun.push_bounces(b, frenzy)).is_false()  # 만주 벽꽝은 그대로


func test_blocked_push_bounces_and_staggers() -> void:
	var d := HeroKnockData.get_default()
	var p := player
	p.cc_guard.pull(Vector2(300, 0), 0.3)
	p.set_meta(HeroKnockRun.PUSH_BOUNCE, true)
	HeroKnockRun.after_move(p, Vector2(20, 0), Vector2(20, 0))  # 잘 밀림: 그대로
	assert_bool(p.knock.active()).is_false()
	HeroKnockRun.after_move(p, Vector2(2, 0), Vector2(20, 0))  # 막힘
	assert_bool(p.cc_guard.pulling()).is_false()
	assert_bool(p.knock.flying()).is_true()
	assert_float(p.knock.dir().x).is_less(-0.9)  # 벽 반대로 되튐
	assert_bool(p.has_meta(HeroKnockRun.PUSH_BOUNCE)).is_false()
	var back := _run(p, d.edge_bounce_time + DT)
	assert_float(back.x).is_equal_approx(-d.edge_bounce_px, 3.0)
	_run(p, d.edge_stagger + DT)
	assert_bool(p.knock.active()).is_false()


func test_unflagged_push_never_bounces() -> void:
	var p := player
	p.cc_guard.pull(Vector2(300, 0), 0.3)
	HeroKnockRun.after_move(p, Vector2.ZERO, Vector2(20, 0))
	assert_bool(p.knock.active()).is_false()
