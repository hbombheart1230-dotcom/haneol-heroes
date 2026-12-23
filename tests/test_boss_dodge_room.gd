extends GdUnitTestSuite
## 사용자 23: 시마즈 필살 띠를 굳은 뒤 내닫기 한 번으로 정말 나가나 · 오시와케 징이 밀어낸 자리에서 나갈 틈이 있나. 네 영웅, 게임 물리로.

const HEROES: Array[String] = ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const REACT := 0.35


func _hero(id: String) -> Player:
	var p := Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/%s.tres" % id)
	add_child(p)
	return p


func _boss(p: Player, d: EnemyData, at: Vector2) -> Enemy:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = p
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	var e := sp.spawn_at(d, at)
	e.set_physics_process(false)
	return e


func _wait(secs: float) -> void:
	for i in roundi(secs * Engine.physics_ticks_per_second):
		await get_tree().physics_frame


func _shimazu() -> EnemyData:
	return BossModePick.with_mode(load("res://data/enemies/noryang_shimazu.tres"), load("res://data/enemies/boss_modes/noryang_shimazu_counter.tres"))


## 굳은 뒤: 걷기를 놓은 내닫기 한 번이 옆에서 30도 빗나가도 산다. 굳기 전에 내닫고 서 있으면 띠가 따라와 맞는다.
func test_one_dash_after_the_lock_leaves_the_shimazu_band() -> void:
	for id in HEROES:
		for deg: float in [0.0, 30.0, -30.0]:
			var p := _hero(id)
			p.global_position = Vector2(0, 320)
			var e := _boss(p, _shimazu(), Vector2.ZERO)
			PilsalRange.start(e)
			PilsalRange.lock_now(e)
			assert_bool(e.has_meta(PilsalRange.LOCKED)).is_true()
			p.request_dash(Vector2.RIGHT.rotated(deg_to_rad(deg)))
			await _wait(0.4)
			print("[dodge-room] 시마즈 %s %.0f도: 옆으로 %.0f" % [id, deg, absf(p.global_position.x)])
			assert_bool(PilsalRange.hits(e, p)).override_failure_message("%s %.0f도 %s" % [id, deg, p.global_position]).is_false()
			PilsalRange.clear(e)
			e.free()
			p.free()


## 필살 범위가 있는 모든 대장 (게임에서 쓰는 틀).
func _ranged_bosses() -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	for f in DirAccess.get_files_at("res://data/enemies"):
		var d := load("res://data/enemies/" + f) as EnemyData if f.ends_with(".tres") else null
		if d and d.is_boss and d.boss_feel and d.boss_feel.frame:
			d = BossModePick.apply(d)
			if d.boss_feel.frame.pilsal_range_kind > 0:
				out.append(d)
	return out


## 네 영웅 × 모든 대장: 굳고 0.35초 뒤 내닫기 한 번이 (걷기 없이) 칠 때까지 끝나고 밖에 선다. 띠는 30도 빗나가도.
func test_every_hero_can_dash_out_of_every_finisher() -> void:
	var bosses := _ranged_bosses()
	print("[dodge-room] 필살 범위 대장 %d" % bosses.size())
	assert_int(bosses.size()).is_greater_equal(12)
	var bad := PackedStringArray()
	for d in bosses:
		var f := d.boss_feel.frame
		for id in HEROES:
			var p := _hero(id)
			p.global_position = Vector2(0, 320)
			var e := _boss(p, d, Vector2.ZERO)
			PilsalRange.start(e)
			PilsalRange.lock_now(e)
			var out := Vector2.RIGHT.rotated(deg_to_rad(30.0)) if f.pilsal_range_kind == PilsalRange.Kind.CHARGE else Vector2.DOWN
			var outs: PackedVector2Array = e.get_meta(PilsalRange.OUTS, PackedVector2Array())
			if not outs.is_empty():  # 새 모양: 예고 화살이 가리키는 살 곳 쪽 (틈이 넓은 만큼 빗나가도)
				out = outs[0].normalized().rotated(deg_to_rad(float({PilsalRange.Kind.CROSS: 8.0, PilsalRange.Kind.POCKET: 18.0, PilsalRange.Kind.FAN: 22.0, PilsalRange.Kind.PAIR: 22.0, PilsalRange.Kind.FOLD: 18.0, PilsalRange.Kind.RAYS: 13.0}.get(f.pilsal_range_kind, 30.0))))
			p.request_dash(out)
			await _wait(f.pilsal_range_lock - REACT - 0.02)
			if PilsalRange.hits(e, p):
				bad.append("%s %s: %.0f 갔는데 끝 %.0f" % [d.id, id, p.global_position.distance_to(Vector2(0, 320)), f.pilsal_range_exit])
			PilsalRange.clear(e)
			e.free()
			p.free()
	assert_array(bad).override_failure_message(", ".join(bad)).is_empty()


func test_a_dash_before_the_lock_is_followed() -> void:
	var p := _hero("gwanggaeto")
	p.global_position = Vector2(0, 320)
	var e := _boss(p, _shimazu(), Vector2.ZERO)
	PilsalRange.start(e)
	p.request_dash(Vector2.RIGHT)
	await _wait(0.4)
	PilsalRange.tick(e)
	PilsalRange.lock_now(e)
	assert_bool(PilsalRange.hits(e, p)).is_true()
	PilsalRange.clear(e)
	p.free()


## 반응 0.35초 뒤 걸어서만은 못 나간다 (내닫기가 답).
func test_walking_alone_stays_in_the_band() -> void:
	var f := _shimazu().boss_feel.frame
	for id in HEROES:
		var h := load("res://data/heroes/%s.tres" % id) as HeroData
		assert_float(h.move_speed * (f.pilsal_range_lock - REACT)).override_failure_message(id).is_less(f.pilsal_range_exit)


func _gong() -> EnemyAttackData:
	for a in (load("res://data/enemies/silla_relief_chief.tres") as EnemyData).patterns:
		if a.move_name == "징 울림 물결":
			return a
	return null


## 징: 곁에 있으면 피해 없이 밀린다. 밀려난 자리는 (광개토가 버텨 반만 밀려도) 모두 이어지는 고리 안이다.
func test_the_gong_pushes_without_damage_into_the_ring() -> void:
	var g := _gong()
	var ring := g.follow_up
	for id in HEROES:
		for from: float in [70.0, 150.0, 228.0]:
			var p := _hero(id)
			p.global_position = Vector2(0, from)
			var e := _boss(p, load("res://data/enemies/silla_relief_chief.tres"), Vector2.ZERO)
			e.attack.data = g
			e.attack.aim_origin = Vector2.ZERO
			var hp := p.health.current
			var r := e.attack.strike(p)
			assert_int(r).is_equal(EnemyAttack.Result.HIT)
			EnemyActions.on_attack_result(e, r)
			for i in 240:  # 밀릴 때 화면이 잠깐 멈춘다 (멈춘 동안은 틱이 돌아도 시간이 거의 안 감)
				await get_tree().physics_frame
				if not p.cc_guard.pulling():
					break
			await _wait(0.05)
			var at := p.global_position.length()
			print("[dodge-room] 징 %s %.0f → %.0f" % [id, from, at])
			assert_int(p.health.current).is_equal(hp)
			assert_float(at).override_failure_message("%s %.0f → %.0f" % [id, from, at]).is_between(from + 200.0, from + 300.0)
			assert_bool(EnemyAttackHit.in_ring(at, ring.ring_inner, ring.radius)).is_true()
			assert_bool(EnemyAttackHit.in_ring(from + g.push_distance * 0.5, ring.ring_inner, ring.radius)).is_true()
			e.free()
			p.free()


## 고리 어디서든: 반응 0.35초 뒤 내닫기 한 번이면 안쪽이나 바깥으로 나가고, 한가운데서는 걸어서 못 나간다.
func test_one_dash_leaves_the_ring_from_anywhere() -> void:
	var ring := _gong().follow_up
	assert_bool(ring.strike_at_self).is_true()  # 내닫기를 읽어 예고를 줄이지 않는다
	var mid := (ring.ring_inner + ring.radius) * 0.5
	for id in HEROES:
		var h := load("res://data/heroes/%s.tres" % id) as HeroData
		var worst := (ring.radius - ring.ring_inner) * 0.5
		var need := REACT + h.dash_duration * worst / h.dash_distance
		var fast := ring.windup * 0.72  # 광폭 빠르기 (test_chain_escape가 잰 0.504 / 0.7)
		print("[dodge-room] 고리 %s 가운데 %.0f에서 %.0f px, 여유 %.2f초 (광폭 %.2f초)" % [id, mid, worst, ring.windup - need, fast - need])
		assert_float(fast - need).override_failure_message(id + " 광폭").is_greater(0.08)
		assert_float(worst).override_failure_message(id).is_less(h.dash_distance)
		assert_float(ring.windup - need).override_failure_message(id).is_greater(0.15)
		assert_float(h.move_speed * (ring.windup - REACT)).override_failure_message(id).is_less(worst)


## 고리는 큰 수다 (메인 12-23: 밀려난 뒤 안 내닫으면 아프게): 최대 체력 32%, 내닫기로 피하면 기세 칸, 예고 동안 무리가 숨죽인다. 첫 울림은 아님.
func test_the_ring_is_the_big_hit() -> void:
	var p := _hero("gwanggaeto")
	p.global_position = Vector2(0, 350)
	var e := _boss(p, load("res://data/enemies/silla_relief_chief.tres"), Vector2.ZERO)
	var gong := _gong()
	var ring := gong.follow_up
	assert_bool(BigHit.is_big(gong)).is_false()
	assert_bool(BossMomentum.big(e, gong)).is_false()
	assert_bool(BossMomentum.big(e, ring)).is_true()
	assert_bool(BossHush.chain_has_big(gong)).is_true()  # 징부터 고리 끝까지 무리가 새 예고를 멈춘다
	assert_int(BossFrame.hit_damage(e, ring, p)).is_equal(roundi(p.health.max * 0.32))
	for who: Array in [[gong, false], [ring, true]]:  # 큰 수 예고 중에만 (BossFairGate: 부르기·무리가 기다림)
		e.attack.data = who[0]
		e.attack.state = EnemyAttack.State.WINDUP
		assert_bool(BossFairGate.big_now(e)).is_equal(who[1])
	e.attack.aim_origin = Vector2.ZERO  # 고리에서 내닫아 나감 → 기세 한 칸
	e.attack.last_struck = ring
	p.request_dash(Vector2.DOWN)
	await _wait(0.2)
	var r := e.attack.strike(p)
	assert_int(r).is_equal(EnemyAttack.Result.EVADED)
	BossMomentum.on_strike(e, r)
	assert_int(BossMomentum.stacks(e)).is_equal(1)
	p.free()
