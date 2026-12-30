extends GdUnitTestSuite
## 순한 대장의 이어지는 둘째 수 (38, FollowShare): 어려움·지옥에서만, 첫 수를 피했을 때만, 정해진 몫만큼 섞어서.
## 예고 바닥(어려움 .6 · 지옥 .5초)과 바닥 그림을 지키고 보통·피해는 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DT := 1.0 / 60.0
const FLOOR := [0.0, 0.6, 0.5]

var player: Player


func before_test() -> void:
	EnemyLeap.live = 0
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 450)
	player.health.max = 9999
	player.health.current = 9999


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyLeap.live = 0


func _raw(id: String) -> EnemyData:
	return load("res://data/enemies/%s.tres" % id) as EnemyData


## 판이 입히는 차례대로 (StageApply.boss_kit: 난이도판 → 빠르기).
func _kit(id: String, mode: int) -> EnemyData:
	return BossSpeed.apply(BossLevels.apply(_raw(id), mode))


func _lists(d: EnemyData) -> Array:
	var out: Array = [d.patterns]
	for ph: BossPhaseData in d.phases:
		out.append(ph.patterns)
	return out


func _find(d: EnemyData, name: String) -> EnemyAttackData:
	for a: EnemyAttackData in d.patterns:
		if a.resource_name == name:
			return a
	return null


func _boss(id: String, mode: int) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = _kit(id, mode)
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.target = player
	e.global_position = Vector2.ZERO
	e.difficulty_mode = mode
	e.difficulty_level = 3
	return e


## d를 처음 수로 겨눠 칠 때까지 틱을 돌린다 (영웅은 away로 비켜 있다).
func _land(e: Enemy, d: EnemyAttackData, away: Vector2) -> void:
	var a := e.attack
	a._end_windup()
	a.state = EnemyAttack.State.READY
	a._chained = false
	a.data = d
	assert_bool(a.begin_windup(e.global_position, player)).is_true()
	a.late_hold = 0.0
	player.global_position = away
	for i in 600:
		a.tick(DT, e.global_position, player)
		if a.state == EnemyAttack.State.RECOVER:
			return
	fail("치지 않았다")


## 둘째 수가 붙은 자리 전부: [첫 수, 둘째 수].
func _pairs(d: EnemyData) -> Array:
	var out: Array = []
	for l: Array in _lists(d):
		for h: EnemyAttackData in l:
			var a := h
			while a:
				if a.has_meta(FollowShare.SHARE):
					out.append([a, a.follow_up])
				a = a.follow_up
	return out


func test_normal_has_no_second_move() -> void:
	for id: String in ["cc_frog", "yodong_murongxi"]:
		assert_int(_pairs(BossLevels.apply(_raw(id), 0)).size()).override_failure_message(id).is_equal(0)
	var raw := _find(_raw("cc_frog"), "giant_leap")
	var n := _find(BossLevels.apply(_raw("cc_frog"), 0), "giant_leap")
	assert_object(n.follow_up).is_null()
	assert_bool(n.follow_if_evaded).is_false()
	assert_float(n.windup).is_equal(raw.windup)
	assert_int(n.damage).is_equal(raw.damage)
	assert_float(n.recovery).is_equal_approx(raw.recovery * _raw("cc_frog").boss_feel.frame.gap_mult, 0.001)


## 예고 바닥과 바닥 그림: 광폭 뒤 빠르기로 옮긴 사본, 내닫기를 읽힌 때까지.
func test_second_move_is_always_told() -> void:
	for id: String in ["cc_frog", "yodong_murongxi"]:
		for mode in [1, 2]:
			var pairs := _pairs(_kit(id, mode))
			assert_int(pairs.size()).override_failure_message(id).is_greater(0)
			for p: Array in pairs:
				var heads := BossSpeedAfter.list_for([p[0]], mode)
				for h: EnemyAttackData in [p[0], heads[0]]:
					assert_float(h.follow_up.windup).is_greater_equal(FLOOR[mode])
					assert_bool(h.follow_up.floor_shown).is_true()
				var e := _boss(id, mode)
				for frenzy in [false, true]:
					if frenzy:
						e.set_meta(BossFrenzy.META, true)
					var a := e.attack
					a._end_windup()
					a.state = EnemyAttack.State.READY
					a.data = (heads[0] as EnemyAttackData).follow_up if frenzy else (p[1] as EnemyAttackData)
					a._chained = true
					player._since_dash_start = 0.1
					assert_bool(a.begin_windup(e.global_position, player)).is_true()
					EnemyActions.on_windup(e)
					assert_float(a.windup_left()).override_failure_message("%s %d" % [id, mode]).is_greater_equal(FLOOR[mode] - 0.001)
					assert_bool(TellShowData.get_default().floor_visible(a, mode)).is_true()
				e.queue_free()


## 몫: 지옥 셋에 둘쯤, 어려움 셋에 하나쯤. 맞았으면 없음. 안 이은 때는 첫 수의 때릴 틈 그대로.
func test_frog_tongue_is_mixed_and_only_after_a_miss() -> void:
	FightRng.seed_run(5)
	var got := {}
	for mode in [1, 2]:
		var e := _boss("cc_frog", mode)
		var leap := _find(e.data, "giant_leap")
		var a := e.attack
		a.data = leap
		var n := 0
		for i in 600:
			a._skip_follow = false
			a._timer = leap.recovery
			FollowShare.settle(a, EnemyAttack.Result.MISSED, player)
			n += 0 if a._skip_follow else 1
			assert_float(a._timer).is_equal(leap.recovery if a._skip_follow else leap.level_up.follow_recovery)
		got[mode] = n / 600.0
	assert_float(got[1]).is_between(0.26, 0.40)
	assert_float(got[2]).is_between(0.59, 0.73)


func test_frog_real_path_leap_then_tongue_or_rest() -> void:
	FightRng.seed_run(11)
	var e := _boss("cc_frog", 2)
	var leap := _find(e.data, "giant_leap")
	var seen := {}
	for i in 12:
		player.global_position = Vector2(0, 450)
		_land(e, leap, Vector2(400, 450))
		var tongue := not e.attack._skip_follow
		seen[tongue] = true
		var t := 0.0
		while e.attack.state == EnemyAttack.State.RECOVER:
			e.attack.tick(DT, e.global_position, player)
			t += DT
		assert_bool(e.attack.data.resource_name == "leap_tongue").is_equal(tongue)
		assert_float(t).is_equal_approx(leap.level_up.follow_recovery if tongue else leap.recovery, 0.05)
	assert_int(seen.size()).is_equal(2)  # 둘 다 나온다


## 혀 뒤에는 도약 뒤만큼 열린 틈 (진흙 틈 + 회복), 피해는 여느 혀와 같다.
func test_frog_tongue_leaves_an_opening() -> void:
	var raw := _raw("cc_frog")
	var t: EnemyAttackData = _find(raw, "giant_leap").level_up.follow_by_level[2]
	assert_object(t.follow_up).is_null()
	assert_float(t.recovery).is_greater_equal(1.5)
	assert_int(t.damage).is_equal(_find(raw, "read_pull").damage)
	assert_bool(raw.boss_feel.fixed_giant.open_after.has(t.resource_name)).is_true()


## 구루시마 화포: 보통은 한 발 그대로, 어려움 절반·지옥 늘 두 발. 피해·예고·반지름은 그대로.
func test_cannon_marks_by_mode() -> void:
	var raw := _find(_raw("myeongnyang_kurushima"), "cannon")
	var n := _find(BossLevels.apply(_raw("myeongnyang_kurushima"), 0), "cannon")
	assert_object(n.marks).is_same(raw.marks)
	assert_int(raw.marks.place).is_equal(BossMarkData.Place.AROUND)
	for mode in [1, 2]:
		var c := _find(BossLevels.apply(_raw("myeongnyang_kurushima"), mode), "cannon")
		assert_int(c.marks.place).is_equal(BossMarkData.Place.AHEAD)
		assert_float(c.marks.ahead_share).is_equal([0.0, 0.5, 1.0][mode])
		assert_float(c.marks.spread).is_greater_equal(c.radius + c.marks.radius + MarkAhead.GAP)
		assert_float(c.marks.radius).is_equal(raw.marks.radius)
		assert_int(c.damage).is_equal(raw.damage)
		assert_float(c.windup).is_equal(raw.windup)


func _cannon(vel: Vector2, arena := Rect2(), drift := Vector2.ZERO) -> Array:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	sp.arena_rect = arena
	add_child(sp)
	sp.set_physics_process(false)
	var e: Enemy = sp.spawn_at(_kit("myeongnyang_kurushima", 2), Vector2.ZERO)
	e.set_physics_process(false)
	e.difficulty_mode = 2
	player._walk_vel = vel
	player.velocity = vel + drift
	var a := e.attack
	a._end_windup()
	a.state = EnemyAttack.State.READY
	a._chained = false
	a.data = _find(e.data, "cannon")
	assert_bool(a.begin_windup(e.global_position, player)).is_true()
	EnemyActions.on_windup(e)
	var marks := sp.get_children().filter(func(n: Node) -> bool: return n is BossMark and not (n as BossMark).struck)
	return [a, marks]


## 선 자리와 가던 쪽 앞, 사이는 100px 넘게 빈다. 둘 다 처음부터 보인다. 서 있거나 앞이 전장 밖이면 한 발.
func test_two_shots_leave_a_way_between() -> void:
	var got := _cannon(Vector2(300, 0))
	var a: EnemyAttack = got[0]
	var marks: Array = got[1]
	assert_int(marks.size()).is_equal(2)
	marks.sort_custom(func(x: BossMark, y: BossMark) -> bool: return x.global_position.distance_to(a.target_point) < y.global_position.distance_to(a.target_point))
	assert_vector((marks[0] as BossMark).global_position).is_equal_approx(a.target_point, Vector2.ONE)
	assert_float((marks[1] as BossMark).global_position.x).is_greater(a.target_point.x + 300.0)
	var free := 0
	for x in range(0, 360, 5):
		var at := a.target_point + Vector2(x, 0)
		free += 0 if a.contains(at) or marks.any(func(m: BossMark) -> bool: return m.contains(at)) else 5
	assert_int(free).is_greater_equal(95)
	assert_bool(TellShowData.get_default().floor_visible(a, 2)).is_true()


func test_no_second_shot_when_still_or_at_the_edge() -> void:
	assert_int((_cannon(Vector2.ZERO)[1] as Array).size()).is_equal(1)
	assert_int((_cannon(Vector2.ZERO, Rect2(), Vector2(70, 0))[1] as Array).size()).is_equal(1)  # 조류에 떠밀리는 것은 가는 것이 아니다
	assert_int((_cannon(Vector2(300, 0), Rect2(-600, -600, 800, 1200))[1] as Array).size()).is_equal(1)  # 오른쪽 벽이 200px 앞


## 모용희 눈보라 뒤 갈고리: 마지막 고리까지 피하고 밖(310px 너머)에 있을 때만, 몫만큼. 안쪽으로 파고든 영웅에게는 없다.
func test_snow_hook_only_catches_the_one_outside() -> void:
	FightRng.seed_run(9)
	for mode in [1, 2]:
		var e := _boss("yodong_murongxi", mode)
		var last: EnemyAttackData = null
		for a: EnemyAttackData in e.data.patterns:
			if a.move_name == "눈보라 고리":
				last = a
		while not last.has_meta(FollowShare.SHARE):
			last = last.follow_up
		assert_int(last.follow_up.kind).is_equal(EnemyAttackData.Kind.PULL)
		assert_object(last.follow_up.follow_up).is_null()  # 갈고리 뒤 찍기는 없다
		e.attack.data = last
		for near in [true, false]:
			player.global_position = Vector2(0, 60 if near else 460)
			e.attack.aim_origin = Vector2.ZERO
			var n := 0
			for i in 400:
				e.attack._skip_follow = false
				FollowShare.settle(e.attack, EnemyAttack.Result.MISSED, player)
				n += 0 if e.attack._skip_follow else 1
			if near:
				assert_int(n).is_equal(0)
			else:
				assert_float(n / 400.0).is_between([0.0, 0.25, 0.52][mode], [0.0, 0.41, 0.68][mode])


## 진짜 길(land)로: 맞았으면 늘 없음, 늦은 회피로 봐주면 제때 피한 박자로 잇는다.
func test_hit_never_chains_and_forgiven_keeps_the_beat() -> void:
	FightRng.seed_run(3)
	var e := _boss("cc_frog", 2)
	var leap := _find(e.data, "giant_leap")
	leap.set_meta(FollowShare.SHARE, 1.0)
	_land(e, leap, Vector2(0, 450))
	assert_bool(e.attack.last_hit).is_true()
	assert_bool(e.attack._skip_follow).is_true()
	EnemyAttackPhase.forgive(e)
	assert_bool(e.attack._skip_follow).is_false()
	assert_float(e.attack._timer).is_equal_approx(leap.level_up.follow_recovery, 0.02)


## 광폭 몰아침 값으로 옮긴 사본에서도 둘째 타 뒤 1.2초는 쉰다.
func test_opening_survives_the_onslaught() -> void:
	for id: String in ["cc_frog", "yodong_murongxi"]:
		for p: Array in _pairs(_kit(id, 2)):
			var head: EnemyAttackData = BossSpeedAfter.list_for([p[0]], 2)[0]
			var e := _boss(id, 2)
			var a := e.attack
			a._end_windup()
			a.state = EnemyAttack.State.READY
			a.last_struck = head
			a.data = head.follow_up
			a._chained = true
			assert_bool(a.begin_windup(e.global_position, player)).is_true()
			player.global_position = Vector2(900, 900)
			for i in 200:
				if a.state == EnemyAttack.State.RECOVER:
					break
				a.tick(DT, e.global_position, player)
			assert_float(a._timer).override_failure_message(id).is_greater_equal(1.2)
			player.global_position = Vector2(0, 450)


## 대장이 화면 밖이면 잇지 않고, 이은 뒤 화면 밖에서 묵으면 버린다.
func test_no_follow_from_off_screen() -> void:
	var e := _boss("cc_frog", 2)
	var leap := _find(e.data, "giant_leap")
	leap.set_meta(FollowShare.SHARE, 1.0)
	var a := e.attack
	a.start_check = func(_p: Vector2) -> bool: return false
	a.data = leap
	a._skip_follow = false
	FollowShare.settle(a, EnemyAttack.Result.MISSED, player)
	assert_bool(a._skip_follow).is_true()
	a.start_check = Callable()
	_land(e, leap, Vector2(400, 450))
	assert_bool(a._skip_follow).is_false()
	a.start_check = func(_p: Vector2) -> bool: return false
	for i in 150:
		a.tick(DT, e.global_position, player)
	assert_bool(a.is_chaining()).is_false()
	assert_str(a.data.resource_name).is_not_equal("leap_tongue")
