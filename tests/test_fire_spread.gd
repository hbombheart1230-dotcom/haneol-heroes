extends GdUnitTestSuite
## 노량 번지는 불 (33): 불길 세 갈래가 화면을 덮고, 졸병은 불이 닿는 때에, 장면이 끝까지 그려지고 쉰다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const HERO := preload("res://data/heroes/yi_sun_sin.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const EVENT := preload("res://data/stages/setpieces/noryang_joint_fire.tres")
const VIEW := Vector2(660, 1174)


func after_test() -> void:
	for n in get_children():
		if n is StageHazards:
			n.free()


func _event(which: BattleEventData = EVENT) -> BattleEvent:
	var hz := StageHazards.new()
	add_child(hz)
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.hero = HERO
	p.set_physics_process(false)
	hz.player = p
	hz.setup([which] as Array[StageHazardData])
	var ev := hz.get_child(0) as BattleEvent
	ev.set_piece = null
	return ev


func _soldier(at: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = SOLDIER
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = at
	return e


func test_fire_spreads_from_root_over_whole_screen() -> void:
	var d := EVENT.sweep
	var root := d.strokes[0].at(0.0, VIEW)
	for s in d.strokes:
		assert_vector(s.at(0.0, VIEW)).is_equal_approx(root, Vector2.ONE)  # 한 자리에서 갈라진다
		assert_float(s.from_u).is_greater(-EVENT.warn_time)
	var first := d.land_u(root, VIEW)
	for p: Vector2 in [Vector2(0.05, 0.2), Vector2(0.05, 0.75), Vector2(0.35, 0.95), Vector2(0.95, 0.95)]:
		assert_float(d.land_u(p * VIEW, VIEW)).override_failure_message(str(p)).is_between(first + 0.3, 0.0)


## 붉은 예고 위의 불꽃만 키가 낮아지고, 예고가 없는 자리의 불꽃은 그대로.
func test_flames_stay_low_over_red_telegraph() -> void:
	var ev := _event()
	var view := ev.host.view_rect()
	ev.begin_warn()
	var show := ev.show_node
	var painter: RefCounted = show._ships
	var d: FireSpreadData = EVENT.show.scene
	var spot: Vector2 = view.position + painter._flames[20][0]
	var e := _soldier(spot + Vector2(0, 300))
	e.attack = EnemyAttack.new(EnemyAttackData.new())
	e.attack.data.kind = EnemyAttackData.Kind.SLAM
	e.attack.data.radius = 60.0
	e.attack.target_point = spot
	e.attack.state = EnemyAttack.State.WINDUP
	for i in 24:
		ev.clock.warn = 0.3 - i * 0.01
		show._physics_process(0.0)
		painter._burn()
	assert_float(painter.reds.now(20)).is_equal_approx(d.under_red, 0.01)
	assert_bool(painter.reds.is_low(20)).is_true()
	var tall := 0
	for n in painter._flames.size():
		tall += 1 if painter.reds.now(n) > 0.99 else 0
	assert_int(tall).is_greater(painter._flames.size() / 2)


## 우두머리 필살 범위가 보이는 동안은 모든 불꽃이 낮게, 몸 아래 층으로. 네 장면 모두 위 그림이 아래 층으로 내려간다.
func test_everything_goes_under_the_boss_finisher() -> void:
	for id: String in ["hansan_crane_wing", "myeongnyang_anwi", "noryang_joint_fire", "tsushima_gihae"]:
		var ev := _event(load("res://data/stages/setpieces/%s.tres" % id))
		var boss: Enemy = ENEMY_SCENE.instantiate()
		boss.data = load("res://data/enemies/waegun_commander.tres")
		add_child(auto_free(boss))
		boss.set_physics_process(false)
		ev.begin_warn()
		var show := ev.show_node
		var painter: RefCounted = show._ships
		for i in 24:
			if i == 2:
				boss.set_meta(PilsalRange.CENTER, Vector2.ZERO)
				boss.set_meta(PilsalRange.DIR, Vector2.RIGHT)
				boss.set_meta(PilsalRange.LOCKED, true)
			ev.clock.warn = 0.3 - i * 0.01
			show._physics_process(0.0)
			painter.reds.look()
			assert_bool(painter.reds.big).override_failure_message(id).is_equal(i >= 2)
			assert_bool(painter.reds.tops(AllyShow.Part.FIRE)).is_equal(i < 2)
			assert_bool(painter.reds.tops(AllyShow.Part.HULL)).is_equal(i >= 2)
			if painter.has_method(&"_burn"):
				painter._burn()
		if painter.has_method(&"_burn"):
			assert_int(painter._high.list.size()).is_equal(0)
			assert_int(painter._low.list.size()).is_greater(30)
			assert_float(painter.reds.now(20)).is_equal_approx(EVENT.show.scene.under_red, 0.01)
		boss.remove_meta(PilsalRange.CENTER)
		ev.host.free()


## 두 층이 어느 차례로 그려도 같은 답: 한 때(u)에 번호마다 한 번만 잰다. 중장이 놓은 바닥 표시에도 비킨다.
func test_both_layers_get_one_answer_and_commander_marks_count() -> void:
	var ev := _event()
	var foe: Enemy = ENEMY_SCENE.instantiate()
	foe.data = load("res://data/enemies/waegun_heavy.tres")
	add_child(auto_free(foe))
	foe.set_physics_process(false)
	ev.begin_warn()
	var show := ev.show_node
	var reds: SetPieceReds = show._ships.reds
	var spot := Vector2(300, 300)
	var d := BossMarkData.new()
	var mark: BossMark = null
	var seen := PackedFloat32Array()
	for i in 30:
		if i == 6:
			mark = BossMark.drop(foe, d, spot, 5.0, 1)
			mark.set_physics_process(false)
		if i == 18:
			mark.free()
		ev.clock.warn = 0.6 - i * 0.01
		show._physics_process(0.0)
		reds.look()
		var top := reds.squat(3, spot, 20.0)  # 위 층이 먼저
		var top_low := reds.is_low(3)
		reds.look()
		assert_float(reds.squat(3, spot, 20.0)).is_equal(top)
		assert_bool(reds.is_low(3)).is_equal(top_low)
		seen.append(top)
	assert_float(seen[5]).is_equal(1.0)
	assert_float(seen[17]).is_equal_approx(EVENT.show.scene.under_red, 0.01)
	assert_float(seen[29]).is_equal(1.0)


func test_flames_catch_when_fire_arrives_and_scene_rests() -> void:
	var ev := _event()
	var view := ev.host.view_rect()
	var near := _soldier(view.position + view.size * Vector2(0.62, 0.2))
	var far := _soldier(view.position + view.size * Vector2(0.03, 0.9))
	ev.begin_warn()
	var show := ev.show_node
	var painter: RefCounted = show._ships
	var lit := 0
	for u: float in [-1.0, -0.7, -0.4, -0.12]:
		ev.clock.warn = -u
		show._physics_process(0.0)
		ev.sweep.tick(u)
		assert_bool(far.health.is_alive()).is_true()
		await get_tree().process_frame
		var now: int = painter._low.list.size() + painter._high.list.size()
		assert_int(now).override_failure_message("불꽃 u %.2f" % u).is_greater_equal(lit)
		lit = now
	assert_int(lit).is_greater(30)
	assert_bool(near.health.is_alive()).is_false()
	ev.clock.warn = -1.0
	ev.strike()
	assert_bool(far.health.is_alive()).is_false()
	for i in 30:
		show._physics_process(0.1)
	assert_bool(show.active()).is_false()
	assert_int(painter._high.fires().size()).is_equal(0)


## 사용자 12-28: 노량 뱃머리만 가장자리에서 크게. 배 뒤는 늘 화면 밖, 가운데는 비고, 오른쪽 아래 단추 위에 서고, 쏘기 전에 멈춰 있다. 물은 없다.
func test_bows_only_push_in_from_the_edge() -> void:
	var d := EVENT.show.scene as FireSpreadData
	var b := d.bows
	assert_that(b.side).is_equal(PackedInt32Array([1, 1, 1]))
	assert_bool(EVENT.sweep.fell_plain).is_true()
	for view: Vector2 in [VIEW, Vector2(660, 733)]:
		for i in b.count():
			var size := AllyBows.size_of(b, i, view)
			assert_float(size.y / view.y).is_between(0.25, 0.35)
			assert_float(b.at[i].y + size.y / view.y * 0.5).is_less(0.38)
			for f in int((EVENT.warn_time + b.leave.y) * 60.0):
				var u := f / 60.0 - EVENT.warn_time
				var tip := AllyBows.tip_at(b, i, u, EVENT.warn_time, view)
				assert_float(tip.x * b.side[i] + size.x * b.solid).override_failure_message("배 %d u %.2f: 배 뒤가 화면 안" % [i, u]).is_greater_equal(view.x * 0.5)
				assert_float(tip.x * b.side[i]).override_failure_message("배 %d u %.2f: 가운데를 덮음" % [i, u]).is_greater(0.0)
	var ev := _event()
	ev.begin_warn()
	var bows := ev.show_node._ships.bows as AllyBows
	assert_int(bows.shots.size()).is_greater(5)
	for f: Array in ev.show_node._ships._flames:
		assert_bool(bows.covers(bows.view.position + f[0])).override_failure_message("우리 배 위의 불").is_false()
	for s: Array in bows.shots:
		assert_float(s[2]).is_greater_equal(b.late[s[0]] + b.push_time - EVENT.warn_time - 0.001)
