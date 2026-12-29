extends GdUnitTestSuite
## 한산 학익진 (33): 뱃머리 자리(가장자리에서 밀고 들어옴·넓은 V·온 배가 안 보임), 쏘는 차례(왼쪽 끝 → 오른쪽 끝), 화면 안 졸병 모두 쓰러짐 · 정예 몫 · 우두머리 0.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const HERO := preload("res://data/heroes/yi_sun_sin.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const EVENT := preload("res://data/stages/setpieces/hansan_crane_wing.tres")
const VIEW := Vector2(660, 1174)


func after_test() -> void:
	for n in get_children():
		if n is StageHazards:
			n.free()


func _event(data: BattleEventData = EVENT) -> BattleEvent:
	var hz := StageHazards.new()
	add_child(hz)
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	h.max = 100
	h.current = 100
	p.add_child(h)
	add_child(p)
	p.hero = HERO
	p.set_physics_process(false)
	hz.player = p
	hz.setup([data] as Array[StageHazardData])
	var ev := hz.get_child(0) as BattleEvent
	ev.set_piece = null
	return ev


func _enemy(at: Vector2, boss: bool = false, elite: bool = false, hp: int = 5000) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	var d := SOLDIER.duplicate() as EnemyData
	d.is_boss = boss
	d.is_elite = elite
	e.data = d
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = at
	e.health.max = hp
	e.health.current = hp
	return e


## 사용자 12-28: 뱃머리만 가장자리에서 크게. 온 배가 화면 안에 다 보이거나 뒤가 드러나는 틀이 없고, 화면 가운데는 비어 있다.
func test_only_bows_push_in_from_the_edges() -> void:
	var b := (EVENT.show.scene as CraneWingData).bows
	var warn := EVENT.warn_time
	for view: Vector2 in [VIEW, Vector2(660, 733)]:  # 세로 폰, 접는 폰 안쪽
		for i in b.count():
			var side := float(b.side[i])
			var size := AllyBows.size_of(b, i, view)
			assert_float(size.y / view.y).override_failure_message("배 %d 크기" % i).is_between(0.25, 0.345)
			for f in int((warn + b.leave.y) * 60.0):
				var u := f / 60.0 - warn
				var tip := AllyBows.tip_at(b, i, u, warn, view)
				assert_float(tip.x * side + size.x * b.solid).override_failure_message("배 %d u %.2f: 배 뒤가 화면 안" % [i, u]).is_greater_equal(view.x * 0.5)
				assert_float(tip.x * side).override_failure_message("배 %d u %.2f: 가운데를 덮음" % [i, u]).is_greater(view.x * 0.12)
			assert_float(AllyBows.tip_at(b, i, -warn, warn, view).x * side).is_greater_equal(view.x * 0.5)
			assert_float(AllyBows.tip_at(b, i, b.leave.y, warn, view).x * side).is_greater(view.x * 0.5)
	# 날개: 위의 배가 더 바깥. 아래 배도 오른쪽 아래 단추 위에 선다
	assert_that(b.side).is_equal(PackedInt32Array([-1, -1, 1, 1]))
	for k: Array in [[0, 1], [3, 2]]:
		assert_float(b.at[k[0]].y).is_less(b.at[k[1]].y)
		assert_float(b.at[k[0]].x).is_less(b.at[k[1]].x)
	for i in b.count():
		assert_float(b.at[i].y + b.tall * b.scale[i] * 0.5).is_less(0.38)


## 저마다 제 포를 쏘기 전에 다 멈춰 선다. 배는 넷이어도 차례 포는 여덟 발 그대로, 왼쪽부터 차례로, 모든 배가 쏜다.
func test_ships_stand_before_firing_and_shots_stay_eight() -> void:
	var d := EVENT.show.scene as CraneWingData
	var b := d.bows
	assert_int(d.shots).is_equal(8)
	var seen := {}
	var last := 0
	for k in d.shots:
		var i := d.gunner(k)
		assert_int(i).is_between(last, last + 1)
		last = i
		if seen.has(i):
			continue
		seen[i] = true
		var c := d.shots / 2
		var x := EVENT.sweep.side_part * (k + 0.5) / c if k < c else 1.0 - EVENT.sweep.side_part * (d.shots - k - 0.5) / c
		assert_float(b.late[i] + b.push_time - EVENT.warn_time).override_failure_message("배 %d: 늦음" % i).is_less_equal(EVENT.sweep.land_u(Vector2(x, 0.5) * VIEW, VIEW) - d.flight)
	assert_int(seen.size()).is_equal(b.count())
	for i in b.count():
		for k in i:
			assert_bool(b.scale[i] == b.scale[k]).is_false()
	assert_float(b.smoke_life).is_less_equal(0.5)
	assert_int(AllyBows.chip_cell(b, -0.01)).is_equal(-1)
	assert_int(AllyBows.chip_cell(b, 0.0)).is_equal(0)
	assert_int(AllyBows.chip_cell(b, b.chip_frame * 6.0)).is_equal(-1)


func test_guns_run_from_left_tip_to_right_tip_then_middle_last() -> void:
	var d := EVENT.show.scene as CraneWingData
	var s := EVENT.sweep
	var last := -INF
	for x: float in [0.0, 0.1, 0.2, 0.3, 0.7, 0.8, 0.9, 1.0]:
		var t := s.land_u(Vector2(x, 0.5) * VIEW, VIEW)
		assert_float(t).override_failure_message("x %.1f" % x).is_greater(last)
		assert_float(t).is_less(0.0)
		last = t
	assert_float(s.land_u(VIEW * 0.5, VIEW)).is_equal(0.0)
	assert_float(s.first_u - d.flight).is_greater(-EVENT.warn_time)  # 첫 포도 예고 안에서 떠난다


func test_soldiers_on_screen_all_fall_in_order_boss_untouched() -> void:
	var ev := _event()
	var view := ev.host.view_rect()
	var at := func(x: float, y: float) -> Vector2: return view.position + view.size * Vector2(x, y)
	var left := _enemy(at.call(0.05, 0.3))
	var right := _enemy(at.call(0.95, 0.8))
	var mid := _enemy(at.call(0.5, 0.1))
	var off := _enemy(at.call(1.3, 0.5))
	var elite := _enemy(at.call(0.1, 0.5), false, true)
	var boss := _enemy(at.call(0.5, 0.4), true)
	ev.begin_warn()
	ev.sweep.tick(-1.2)
	assert_int(ev.sweep.felled).is_equal(0)
	ev.sweep.tick(-0.7)
	assert_bool(left.health.is_alive()).is_false()
	assert_bool(right.health.is_alive()).is_true()
	ev.sweep.tick(-0.1)
	assert_bool(right.health.is_alive()).is_false()
	assert_bool(mid.health.is_alive()).is_true()
	assert_int(elite.health.current).is_equal(5000)
	ev.strike()
	assert_bool(mid.health.is_alive()).is_false()
	assert_int(ev.sweep.felled).is_equal(3)
	assert_int(off.health.current).is_equal(5000)
	assert_int(elite.health.current).is_equal(5000 - roundi(EVENT.enemy_damage * EVENT.commander_scale))
	assert_int(boss.health.current).is_equal(5000)


func test_wing_draws_whole_scene_then_rests() -> void:
	var ev := _event()
	_enemy(Vector2(0, -200))
	ev.begin_warn()
	var show := ev.show_node
	var bows := show._ships.bows as AllyBows
	assert_int(bows.shots.size()).is_equal(16)
	assert_int(bows.bursts.size()).is_equal(16)
	for s: Array in bows.shots:  # 불의 뿌리는 밀리는 배의 포구에 붙어 간다
		assert_float(bows.kick_of(s[0], s[2] + 0.03)).is_greater(0.8)
		var still := bows.frame(s[0], s[2] + 0.03, 0.0) * ((bows.d.guns[s[1] % 2] - Vector2(1.0, 0.5)) * AllyBows.size_of(bows.d, s[0], bows.view.size))
		assert_float((bows.muzzle(s, s[2] + 0.03).x - still.x) * bows.d.side[s[0]]).is_greater(bows.d.recoil.x * 0.6)
	for j in 16:  # 닿는 때는 판정과 같다: 양옆 여덟 발은 차례로, 가운데 여덟 발은 큰 타에
		assert_float(bows.bursts[j][1]).is_equal_approx(bows.shots[j][2] + (EVENT.show.scene as CraneWingData).flight, 0.001)
		assert_vector(bows.bursts[j][0]).is_equal(bows.shots[j][3])
		if j >= 8:
			assert_float(bows.bursts[j][1]).is_equal(0.0)
		elif j > 0:
			assert_float(bows.bursts[j][1]).is_greater(bows.bursts[j - 1][1])
	for u: float in [-1.4, -0.9, -0.4, -0.05]:
		ev.clock.warn = -u
		show._physics_process(0.0)
		await get_tree().process_frame
		assert_int(show.stamps).override_failure_message("u %.2f" % u).is_greater(0)
	assert_float(show.after_time()).is_greater_equal((EVENT.show.scene as CraneWingData).bows.leave.y)
	ev.clock.warn = -1.0
	ev.strike()
	for i in 60:
		show._physics_process(0.1)
	assert_bool(show.active()).is_false()


## 방패 든 졸병(정면 막기 0.3배)도, 일어나는 중인 졸병도 한 번에 쓰러진다. 숨은 몸은 건너뛰고 세지 않는다.
func test_shield_and_rising_soldiers_fall_hidden_ones_wait() -> void:
	var ev := _event()
	var at := ev.host.view_rect().position + ev.host.view_rect().size * Vector2(0.05, 0.4)
	var shield: Enemy = ENEMY_SCENE.instantiate()
	shield.data = load("res://data/enemies/waegun_heavy.tres")
	add_child(auto_free(shield))
	shield.set_physics_process(false)
	shield.global_position = at
	var hidden := _enemy(at + Vector2(10, 60))
	hidden.health.damageable = false
	ev.begin_warn()
	ev.sweep.tick(-0.6)
	assert_bool(shield.health.is_alive()).override_failure_message("방패").is_false()
	assert_bool(hidden.health.is_alive()).is_true()
	assert_int(ev.sweep.felled).is_equal(1)
	hidden.health.damageable = true
	ev.sweep.tick(-0.55)
	assert_bool(hidden.health.is_alive()).is_false()


## 큰 타 때 일어나는 중이던 졸병은 다 일어나면 쓰러진다. 큰 타 뒤에 새로 온 졸병은 그대로.
func test_soldier_rising_at_strike_falls_after() -> void:
	var ev := _event()
	ev.set_physics_process(false)
	var rising := _enemy(Vector2(0, -200))
	rising.phase_invuln = 0.3
	ev.begin_warn()
	ev.strike()
	assert_bool(rising.health.is_alive()).is_true()
	var fresh := _enemy(Vector2(60, -200))
	ev.sweep.late(0.1)
	assert_bool(rising.health.is_alive()).is_true()
	rising.phase_invuln = 0.0
	ev.sweep.late(0.1)
	assert_bool(rising.health.is_alive()).is_false()
	assert_bool(fresh.health.is_alive()).is_true()


## 배의 포에 쓰러진 졸병은 순신의 물 얼룩 없이: 쓰러지는 순간에만 표시가 붙고, 물 모습을 내지 않는다.
func test_felled_by_guns_leaves_no_water() -> void:
	var ev := _event()
	assert_bool(EVENT.sweep.fell_plain).is_true()
	var e := _enemy(ev.host.view_rect().position + ev.host.view_rect().size * Vector2(0.05, 0.3))
	var fb: Feedback = auto_free(Feedback.new())
	fb.player = ev.host.player
	assert_str(String(DeathCause.element_of(fb))).is_equal("water")
	assert_bool(DeathCause.burst(fb, e, 10, false)).is_true()
	var seen: Array = []
	e.health.died.connect(func(_n: Node) -> void: seen.append([e.has_meta(EnemyDamage.PLAIN), DeathCause.burst(fb, e, 10, false)]))
	ev.begin_warn()
	ev.sweep.tick(-0.6)
	assert_array(seen).is_equal([[true, false]])
	# 큰 타의 몫에 쓰러지는 정예도 물 없이. 산 몸에는 표시가 남지 않는다
	var weak := _enemy(ev.host.view_rect().get_center(), false, true)
	weak.health.current = 1
	weak.health.died.connect(func(_n: Node) -> void: seen.append([weak.has_meta(EnemyDamage.PLAIN), DeathCause.burst(fb, weak, 10, true)]))
	var strong := _enemy(ev.host.view_rect().get_center() + Vector2(80, 0), false, true)
	ev.sweep.strike()
	assert_array(seen).is_equal([[true, false], [true, false]])
	assert_bool(strong.health.is_alive()).is_true()
	assert_bool(strong.has_meta(EnemyDamage.PLAIN)).is_false()


## 날아가는 쪽: 정하면 그쪽, 정하지 않으면 영웅 반대쪽 그대로. 다음 타에는 남지 않는다.
func test_felled_soldier_flies_where_the_sweep_pushes() -> void:
	for dir: Vector2 in [Vector2.RIGHT, Vector2.ZERO]:
		var ev := _event()
		ev.sweep.d = EVENT.sweep.duplicate() as SetPieceSweepData
		ev.sweep.d.fell_dir = dir
		var e := _enemy(ev.host.view_rect().position + ev.host.view_rect().size * Vector2(0.05, 0.3))
		e.target = ev.host.player
		var from_hero := (e.global_position - ev.host.player.global_position).normalized()
		ev.begin_warn()
		ev.sweep.tick(-0.6)
		assert_bool(e.health.is_alive()).is_false()
		assert_vector(e.last_hit_dir()).is_equal_approx(dir if dir != Vector2.ZERO else from_hero, Vector2.ONE * 0.01)
		assert_bool(e.has_meta(EnemyDamage.BLOW)).is_false()
	# 영웅이 방금 친 기억이 남아 있어도 (HitBlow) 쓸기에 맞는 동안은 민 쪽이 먼저
	var m := _enemy(Vector2(0, -200))
	HitBlow.set_side(1, Vector2(0, 100), m)
	assert_bool(HitBlow.mine(m)).is_true()
	m.set_meta(EnemyDamage.BLOW, Vector2.RIGHT)
	assert_bool(HitBlow.mine(m)).is_false()
	HitBlow.clear()


## 정예·적장이 묶이는 시간은 예전 장면(0.8초의 절반)보다 길지 않다.
func test_commander_hold_is_not_longer_than_before() -> void:
	for id: String in ["hansan_crane_wing", "myeongnyang_anwi", "noryang_joint_fire", "tsushima_gihae"]:
		var act: SetPieceActData = (load("res://data/stages/setpieces/%s.tres" % id) as BattleEventData).show.act
		assert_float(act.omen_commander).override_failure_message(id).is_equal(0.8)
		assert_float(act.gust_reach).override_failure_message(id).is_less_equal(420.0)


## 사용자 12-29 "배가 고정되어 있는데 카메라 이동하면 둥둥 떠다녀서": 영웅이 어디로 달려도 선 배는 땅의 그 자리. 물러날 때는 지금 화면 밖까지 뒤로만 가고, 너무 멀면 옅어진다.
func test_ships_stay_on_the_ground_while_the_hero_runs() -> void:
	for id: String in ["hansan_crane_wing", "myeongnyang_anwi", "noryang_joint_fire"]:
		for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP]:
			var ev := _event(load("res://data/stages/setpieces/%s.tres" % id) as BattleEventData)
			ev.set_physics_process(false)
			ev.begin_warn()
			var show := ev.show_node
			show.set_physics_process(false)
			var bows := show._ships.bows as AllyBows
			var b := bows.d
			var start := ev.host.player.global_position
			var stood := {}
			var last := {}
			var frames := int((ev.data.warn_time + b.leave.y) * 60.0) + 1
			for f in frames:
				show.u = minf(f / 60.0 - ev.data.warn_time, b.leave.y)
				ev.host.player.global_position = start + way * 450.0 * f / 60.0
				bows.follow(ev.host.view_rect())
				for i in b.count():
					var note := "%s %s 배 %d u %.2f" % [id, way, i, show.u]
					var at := bows.frame(i, show.u, 0.0).origin
					if show.u >= b.late[i] + b.push_time - ev.data.warn_time and show.u <= bows._left[i]:
						if stood.has(i):
							assert_vector(at).override_failure_message(note).is_equal_approx(stood[i], Vector2.ONE * 0.01)
						stood[i] = at
					elif show.u > bows._left[i]:
						assert_float((at.x - last[i].x) * b.side[i]).override_failure_message(note + ": 물러나다 다시 들어옴").is_greater_equal(-0.01)
					last[i] = at
			var view := ev.host.view_rect()
			for i in b.count():
				var tip: float = last[i].x
				var stern := tip + b.side[i] * bows.size_at(i).x
				assert_bool(bows.shown(i, b.leave.y) < 0.01 or maxf(tip, stern) <= view.position.x or minf(tip, stern) >= view.end.x).override_failure_message("%s %s 배 %d: 화면 안에서 사라짐" % [id, way, i]).is_true()
			show.u = INF


## 뱃머리 뒤는 잘린 직선이 아니라 저마다 다른 길이로 스러진다. 서 있는 동안 스러지는 자리는 화면 밖 (펼친 폴드·세로 폰).
func test_hull_fades_out_behind_the_bow_and_off_screen() -> void:
	for path: String in ["wing_hansan", "anwi_break", "fire_spread"]:
		var b: AllyBowsData = load("res://data/vfx/ally/setpiece/%s.tres" % path).bows
		var im := b.tex.get_image()
		if im.is_compressed():
			im.decompress()
		var ends := {}
		for y in range(130, 560, 5):
			var x := 0
			while x < im.get_width() and im.get_pixel(x, y).a < 0.5:
				x += 1
			assert_int(x).is_greater(0)
			ends[x / 12] = true
		assert_int(ends.size()).is_greater(8)
		for view: Vector2 in [Vector2(1057, 1174), Vector2(528, 1174)]:
			for i in b.count():
				var size := AllyBows.size_of(b, i, view)
				for f in int((EVENT.warn_time + b.leave.x) * 60.0):  # 밀렸다 서는 동안까지
					var u := f / 60.0 - EVENT.warn_time
					var tip := AllyBows.tip_at(b, i, u, EVENT.warn_time, view)
					assert_float(tip.x * b.side[i] + size.x * b.solid - size.y * 0.5 * sin(deg_to_rad(absf(b.tilt_deg + b.lean[i])))).override_failure_message("%s %s 배 %d u %.1f" % [path, view, i, u]).is_greater_equal(view.x * 0.5)


## 영웅이 뱃머리 위로 올라오면 그 배는 제 포를 다 쏜 뒤 먼저 물러난다. 쏘는 때는 그대로, 다른 배도 그대로.
func test_ship_backs_away_first_when_the_hero_steps_on_it() -> void:
	var ev := _event()
	ev.set_physics_process(false)
	ev.begin_warn()
	var show := ev.show_node
	show.set_physics_process(false)
	var bows := show._ships.bows as AllyBows
	var shots := bows.shots.map(func(s: Array) -> float: return s[2])
	show.u = -EVENT.warn_time
	bows.follow(ev.host.view_rect())
	show.u = -0.9
	bows.follow(ev.host.view_rect())
	var stand := bows.frame(1, -0.9, 0.0).origin
	ev.host.player.global_position = stand + Vector2(-60.0, 40.0)
	for f in 140:
		show.u = -0.9 + f / 60.0
		if show.u > bows.d.leave.y:
			break
		bows.follow(ev.host.view_rect())
		if show.u < bows._done(1):
			assert_vector(bows.frame(1, show.u, 0.0).origin).is_equal_approx(stand, Vector2.ONE * 0.01)
	assert_float(bows._left[1]).is_between(bows._done(1), bows._done(1) + 0.05)
	assert_float(bows._left[1]).is_less(bows.d.leave.x - 0.3)
	assert_float(bows._left[3]).is_equal(bows.d.leave.x)
	assert_float(bows.frame(1, bows._left[1] + 0.3, 0.0).origin.x).is_less(stand.x - 20.0)
	assert_float(bows.shown(1, bows._left[1])).is_equal_approx(1.0, 0.01)  # 뚝 사라지지 않고 끌려 나가며 옅어진다
	assert_float(bows.shown(1, bows._left[1] + 0.2)).is_between(0.3, 0.7)
	assert_float(bows.shown(1, bows._left[1] + 0.42)).is_less(0.01)
	assert_float(bows.shown(3, bows._left[1] + 0.42)).is_equal(1.0)
	assert_array(bows.shots.map(func(s: Array) -> float: return s[2])).is_equal(shots)
	# 배를 지나쳐 달려가 스러지는 뒤쪽이 보이면 쏘기가 남았어도 바로 걷히고, 남은 포탄은 화면 밖에서 온다. 서 있으면 아무도 먼저 떠나지 않는다
	var fired := bows.shots.duplicate(true)
	for run: float in [0.0, -450.0, -700.0]:
		ev.host.player.global_position = Vector2.ZERO
		show.u = -EVENT.warn_time
		bows.reset(ev.host.view_rect(), EVENT.warn_time)
		bows.shots = fired.duplicate(true)
		bows.follow(ev.host.view_rect())
		for f in 110:
			show.u = -0.9 + f / 60.0
			ev.host.player.global_position.x = run * minf(f / 30.0, 1.0)
			bows.follow(ev.host.view_rect())
		assert_bool(bows._left[1] < bows.d.leave.x).override_failure_message("달린 px %.0f" % run).is_equal(run != 0.0)
		for s: Array in bows.shots:
			if run != 0.0 and s[0] == 1 and s[2] > bows._left[1]:
				assert_bool(ev.host.view_rect().has_point(bows.muzzle(s, s[2]))).is_false()
	assert_float(bows._left[1]).is_less(bows._done(1) - bows.d.recoil.y)  # 마지막 포보다 먼저 걷혔다
	show.u = INF


## 서 있기만 하면 어느 전장·화면에서도 배가 먼저 떠나지 않는다 (대장 때문에 화면이 비켜 가 있어도).
func test_no_ship_leaves_early_while_the_hero_stands() -> void:
	for id: String in ["hansan_crane_wing", "myeongnyang_anwi", "noryang_joint_fire"]:
		var ev := _event(load("res://data/stages/setpieces/%s.tres" % id) as BattleEventData)
		ev.set_physics_process(false)
		ev.begin_warn()
		var show := ev.show_node
		show.set_physics_process(false)
		var bows := show._ships.bows as AllyBows
		for size: Vector2 in [Vector2(660, 1540), Vector2(660, 1174), Vector2(1057, 1174)]:
			for off: Vector2 in [Vector2.ZERO, Vector2(0, -105), Vector2(0, 105), Vector2(-135, 0), Vector2(135, 0)]:  # x = 서서 치는 한 묶음의 걸음만큼 화면이 옆으로
				var view := Rect2(ev.host.player.global_position - size * 0.5 + Vector2(0.0, off.y), size)
				bows.reset(view, ev.data.warn_time)
				for f in int((ev.data.warn_time + bows.d.leave.x) * 60.0):
					show.u = f / 60.0 - ev.data.warn_time
					bows.follow(Rect2(view.position + Vector2(off.x * clampf(show.u / 0.9 + 1.0, 0.0, 1.0), 0.0), size))
				for i in bows.d.count():
					assert_float(bows._left[i]).override_failure_message("%s %s 비킴 %s 배 %d: 서 있는데 %.2f에 떠남" % [id, size, off, i, bows._left[i]]).is_equal(bows.d.leave.x)
		show.u = INF
