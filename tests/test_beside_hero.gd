extends GdUnitTestSuite
## 영웅 옆 열로 다가와 서기 (38, BesideHero): 소다가 와서 영웅을 덮지 않는다, 좌우로 오가지 않는다, 다른 대장은 똑같다.

const ENEMY := preload("res://scenes/enemy.tscn")
const SODA := "tsushima_pirate_chief"
const OTHERS := ["cc_frog", "myeongnyang_kurushima", "yodong_murongxi", "mukpodo_squirrel", "jurchen_chieftain", "noryang_shimazu",
	"waegun_commander", "boss_general", "silla_relief_chief", "four_garrisons_chief", "chochungdo2_mantis"]
const DT := 1.0 / 60.0

var _now := 0.0
var _names: Array[StringName] = []


func before_test() -> void:
	_now = 100.0
	EnemyAttack.clock = func() -> float: return _now
	CommanderMoves.reset()
	_names = CommanderSpacing.data().beside.duplicate()


func after_test() -> void:
	CommanderSpacing.data().beside = _names
	EnemyAttack.clock = Callable()
	CommanderMoves.reset()


## [대장, 영웅]
func _pair(id: String, at: Vector2, trigger: float = 340.0) -> Array:
	var root := Node2D.new()  # 시험이 끝나면 시험 판과 함께 지워진다
	add_child(root)
	var p := Player.new()
	var hp := Health.new()
	hp.name = "Health"
	p.add_child(hp)
	root.add_child(p)
	p.set_physics_process(false)
	var b := ENEMY.instantiate() as Enemy
	b.data = load("res://data/enemies/%s.tres" % id) as EnemyData
	b.target = p
	b.position = at
	root.add_child(b)
	b.set_physics_process(false)
	b.attack.data = b.attack.data.duplicate()
	b.attack.data.trigger_range = trigger
	return [b, p]


func _covers(b: Enemy, p: Player) -> bool:
	var s := CommanderSpacing.drawn(b)
	return BesideHero.covers(b.global_position - p.global_position, s.x * 0.5 + 28.0, s.y - s.z)


## 영웅에게 곧장 걷는 대장을 secs초. [끝날 때 덮나, 덮던 초, 옆으로 방향을 뒤집은 수]
func _walk(w: Array, secs: float, hero_v: Callable = Callable()) -> Array:
	var b: Enemy = w[0]
	var p: Player = w[1]
	var hid := 0.0
	var flips := 0
	var last := 0.0
	for i in roundi(secs * 60.0):
		_now += DT
		if hero_v.is_valid():
			p.global_position += (hero_v.call(i * DT) as Vector2) * DT
		var to := p.global_position - b.global_position
		var v := BesideHero.walk(b, to.normalized() * 200.0 if to.length() > 150.0 else Vector2.ZERO)
		assert_float(v.length()).is_less_equal(200.1)
		b.global_position += v * DT
		if absf(v.x) > 20.0:
			flips += int(last != 0.0 and signf(v.x) != last)
			last = signf(v.x)
		hid += DT if _covers(b, p) else 0.0
	return [_covers(b, p), hid, flips]


func test_soda_walks_in_beside_from_every_low_start() -> void:
	for at: Vector2 in [Vector2(300, 420), Vector2(-300, 420), Vector2(420, 120), Vector2(-200, 640), Vector2(60, 700), Vector2(0, 700)]:
		var w := _pair(SODA, at)
		var r := _walk(w, 6.0)
		assert_bool(r[0]).override_failure_message("%s 끝에 덮음" % at).is_false()
		assert_int(r[2]).override_failure_message("%s 좌우로 오감" % at).is_less_equal(1)
		assert_float((w[0] as Enemy).global_position.length()).override_failure_message("%s 안 닿음" % at).is_less(340.0)
		var stood := (w[0] as Enemy).global_position
		_walk(w, 1.0)
		assert_vector((w[0] as Enemy).global_position).is_equal_approx(stood, Vector2.ONE * 0.1)  # 다 오면 가만히 선다


## 이미 덮은 채 걷고 있었으면 걸어 나온다.
func test_already_over_the_hero_walks_out() -> void:
	var r := _walk(_pair(SODA, Vector2(70, 200)), 3.0)
	assert_bool(r[0]).is_false()
	assert_float(r[1]).is_less(1.5)


## 영웅이 좌우로 조금씩 움직여도 쪽을 안 바꾼다.
func test_small_hero_steps_do_not_make_it_sway() -> void:
	var r := _walk(_pair(SODA, Vector2(120, 500)), 8.0, func(t: float) -> Vector2: return Vector2(90.0 if fmod(t, 1.0) < 0.5 else -90.0, 0))
	assert_int(r[2]).is_less_equal(2)


## 위에서 오거나, 서 있거나, 닿는 거리가 짧은 기술이면 그대로.
func test_above_standing_or_short_reach_is_untouched() -> void:
	var b: Enemy = _pair(SODA, Vector2(40, -300))[0]
	assert_vector(BesideHero.walk(b, Vector2(0, 200))).is_equal(Vector2(0, 200))
	b = _pair(SODA, Vector2(40, 200))[0]
	assert_vector(BesideHero.walk(b, Vector2.ZERO)).is_equal(Vector2.ZERO)
	b = _pair(SODA, Vector2(40, 200), 150.0)[0]
	assert_vector(BesideHero.walk(b, Vector2(0, -200))).is_equal(Vector2(0, -200))


## 짧은 발 구르기 (230)도 닿는 데 선다.
func test_shorter_reach_stands_closer() -> void:
	var w := _pair(SODA, Vector2(200, 420), 230.0)
	_walk(w, 5.0)
	assert_float((w[0] as Enemy).global_position.length()).is_less(230.0)


## 화면: 가운데면 가까운 쪽, 한쪽 끝이면 화면 안에 남는 쪽.
func test_side_keeps_the_body_on_screen() -> void:
	assert_float(BesideHero.cost(80, 240, 0, 330, 199, 60)).is_less(BesideHero.cost(80, -240, 0, 330, 199, 60))
	assert_float(BesideHero.cost(80, 240, -200, 330, 199, 60)).is_greater(BesideHero.cost(80, -240, -200, 330, 199, 60))


func test_dash_and_step_end_beside() -> void:
	assert_vector(BesideHero.dash_to(_pair(SODA, Vector2(60, -640))[0], Vector2.ZERO, 240.0, 420.0)).is_equal(Vector2.INF)
	var b: Enemy = _pair(SODA, Vector2(240, 40))[0]
	var u := BesideHero.step_dir(b, Vector2(-0.3, 1.0).normalized(), 180.0)
	assert_bool(BesideHero.covers(b.global_position + u * 180.0, 227.0, 516.0)).is_false()


## 따라붙는 내닫기를 예고부터 끝까지, 게임처럼 BossRanks.skirt를 거쳐. [끝 자리 (영웅에서), 예고 중 가장 크게 튄 각(도), 내닫은 틱, 간 거리]
func _dash(at: Vector2, trigger: float = 340.0, hero_v: Callable = Callable()) -> Array:
	var w := _pair(SODA, at, trigger)
	var b: Enemy = w[0]
	var p: Player = w[1]
	b.attack.hold_left = 0.0
	b.attack.state = EnemyAttack.State.READY
	CommanderFormation.refresh(get_tree(), p)
	assert_bool(BossRanks.on(CommanderFormation.members)).is_true()  # 아니면 skirt가 아무 일도 안 해 시험이 헛돈다
	var c := BossChaseDash.attach(b, null, load("res://data/enemies/feel/boss_chase_dash.tres"))
	assert_bool(c.go_now()).is_true()
	var bent := 0.0
	var told := Vector2.INF
	var ticks := 0
	var gone := 0.0
	for i in 150:
		_now += DT
		if hero_v.is_valid() and ticks == 0:
			p.global_position += (hero_v.call(i * DT) as Vector2) * DT
		c.tick(DT)
		if c.state == BossChaseDash.State.WINDUP:
			told = c.dir if told == Vector2.INF else told
			bent = maxf(bent, absf(rad_to_deg(told.angle_to(c.dir))))
		var v := BossChaseDash.velocity_of(b)
		if v != Vector2.INF:
			ticks += 1
			v = BossRanks.skirt(b, v, CommanderMovesActs.own_speed(b))
			b.global_position += v * DT
			gone += v.length() * DT
		elif ticks > 0:
			break
	return [b.global_position - p.global_position, bent, ticks, gone]


## 멀리 아래에서 오면 420px로는 옆 자리에 못 닿는다: 그래도 덮는 데서 안 멈추고, 더 멀리 가지도 않는다.
func test_far_dash_does_not_stop_over_the_hero() -> void:
	for at: Vector2 in [Vector2(0, 745), Vector2(129, 734), Vector2(-60, 800), Vector2(20, 900), Vector2(60, 640)]:
		var r := _dash(at, 700.0)
		assert_int(r[2]).override_failure_message("%s 안 내달림" % at).is_greater(5)
		assert_bool(BesideHero.covers(r[0], 227.0, 516.0)).override_failure_message("%s → %s 덮음" % [at, r[0]]).is_false()
		assert_float(r[3]).is_less_equal(421.0)


## 예고 띠는 나온 뒤에 방향이 안 바뀐다. 그새 영웅이 움직였으면 덮기 전까지만 간다.
func test_the_band_never_turns_after_it_shows() -> void:
	for sway: float in [90.0, -90.0]:
		var r := _dash(Vector2(150, 760), 700.0, func(_t: float) -> Vector2: return Vector2(sway, 0))
		assert_float(r[1]).is_less(0.01)
		assert_bool(BesideHero.covers(r[0], 227.0, 516.0)).override_failure_message("%s" % r[0]).is_false()


## 옆 자리에 꼭 닿는 짧은 내닫기도 끝에서 멈칫하지 않는다 (900px/초에 걸릴 만큼만).
func test_short_dash_ends_without_a_stall() -> void:
	for i in 24:  # 끝에 남는 몫이 틱마다 다르게: 비스듬한 바깥에서 열 쪽으로 들어올 때 걸린다
		var y := 250.0 + i
		var r := _dash(Vector2(520, y))
		assert_int(r[2]).override_failure_message("y %d: %d틱, %dpx" % [y, r[2], r[3]]).is_less_equal(ceili(float(r[3]) / 15.0) + 3)


## 팔이 긴 영웅 (사임당 275, 262)의 둘레를 도는 걸음을 12초 넣어도 좌우로 떨지 않는다.
func test_ringing_a_long_reach_hero_does_not_shake() -> void:
	var d := CommanderMoves.data()
	for ring: float in [275.0, 262.0]:
		for turn: float in [1.0, -1.0]:
			for at: Vector2 in [Vector2(250, 60), Vector2(-250, 60), Vector2(90, 330)]:
				var b: Enemy = _pair(SODA, at)[0]
				var flips := 0
				var last := 0.0
				for i in 720:
					_now += DT
					var v := BesideHero.walk(b, CommanderEngage.ring_dir(b.global_position, Vector2.ZERO, ring, d.ring_band, turn, d.orbit_k) * 200.0)
					b.global_position += v * DT
					if absf(v.x) > 5.0:
						flips += int(last != 0.0 and signf(v.x) != last)
						last = signf(v.x)
				assert_int(flips).override_failure_message("둘레 %d 쪽 %d %s: %d번" % [ring, turn, at, flips]).is_less_equal(2)


## 다른 대장 열하나: 규칙을 끈 때와 걸음·내닫기 겨눔·옆걸음이 똑같다.
func test_other_bosses_are_exactly_the_same() -> void:
	for id: String in OTHERS:
		for at: Vector2 in [Vector2(60, 640), Vector2(-240, 300), Vector2(90, 120), Vector2(300, -200)]:
			var got := []
			for on: bool in [true, false]:
				CommanderSpacing.data().beside.assign(_names if on else [])
				var w := _pair(id, at)
				var b: Enemy = w[0]
				CommanderFormation.refresh(get_tree(), w[1])
				assert_bool(BossRanks.on(CommanderFormation.members)).override_failure_message(id).is_true()
				var c: BossChaseDash = auto_free(BossChaseDash.new())
				c.boss = b
				c.data = load("res://data/enemies/feel/boss_chase_dash.tres")
				c._aim()
				got.append([BossRanks.skirt(b, -at.normalized() * 150.0, 150.0), c.dir, c.travel, BossRanks.open_dir(b, Vector2.DOWN, 180.0)])
				b.get_parent().free()  # 앞 판의 대장이 남아 옆걸음 셈에 끼지 않게
				CommanderMoves.reset()
			assert_array(got[0]).override_failure_message(id).is_equal(got[1])
