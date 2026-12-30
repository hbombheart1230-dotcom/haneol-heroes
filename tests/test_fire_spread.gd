extends GdUnitTestSuite
## 노량 번지는 불 (33 → 37): 불화살이 졸병이 뭉친 자리에 꽂혀 불자리가 터지고 옆으로 번져 화면을 덮는다. 졸병은 불이 붙는 때에 쓰러지고, 장면이 끝까지 그려지고 쉰다.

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


## 예고 처음부터 때 to까지 장면을 돌린다 (판정 먼저, 그림 나중 — 게임과 같은 차례).
func _run(ev: BattleEvent, to: float, seen: Callable = Callable()) -> void:
	var u := -ev.clock.warn if ev.clock.warn > 0.0 else -EVENT.warn_time
	while u <= to:
		ev.clock.warn = -u
		ev.show_node._physics_process(0.0)
		ev.sweep.tick(u)
		var p: Variant = ev.show_node._ships  # 그리기 말고 셈만 (_draw 밖)
		p.bows.follow(p.view())
		p.reds.look()
		p._track(ev.show_node.u)
		p._burn()
		if seen.is_valid():
			seen.call(u)
		u += 1.0 / 60.0


## 쓰러지는 졸병마다 그 때 곁에서 불이 붙어 있거나 막 붙는다. 뭉친 졸병의 불자리가 더 크고, 불화살은 불자리에 정확히 그 때 꽂힌다. 큰 소품 그림 위에는 불이 없다.
func test_grunts_fall_where_fire_lands() -> void:
	var ev := _event()
	var v := ev.host.view_rect()
	var foes: Array[Enemy] = []
	for k in 14:
		foes.append(_soldier(v.position + v.size * Vector2(0.08 + 0.09 * (k % 7), 0.16 + 0.55 * (k / 7) + 0.03 * (k % 3))))
	for off: Vector2 in [Vector2(-30, 0), Vector2(35, 10), Vector2(0, 30)]:
		foes.append(_soldier(v.position + v.size * Vector2(0.2, 0.42) + off))
	ev.begin_warn()
	var painter: RefCounted = ev.show_node._ships
	var d := EVENT.show.scene as FireSpreadData
	var rock := Rect2(v.position + v.size * Vector2(0.3, 0.3), Vector2(120, 120))
	painter._solid = [rock] as Array[Rect2]
	var fell := {}
	_run(ev, -0.02, func(u: float) -> void:
		for e in foes:
			if is_instance_valid(e) and not e.health.is_alive() and not fell.has(e):
				fell[e] = true
				var early: bool = EVENT.sweep.land_u(e.global_position - v.position, v.size) > u
				if early:  # 불보다 먼저 = 뱃머리에 받힘
					assert_float(u).is_less(d.bows.late[2] + d.bows.push_time - EVENT.warn_time + 0.05)
				if early or not painter._free(e.global_position):
					continue
				var near: Array = painter.nests.filter(func(n: Variant) -> bool: return n.set_down and n.at.distance_to(e.global_position) < d.catch_near and n.land < u + 0.15)
				assert_int(near.size()).override_failure_message("u %.2f %s 곁에 불이 없음" % [u, e.global_position - v.position]).is_greater(0))
	assert_int(fell.size()).is_greater(10)
	var small := 0
	var sizes := PackedFloat32Array()
	for n: Variant in painter.nests:
		sizes.append(n.r)
		small += int(n.r < d.nest_size.x * 1.15)
		if not n.shot.is_empty():
			assert_float(n.land - n.launch).is_between(0.15, d.arrow_flight.y + 0.02)
			assert_vector(painter._tip(n, 1.0)).is_equal_approx(n.at, Vector2(0.5, 0.5))
	sizes.sort()
	assert_int(small).is_greater(1)
	assert_float(sizes[-1]).is_greater(sizes[0] * 1.4)
	for f: Variant in painter._flames:
		if f.r > 0.0:
			assert_bool(rock.grow_individual(15, 0, 15, 13).has_point(f.at)).override_failure_message("소품 위의 불").is_false()


## 사용자 12-29 (메인): 뱃머리가 들어오는 길의 졸병은 받혀 배 앞에 떨어지고, 중장은 앞으로 밀리기만, 우두머리는 그대로. 배 뒤에 온 졸병은 배에 가리고, 적장은 배 위. 끝나면 제 층으로.
func test_bow_rams_and_hides_who_stands_there() -> void:
	var ev := _event()
	var v := ev.host.view_rect()
	var b := (EVENT.show.scene as FireSpreadData).bows
	var foes: Array[Enemy] = []
	for y: float in [0.2, 0.28, 0.45, 0.52, 0.7, 0.78]:
		foes.append(_soldier(v.position + v.size * Vector2(0.9, y)))
	var mid := _soldier(v.position + v.size * Vector2(0.85, 0.48))
	mid.data = load("res://data/enemies/elite_warrior.tres")
	var hp := mid.health.current
	var boss := _soldier(v.position + v.size * Vector2(0.92, 0.3))
	boss.data = load("res://data/enemies/waegun_commander.tres")
	mid.attack = EnemyAttack.new(EnemyAttackData.new())  # 내려찍기를 거는 중에 밀린다
	mid.attack.data.kind = EnemyAttackData.Kind.SLAM
	mid.attack.data.radius = 60.0
	mid.attack.target_point = mid.global_position
	mid.attack.state = EnemyAttack.State.WINDUP
	ev.begin_warn()
	var bows := ev.show_node._ships.bows as AllyBows
	var ready := b.late[2] + b.push_time - EVENT.warn_time + 0.06
	_run(ev, ready)
	ev.host.player.global_position = v.position + v.size * Vector2(0.3, 0.5)
	for e in foes:
		if is_instance_valid(e):
			assert_bool(e.health.is_alive()).override_failure_message("뱃전에 선 졸병").is_false()
	assert_int(ev.sweep.felled).is_equal(6)
	assert_int(mid.health.current).is_equal(hp)
	assert_vector(boss.global_position).is_equal(v.position + v.size * Vector2(0.92, 0.3))
	assert_float(absf(mid.attack.target_point.x - mid.global_position.x)).is_less(Enemy.ai_data().tell_drift_px + 1.0)  # 예고가 몸을 따라왔다
	mid.attack.state = EnemyAttack.State.READY
	boss.global_position.y = bows.picture(2).end.y + 200.0  # 머리만 배에 걸친 우두머리
	assert_float(mid.global_position.x).is_less(bows.picture(1).position.x)
	assert_int(ev.sweep._air.size()).is_greater(0)
	for a: Array in ev.sweep._air:
		var e := instance_from_id(a[0]) as Enemy
		if e:
			assert_float(e.global_position.x + a[2] * (1.0 - minf(a[1] / a[5], 1.0))).is_less(v.position.x + v.size.x * 0.7)
	ev.sweep.fly(INF)
	var late := _soldier(v.position + v.size * Vector2(0.95, 0.5))
	var low := _soldier(Vector2(v.position.x + v.size.x * 0.9, bows.picture(2).end.y + 40.0))
	var struck := _soldier(low.global_position)
	mid.global_position = late.global_position
	var deck := ev.show_node.get_node("Deck") as Node2D
	for i in 5:  # 붉은 예고는 네 번에 한 번 다시 모은다
		ev.show_node.u += 0.001
		bows.reds.look()
	bows._sorted.clear()
	bows._raise()
	assert_int(boss.z_index).is_greater(deck.z_index)
	assert_bool(bows.in_front(1)).is_true()
	assert_int(deck.z_index).is_greater(late.z_index)
	assert_int(low.z_index).is_greater(deck.z_index)
	assert_int(mid.z_index).is_greater(deck.z_index)
	assert_int(struck.z_index).is_greater(deck.z_index)
	assert_bool(ev.sweep._fell(struck, Vector2(-1.0, -0.12), Vector3(-60.0, b.ram.x, b.ram.y))).is_true()  # 올려 둔 채 쓰러진 몸도 제 층으로 내려온다
	ev.sweep.fly(INF)
	assert_int(struck.z_index).is_equal(0)
	ev.host.player.global_position = late.global_position  # 영웅이 배에 걸치면 배가 아래로, 곁의 적장도 영웅을 덮지 않게 제 층
	bows._sorted.clear()
	bows._raise()
	assert_bool(bows.in_front(1)).is_false()
	assert_int(mid.z_index).is_equal(0)
	ev.host.player.global_position = v.position + v.size * Vector2(0.3, 0.5)
	mid.attack.target_point = Vector2(v.end.x - 90.0, bows.picture(1).position.y + 95.0)  # 배 위의 작은 예고
	mid.attack.state = EnemyAttack.State.WINDUP
	for i in 5:
		ev.show_node.u += 0.001
		bows.reds.look()
	assert_bool(bows.in_front(1)).is_false()
	bows.settle()
	assert_int(low.z_index).is_equal(0)
	assert_int(mid.z_index).is_equal(0)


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
	_run(ev, -0.32)
	var one: Variant = painter._flames.filter(func(f: Variant) -> bool: return f.r > 40.0)[0]
	var spot: Vector2 = one.at
	var e := _soldier(spot + Vector2(0, 300))
	e.health.killable = false
	e.attack = EnemyAttack.new(EnemyAttackData.new())
	e.attack.data.kind = EnemyAttackData.Kind.SLAM
	e.attack.data.radius = 60.0
	e.attack.target_point = spot
	e.attack.state = EnemyAttack.State.WINDUP
	for i in 24:
		ev.clock.warn = 0.3 - i * 0.01
		show._physics_process(0.0)
		painter._burn()
	assert_float(painter.reds.now(one.id)).is_equal_approx(d.under_red, 0.01)
	assert_bool(painter.reds.is_low(one.id)).is_true()
	var tall := 0
	for f: Variant in painter._flames:
		tall += 1 if painter.reds.now(f.id) > 0.99 else 0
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
		if painter.has_method(&"_burn"):
			_run(ev, -0.32)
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
			assert_float(painter.reds.now(1000)).is_equal_approx(EVENT.show.scene.under_red, 0.01)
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
	for u: float in [-0.7, -0.4, -0.12]:
		_run(ev, u)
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
	_run(ev, -0.1)
	var bows := ev.show_node._ships.bows as AllyBows
	assert_int(bows.shots.size()).is_greater(5)
	for f: Variant in ev.show_node._ships._flames:
		assert_bool(f.r > 0.0 and bows.covers(f.at)).override_failure_message("우리 배 위의 불").is_false()
	for s: Array in bows.shots:
		assert_float(s[2]).is_greater_equal(b.late[s[0]] + b.push_time - EVENT.warn_time - 0.001)
