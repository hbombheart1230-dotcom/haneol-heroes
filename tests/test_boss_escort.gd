extends GdUnitTestSuite
## 대장과 호위 (BossEscort, 12-25): 열두 대장마다 약점을 메우는 호위 하나. 보통은 비켜서기만, 어려움은 빈틈에 한 타,
## 지옥은 정해진 겹침 하나 (대장이 치기 0.3초 전, 예고 1.0초, 폭 100 아래, 피하는 쪽이 같을 때만, 묶기에는 안 붙임).

const STAGES := ["hansan_1592", "myeongnyang_1597", "noryang_1598", "manchuria_395", "yodong_402", "silla_relief_400",
	"gyeongbokgung_1433", "tsushima_1419", "four_garrisons_1443", "chochungdo", "chochungdo2_garden", "mukpodo_garden"]
const K := EnemyAttackData.Kind

var sp: EnemySpawner
var player: Player
var now := 100.0


func before_test() -> void:
	now = 100.0
	EnemyAttack.clock = func() -> float: return now
	BossEscort.counts = {}
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 100)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	BossSim.reset_globals()
	EnemyAttack.clock = Callable()
	EnemyAttack.active_windups = 0


func _stage(id: String) -> StageTheme:
	return load("res://data/stages/%s.tres" % id) as StageTheme


func _escort(st: StageTheme) -> BossEscortData:
	return BossModePick.apply(st.boss).boss_feel.frame.calls.escort


func _lists(d: EnemyData) -> Array:
	var out: Array = d.patterns.duplicate()
	for ph in d.phases:
		if ph:
			out.append_array(ph.patterns)
	return out


## 어려움·지옥은 호위가 대장 체력 90%에서 먼저 오고 (문턱 중장 몫을 앞당김), 광폭에는 호위가 살아 있으면 다른 중장, 쓰러졌으면 다시 호위가 온다. 보통은 예전 차례.
func test_the_escort_comes_first_from_hard_on() -> void:
	for id: String in STAGES:
		var st := _stage(id)
		sp.elite_data = st.elite
		sp.set_waves(st.waves)
		for mode in 3:
			sp.difficulty_mode = mode
			var b := sp.spawn_at(BossModePick.apply(st.boss), Vector2.ZERO)
			b.set_physics_process(false)
			b.difficulty_mode = mode
			var c := BossFrameCalls.data_of(b)
			var pool := BossFrenzyRoar.mid_pool(sp)
			var note := "%s 난이도 %d" % [id, mode]
			BossEscort.tick(b, sp)
			assert_bool(b.has_meta(BossEscort.CAME)).override_failure_message(note).is_false()  # 아직 90% 위
			b.health.current = int(b.health.max * 0.85)
			BossEscort.tick(b, sp)
			assert_bool(b.has_meta(BossEscort.CAME)).override_failure_message(note).is_equal(mode >= 1)
			if mode >= 1:
				assert_str(String(BossEscort.enemy_of(sp, c.escort).id)).is_equal(String(c.escort.id))
				assert_object(BossFrameCalls.entrance_mid(sp, c)).is_null()
				if BossEscort.find(sp, c.escort):  # 부르는 줄이 비어 있으면 바로 온다
					BossEscort.find(sp, c.escort).free()
				var mid := pool.any(func(m: EnemyData) -> bool: return m.id == c.escort.id)
				var pick := func() -> String: return String(pool[BossFrameCalls.mid_offset(b) % pool.size()].id)
				assert_bool(pick.call() == String(c.escort.id)).override_failure_message(note).is_equal(mid)  # 쓰러졌으면 광폭에 다시
				var e := sp.spawn_at(BossEscort.enemy_of(sp, c.escort), Vector2(200, 0))
				e.set_physics_process(false)
				e.set_meta(BossFrenzyRoar.SUMMONED, true)
				assert_str(pick.call()).override_failure_message(note).is_not_equal(String(c.escort.id))  # 살아 있으면 다른 중장
				e.free()
				assert_int(BossFrameCalls.mid_paid(b)).is_equal(int(c.entrance_hp <= 0.0))
			else:
				assert_int(BossFrameCalls.mid_paid(b)).is_equal(0)
			b.free()


## 화면에 둘: 대장 b, 광폭이 부른 호위 e (영웅 옆쪽).
func _pair(id: String, mode: int, at: Vector2) -> Array:
	var st := _stage(id)
	sp.elite_data = st.elite
	sp.difficulty_mode = mode
	var b := sp.spawn_at(BossModePick.apply(st.boss), Vector2.ZERO)
	var d := BossEscort.data_of(b)
	var data: EnemyData = load("res://data/enemies/%s.tres" % d.id)
	var e := sp.spawn_at(data, at)
	for x: Enemy in [b, e]:
		x.set_physics_process(false)
		x.difficulty_mode = mode
		x.target = player
		if x.attack:
			x.attack.cancel()
			x.attack.hold_left = 0.0
	e.set_meta(BossFrenzyRoar.SUMMONED, true)
	return [b, e, d]


func test_every_boss_has_one_escort_that_comes_in_frenzy() -> void:
	for id: String in STAGES:
		var st := _stage(id)
		var d := _escort(st)
		assert_object(d).override_failure_message(id).is_not_null()
		sp.elite_data = st.elite
		sp.set_waves(st.waves)
		var c := BossModePick.apply(st.boss).boss_feel.frame.calls
		var pool := BossFrenzyRoar.mid_pool(sp)
		var come := [String(st.elite.id), String(pool[c.frenzy_mid_slot % pool.size()].id)]
		assert_array(come).override_failure_message("%s: %s 가 광폭에 안 온다 %s" % [id, d.id, come]).contains([String(d.id)])
		assert_str(d.weakness).is_not_empty()


## 겹칠 기술은 정말 있고 끝 타가 묶는 수가 아니다. 호위는 줄 공격을 갖고 있다.
func test_moves_and_strikes_exist() -> void:
	for id: String in STAGES:
		var st := _stage(id)
		var d := _escort(st)
		var ok := false
		for a: EnemyAttackData in _lists(BossModePick.apply(st.boss)):
			if StringName(a.move_name) != d.move:
				continue
			var tail := a
			while tail.follow_up:
				tail = tail.follow_up
			ok = ok or not BossEscort.controls(tail)
		assert_bool(ok).override_failure_message("%s %s" % [id, d.move]).is_true()
		assert_array([K.SHOOT, K.CHARGE, K.THRUST]).contains([d.kind])
		var e := sp.spawn_at(load("res://data/enemies/%s.tres" % d.id), Vector2(200, 0))
		e.set_physics_process(false)
		var s := BossEscort.strike_of(e, d)
		assert_object(s).override_failure_message("%s: %s 줄 공격 없음" % [id, d.id]).is_not_null()
		assert_float(s.windup).is_equal(1.0)
		assert_float(s.width).is_less_equal(100.0)
		assert_object(s.follow_up).is_null()
		assert_bool(BigHit.is_big(s) or BossEscort.controls(s)).is_false()
		if s.kind != K.SHOOT:
			assert_int(e.attack.hit_damage.call(s, player)).is_less_equal(ceili(player.health.max * 0.2))
		e.free()


func _wind(b: Enemy, d: BossEscortData, left: float) -> void:
	for a: EnemyAttackData in b.attack.patterns:
		if StringName(a.move_name) == d.move:
			b.attack.data = a
	assert_bool(b.attack.begin_windup(b.global_position, player)).is_true()
	while b.attack.data.follow_up:  # 끝 타로
		b.attack.data = b.attack.data.follow_up
	b.attack.late_hold = 0.0
	b.attack._timer = left


## 지옥: 대장이 치기 0.3초 전에만, 피하는 쪽이 같을 때. 바닥 줄이 보인다.
func test_hell_overlap_starts_just_before_the_boss_strikes() -> void:
	var r := _pair("myeongnyang_1597", 2, Vector2(150, 100))
	var b: Enemy = r[0]
	var e: Enemy = r[1]
	_wind(b, r[2], 0.5)
	BossEscort.tick(b, sp)
	assert_int(e.attack.state).is_equal(EnemyAttack.State.READY)
	b.attack._timer = 0.28
	BossEscort.tick(b, sp)
	assert_int(e.attack.state).is_equal(EnemyAttack.State.WINDUP)
	assert_float(e.attack.windup_left()).is_equal_approx(1.0, 0.01)
	assert_bool(TellShowData.get_default().floor_visible(e.attack, 2)).is_true()
	assert_int(int(BossEscort.counts.get("overlap", 0))).is_equal(1)
	e.attack.cancel()  # 끊기면 제 공격으로 되돌아간다
	BossEscort.tick(b, sp)
	assert_bool(e.attack.data.has_meta(BossEscort.MINE)).is_false()
	assert_int(e.attack.state).is_equal(EnemyAttack.State.READY)  # 한 예고에 한 번만


## 겹친 대장의 타 뒤에는 이어치기 없이 쉰다.
func test_the_boss_yields_its_follow_up() -> void:
	var r := _pair("myeongnyang_1597", 2, Vector2(150, 100))
	var b: Enemy = r[0]
	_wind(b, r[2], 0.2)
	b.attack.data = b.attack.data.duplicate()
	b.attack.data.follow_up = EnemyAttackData.new()
	BossEscort.tick(b, sp)
	assert_int((r[1] as Enemy).attack.state).is_equal(EnemyAttack.State.WINDUP)
	b.attack.state = EnemyAttack.State.RECOVER
	b.attack._skip_follow = false
	b.attack._cooldown = 0.2
	BossEscort.tick(b, sp)
	assert_bool(b.attack._skip_follow).is_true()
	assert_float(b.attack.cooldown_left()).is_equal_approx(0.9, 0.001)


func test_normal_and_hard_never_overlap() -> void:
	for mode in 2:
		var r := _pair("myeongnyang_1597", mode, Vector2(150, 100))
		_wind(r[0], r[2], 0.2)
		BossEscort.tick(r[0], sp)
		assert_int((r[1] as Enemy).attack.state).override_failure_message("난이도 %d" % mode).is_equal(EnemyAttack.State.READY)
		for x: Enemy in [r[0], r[1]]:
			x.attack.cancel()
			x.free()


## 묶거나 끄는 수에는 안 붙는다.
func test_never_on_a_grab() -> void:
	var a := EnemyAttack.new(EnemyAttackData.new())
	a.data.move_name = "묶기"
	a.data.windup = 1.0
	var d := BossEscortData.new()
	d.move = &"묶기"
	a._timer = 0.2
	assert_bool(BossEscort.fits(a, d)).is_true()
	a.data.root_time = 0.8
	assert_bool(BossEscort.fits(a, d)).is_false()
	a.data.root_time = 0.0
	a.data.follow_up = EnemyAttackData.new()  # 제 연속기가 남았으면 아니고, 뒤에 붙은 다른 수(똑똑함 이어치기)면 붙는다
	a.data.follow_up.move_name = "묶기"
	assert_bool(BossEscort.fits(a, d)).is_false()
	a.data.follow_up.move_name = ""
	assert_bool(BossEscort.fits(a, d)).is_true()
	a.data.kind = K.PULL
	assert_bool(BossEscort.fits(a, d)).is_false()


## 피하는 쪽: 대장의 세로 줄은 옆으로 피한다 → 세로 줄은 되고 옆에서 오는 줄은 안 된다.
func test_the_same_dodge_clears_both() -> void:
	var a := EnemyAttack.new(EnemyAttackData.new())
	a.data.kind = K.THRUST
	a.data.length = 400.0
	a.data.width = 100.0
	assert_bool(a.begin_windup(Vector2(0, -150), player)).is_true()
	var hero := player.global_position
	assert_bool(a.contains(hero)).is_true()
	assert_bool(BossEscort.same_way(a, hero, hero + Vector2(0, -250))).is_true()
	assert_bool(BossEscort.same_way(a, hero, hero + Vector2(250, 0))).is_false()
	a.cancel()


## 어려움: 대장의 큰 공격이 지나간 뒤 한 타, 그 뒤 쉰다. 보통은 안 한다.
func test_hard_escort_covers_the_gap() -> void:
	for mode in 2:
		var r := _pair("manchuria_395", mode, Vector2(180, 100))
		var b: Enemy = r[0]
		var e: Enemy = r[1]
		_wind(b, r[2], 0.2)
		assert_bool(BigHit.is_big(b.attack.data)).is_true()
		BossEscort.tick(b, sp)
		b.attack.state = EnemyAttack.State.RECOVER  # 이어질 타가 있는 회복은 빈틈이 아니다
		b.attack.data = b.attack.data.duplicate()
		b.attack.data.follow_up = EnemyAttackData.new()
		BossEscort.tick(b, sp)
		assert_int(e.attack.state).is_equal(EnemyAttack.State.READY)
		b.attack.state = EnemyAttack.State.READY
		b.attack._chained = true  # 다음 타가 남았다
		BossEscort.tick(b, sp)
		assert_int(e.attack.state).is_equal(EnemyAttack.State.READY)
		b.attack._chained = false
		b.attack.data.follow_up = null
		b.attack.state = EnemyAttack.State.RECOVER  # 끝 타의 회복
		BossEscort.tick(b, sp)
		assert_int(e.attack.state).override_failure_message("난이도 %d" % mode).is_equal(EnemyAttack.State.WINDUP if mode == 1 else EnemyAttack.State.READY)
		if mode == 1:
			e.attack.cancel()
			BossEscort.tick(b, sp)
			assert_int(e.attack.state).is_equal(EnemyAttack.State.READY)
		for x: Enemy in [b, e]:
			x.attack.cancel()
			x.free()


## 어려움부터의 부채 성질이 켜져 있어도 호위의 한 발은 한 줄이고, 예고한 때에 쏜다.
func test_the_single_shot_is_one_line() -> void:
	var r := _pair("gyeongbokgung_1433", 2, Vector2(150, 100))
	var a := (r[1] as Enemy).attack
	a.fan_count = 3
	a.data = BossEscort.strike_of(r[1], r[2])
	assert_int(SmartMoves.shot_dirs(a).size()).is_equal(1)
	assert_bool(BossFairGate.fire_held(r[1])).is_false()


## 등장 뒤 쉼은 지우지 않는다.
func test_entrance_rest_is_kept() -> void:
	var r := _pair("myeongnyang_1597", 2, Vector2(150, 100))
	(r[1] as Enemy).attack.hold(1.0)
	_wind(r[0], r[2], 0.2)
	BossEscort.tick(r[0], sp)
	assert_int((r[1] as Enemy).attack.state).is_equal(EnemyAttack.State.READY)


## 다른 적장의 돌진이 막 끝났으면 호위의 돌진도 기다린다 (화면에 돌진은 하나, CommanderTurn).
func test_a_rushing_escort_waits_its_turn() -> void:
	var r := _pair("manchuria_395", 2, Vector2(180, 100))
	var e: Enemy = r[1]
	CommanderTurn.reset()
	CommanderTurn._rush[-1] = FightSense.now() + 0.5
	_wind(r[0], r[2], 0.2)
	BossEscort.tick(r[0], sp)
	assert_int(e.attack.state).is_equal(EnemyAttack.State.READY)
	assert_bool(e.attack.data.has_meta(BossEscort.MINE)).is_false()
	CommanderTurn.reset()
	BossEscort.tick(r[0], sp)
	assert_int(e.attack.state).is_equal(EnemyAttack.State.WINDUP)  # 돌진이 비면 간다


## 빈틈은 호위가 쉬는 중이라 놓쳐도 5초 안의 다음 쉬는 때에 메운다.
func test_a_missed_gap_is_kept() -> void:
	var r := _pair("manchuria_395", 1, Vector2(180, 100))
	var b: Enemy = r[0]
	var e: Enemy = r[1]
	_wind(b, r[2], 0.2)
	BossEscort.tick(b, sp)
	b.attack.state = EnemyAttack.State.READY
	e.attack.hold_left = 1.0
	BossEscort.tick(b, sp)
	assert_int(e.attack.state).is_equal(EnemyAttack.State.READY)
	e.attack.hold_left = 0.0
	now += 4.0
	BossEscort.tick(b, sp)
	assert_int(e.attack.state).is_equal(EnemyAttack.State.WINDUP)
	b.attack.hurry(0.25)  # 내닫기 직후 노리기도 못 깎는다
	assert_float(b.attack.cooldown_left()).is_greater_equal(1.1 + e.attack.data.charge_time)  # 메우는 동안 대장은 새 예고도 돌진도 안 한다


## 끼어들 때를 3초까지만 기다리고, 그 뒤에는 제 공격을 하게 둔다. 한 번 공격하면 다시 기다릴 수 있다.
func test_the_escort_does_not_wait_forever() -> void:
	var r := _pair("manchuria_395", 1, Vector2(180, 100))
	var b: Enemy = r[0]
	var e: Enemy = r[1]
	_wind(b, r[2], 9.0)
	for i in 14:  # 0.25초마다 3.25초
		e.attack._cooldown = 0.0
		BossEscort.tick(b, sp)
		assert_bool(e.attack._cooldown > 0.0).override_failure_message("%.2f초" % (i * 0.25)).is_equal(i <= 12)
		now += 0.25
	e.attack.state = EnemyAttack.State.RECOVER
	BossEscort.tick(b, sp)
	e.attack.state = EnemyAttack.State.READY
	BossEscort.tick(b, sp)
	assert_bool(e.attack._cooldown > 0.0).is_true()


## 정해지지 않은 기술에 붙을 때: 표시로 늦게 터지는 것과 표시로 끄는 것에는 안 붙는다.
func test_any_move_but_never_late_marks() -> void:
	var a := EnemyAttack.new(EnemyAttackData.new())
	a.data.move_name = "딴 기술"
	var d := BossEscortData.new()
	d.move = &"정한 기술"
	assert_bool(BossEscort.fits(a, d)).is_false()
	assert_bool(BossEscort.fits(a, d, true)).is_true()
	a.data.marks = BossMarkData.new()
	assert_bool(BossEscort.fits(a, d, true)).is_false()
	d.move = &"딴 기술"
	assert_bool(BossEscort.fits(a, d, true)).is_true()
	a.data.marks.pull_to_line = 110.0
	assert_bool(BossEscort.fits(a, d, true)).is_false()


## 빈틈: 다른 적장의 예고와 치는 때가 어긋나고 도형이 안 겹치면 되고, 겹치면 안 된다. 대장과 겹칠 때는 언제나 안 된다.
func test_cover_follows_the_commander_turn() -> void:
	var r := _pair("myeongnyang_1597", 1, Vector2(150, 100))
	var e: Enemy = r[1]
	e.attack.data = BossEscort.strike_of(e, r[2])
	var o := sp.spawn_at(load("res://data/enemies/my_vice_admiral.tres"), Vector2(-400, 100))
	o.set_physics_process(false)
	o.attack.hold_left = 0.0
	assert_bool(BossEscort.turn_free(e, player, false)).is_true()
	assert_bool(o.attack.begin_windup(o.global_position, player)).is_true()
	o.attack.late_hold = 0.0
	o.attack._timer = 1.0
	assert_bool(BossEscort.turn_free(e, player, false)).is_false()
	o.attack._timer = 0.2
	assert_bool(BossEscort.turn_free(e, player, false)).is_equal(not CommanderTurn.overlaps(e, player, o.attack))
	assert_bool(BossEscort.turn_free(e, player, true)).is_false()
	o.attack.cancel()
	assert_bool(BossEscort.turn_free(e, player, true)).is_true()
	o.attack._chained = true  # 연속기 사이
	assert_bool(BossEscort.turn_free(e, player, true)).is_false()


## 다른 적장이 예고 중이면 겹치지 않는다 (예고 셋은 없다).
func test_waits_for_another_commander() -> void:
	var r := _pair("myeongnyang_1597", 2, Vector2(150, 100))
	var o := sp.spawn_at(load("res://data/enemies/my_vice_admiral.tres"), Vector2(-200, 100))
	o.set_physics_process(false)
	o.attack.hold_left = 0.0
	assert_bool(o.attack.begin_windup(o.global_position, player)).is_true()
	_wind(r[0], r[2], 0.2)
	BossEscort.tick(r[0], sp)
	assert_int((r[1] as Enemy).attack.state).is_equal(EnemyAttack.State.READY)
	o.attack.cancel()
