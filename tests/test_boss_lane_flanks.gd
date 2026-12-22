extends GdUnitTestSuite
## 빠질 길 막기 (사용자 결정 2026-12-01, 안 나): 줄 공격(돌진·찌르기) 예고와 같은 순간 줄 양옆에 나란한 붉은 예고 띠 둘
## (BossMarkData FLANKS, BossFeelData.lane_flanks). 예고 길이는 그대로, 남은 길(줄 앞쪽 비낀 곳·뒤·몸 뚫기)은 늘 하나 이상.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
## 경복궁 여진 추장은 피해 띠 대신 길 양옆 벽 (막아 두기, 사용자 고른 안 — tests/test_boss_binds.gd).
const LANE_BOSSES := ["res://data/enemies/waegun_commander.tres", "res://data/enemies/boss_general.tres"]
const HERO_DASH := [200.0, 220.0, 240.0, 260.0]  # 광개토·세종·사임당·순신


func after_test() -> void:
	BossSim.reset_globals()


func _lane_attacks(d: EnemyData) -> Array:
	var out: Array = []
	var lists: Array = [d.patterns]
	for ph in d.phases:
		lists.append(ph.patterns)
	if d.boss_feel and d.boss_feel.extra_phase:
		lists.append(d.boss_feel.extra_phase.patterns)
	if d.boss_feel and d.boss_feel.frame and d.boss_feel.draw_pool:  # 와키자카 기술 4개 (12-13): 줄 공격은 어려움+ 뽑기에만
		lists.append(d.boss_feel.draw_pool.skills)
	for l in lists:
		for a: EnemyAttackData in l:
			var x := a
			while x:
				if (x.kind == EnemyAttackData.Kind.CHARGE or x.kind == EnemyAttackData.Kind.THRUST) and not x.no_lane_flanks and not out.has(x):  # 12-22 좁은 띠(no_lane_flanks, 갈로한 활 뒤 찌르기)는 빠질 길 막기 없음
					out.append(x)
				x = x.follow_up
	return out


func test_three_lane_bosses_have_flanks_and_frog_has_none() -> void:
	for path: String in LANE_BOSSES:
		var d := load(path) as EnemyData
		assert_object(d.boss_feel.lane_flanks).override_failure_message(path).is_not_null()
		assert_int(d.boss_feel.lane_flanks.place).is_equal(BossMarkData.Place.FLANKS)
		assert_int(_lane_attacks(d).size()).override_failure_message(path).is_greater(0)
		for a: EnemyAttackData in _lane_attacks(d):
			assert_float(a.windup).is_greater_equal(UnframedBoss.min_windup(d, a))  # 예고 바닥 그대로 (보스 틀: 큰 수만 0.8)
	assert_object((load("res://data/enemies/cc_frog.tres") as EnemyData).boss_feel.lane_flanks).is_null()  # 줄 공격 없음


func _boss(path: String) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load(path)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	add_child(sp)
	sp.add_child(e)
	e.set_physics_process(false)
	return e


func test_marks_for_picks_flanks_only_for_lane_attacks() -> void:
	var e := _boss(LANE_BOSSES[0])
	var lane: EnemyAttackData = _lane_attacks(e.data)[0]
	e.attack.data = lane
	assert_object(BossMark.marks_for(e)).is_same(e.data.boss_feel.lane_flanks)
	var slam := EnemyAttackData.new()
	slam.kind = EnemyAttackData.Kind.SLAM
	e.attack.data = slam
	assert_object(BossMark.marks_for(e)).is_null()
	var own := EnemyAttackData.new()
	own.kind = EnemyAttackData.Kind.CHARGE
	own.marks = BossMarkData.new()
	e.attack.data = own
	assert_object(BossMark.marks_for(e)).is_same(own.marks)  # 공격 자체 표시가 먼저


func test_flanks_spawn_with_the_windup_parallel_to_the_lane() -> void:
	var e := _boss(LANE_BOSSES[0])
	var lane: EnemyAttackData = _lane_attacks(e.data)[0]
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	e.target = p
	e.global_position = Vector2.ZERO
	p.global_position = Vector2(0, 250)
	e.attack.data = lane
	e.attack.begin_windup(e.global_position, p)
	var marks := BossMark.spawn(e)
	var f: BossMarkData = e.data.boss_feel.lane_flanks
	assert_int(marks.size()).is_equal(2)
	for m: BossMark in marks:
		assert_float(absf(m.dir.dot(Vector2.DOWN))).is_equal_approx(1.0, 0.001)  # 줄과 나란히
		assert_float(absf(m.global_position.x)).is_equal_approx(lane.width * 0.5 + f.flank_gap + f.band_width * 0.5, 0.01)
		assert_float(m.band_len()).is_equal_approx(lane.length * (f.flank_to - f.flank_from), 0.01)
		assert_bool(m.contains(Vector2(0, 250))).is_false()  # 줄 자체는 덮지 않는다
		m.queue_free()


## 남은 길: 줄 위 어느 거리에 서 있든, 영웅 넷의 내닫기 거리로 줄·띠 둘 모두 밖에 닿는 방향이 하나 이상 있다.
func test_an_escape_always_remains() -> void:
	for path: String in LANE_BOSSES:
		var d := load(path) as EnemyData
		var f: BossMarkData = d.boss_feel.lane_flanks
		for lane: EnemyAttackData in _lane_attacks(d):
			var a := EnemyAttack.new(lane, 0.0)
			a.aim_origin = Vector2.ZERO
			a.aim_dir = Vector2.DOWN
			var marks: Array = []
			var mid := Vector2.DOWN * lane.length * (f.flank_from + f.flank_to) * 0.5
			for s in [-1.0, 1.0]:
				var m: BossMark = auto_free(BossMark.new())
				m.data = f
				m.dir = Vector2.DOWN
				m.length = lane.length * (f.flank_to - f.flank_from)
				m.position = mid + Vector2.RIGHT * s * (lane.width * 0.5 + f.flank_gap + f.band_width * 0.5)
				marks.append(m)
			var dist := 60.0
			while dist <= minf(lane.trigger_range, lane.length):
				for dash0: float in HERO_DASH:
					for dash: float in [dash0, dash0 * 1.17]:  # 이름 거리와 끝 미끄러짐까지 (PlayerDash.reach, 순신 260 → 303)
						var p := Vector2.DOWN * dist
						var ok := false
						for i in 72:
							var end := p + Vector2.from_angle(TAU * i / 72.0) * dash
							if not a.contains(end) and not marks.any(func(m: BossMark) -> bool: return m.contains(end)):
								ok = true
								break
						assert_bool(ok).override_failure_message("%s d=%d dash=%d" % [path.get_file(), dist, dash]).is_true()
				dist += 20.0


## 옆으로만 빠지는 버릇은 막힌다 (빠질 길 막기의 목적): 줄 가운데에서 바로 옆 내닫기 끝은 띠 안.
func test_straight_sideways_dash_lands_in_a_flank() -> void:
	var d := load(LANE_BOSSES[0]) as EnemyData
	var f: BossMarkData = d.boss_feel.lane_flanks
	var lane: EnemyAttackData = _lane_attacks(d)[0]
	var m: BossMark = auto_free(BossMark.new())
	m.data = f
	m.dir = Vector2.DOWN
	m.length = lane.length * (f.flank_to - f.flank_from)
	m.position = Vector2.DOWN * lane.length * (f.flank_from + f.flank_to) * 0.5 + Vector2.RIGHT * (lane.width * 0.5 + f.flank_gap + f.band_width * 0.5)
	for dash: float in HERO_DASH:  # 내닫기 끝 미끄러짐까지 (실측 순신 260 → 310px, 약 1.2배)
		assert_bool(m.contains(Vector2(dash, 250))).override_failure_message("dash %d" % dash).is_true()
		assert_bool(m.contains(Vector2(dash * 1.2, 250))).override_failure_message("dash+slide %d" % dash).is_true()


## 옆 띠는 주 공격 0.15초 뒤 터진다: 내닫기 무적(0.35초)으로 주 공격을 넘겨도 옆 띠에 내려앉으면 맞는다. 주인이 회복으로 넘어가도 남는다.
func test_flanks_strike_after_the_lane_hit() -> void:
	var e := _boss(LANE_BOSSES[0])
	var lane: EnemyAttackData = _lane_attacks(e.data)[0]
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	e.target = p
	p.global_position = Vector2(0, 250)
	e.attack.data = lane
	e.attack.begin_windup(e.global_position, p)
	var marks := BossMark.spawn(e)
	var f: BossMarkData = e.data.boss_feel.lane_flanks
	assert_float(f.strike_delay).is_equal_approx(0.15, 0.001)
	p.global_position = marks[0].global_position  # 옆 띠 위 (내닫기 끝난 자리)
	BossMark.fire(e)
	assert_bool(marks[0].struck).is_false()  # 아직
	e.attack.cancel()  # 주인은 회복으로 (owner_ok 거짓) — 늦게 터질 띠는 남는다
	var hp := p.health.current
	for i in 12:
		marks[0]._physics_process(1.0 / 60.0)
	assert_bool(marks[0].struck).is_true()
	assert_int(p.health.current).is_less(hp)
	for m: BossMark in marks:
		if is_instance_valid(m):
			m.queue_free()


## 줄에서 옆 띠로 내닫으면 줄 회피가 아니다 (회피 무적 1초가 늦게 터지는 옆 띠를 덮지 않게): escape_blocked는 내려앉을 자리로 본다.
## 띠 밖으로 내닫으면 예전처럼 회피.
func test_dashing_into_a_flank_is_not_an_evade() -> void:
	var e := _boss(LANE_BOSSES[0])
	var lane: EnemyAttackData = _lane_attacks(e.data)[0]
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	e.target = p
	p.global_position = Vector2(0, 250)
	e.attack.data = lane
	e.attack.begin_windup(e.global_position, p)
	var marks := BossMark.spawn(e)
	assert_bool(e.attack.escape_blocked.is_valid()).is_true()
	p._dash_start_pos = Vector2(0, 250)
	p._dash_dir = Vector2.RIGHT  # 바로 옆 → 띠 안에 내려앉음
	assert_bool(e.attack._into_block(p)).is_true()
	p._dash_dir = Vector2.UP.rotated(deg_to_rad(40.0))  # 우두머리 쪽으로 비껴 → 띠 앞 빈 곳
	var land := p._dash_start_pos + p._dash_dir * p.dash_distance
	assert_bool(marks.any(func(m: BossMark) -> bool: return m.contains(land))).is_false()
	assert_bool(e.attack._into_block(p)).is_false()
	e.attack.cancel()
	e.attack.begin_windup(e.global_position, p)  # 다음 예고는 표시가 다시 넣을 때까지 막힘 없음
	assert_bool(e.attack.escape_blocked.is_valid()).is_false()
	for m: BossMark in marks:
		m.queue_free()


## 걸을 수 있는 곳 기준 (Codex 9bacc8ea): 좁은 곳·가장자리에서 줄+양옆 띠가 내닫기로 닿는 빈 자리를 모두 막으면 띠를 깔지 않는다.
## 열린 곳에서는 그대로 깐다.
func _flanks_in(arena: Rect2, prep: Callable = Callable()) -> Array:
	var e := _boss(LANE_BOSSES[0])
	var sp := e.get_parent() as EnemySpawner
	sp.arena_rect = arena
	if prep.is_valid():
		prep.call(sp)
	var lane: EnemyAttackData = _lane_attacks(e.data)[0]
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	e.target = p
	e.global_position = Vector2.ZERO
	p.global_position = Vector2(0, 250)
	e.attack.data = lane
	e.attack.begin_windup(e.global_position, p)
	var marks := BossMark.spawn(e)
	return [marks, e]


func test_no_flanks_when_they_would_close_every_walkable_way() -> void:
	var got := _flanks_in(Rect2(-400, 200, 800, 100))  # 줄 방향으로 얇은 전장: 앞뒤·비낀 내닫기 끝은 모두 전장 밖, 옆은 띠 안
	assert_int((got[0] as Array).size()).is_equal(0)
	assert_bool((got[1] as Enemy).attack.escape_blocked.is_valid()).is_false()  # 띠가 없으니 줄 회피도 예전대로


func test_flanks_stay_in_an_open_arena() -> void:
	var got := _flanks_in(Rect2(-1000, -1000, 2000, 2000))
	assert_int((got[0] as Array).size()).is_equal(2)
	for m: BossMark in got[0]:
		m.queue_free()


## 실제 내려앉는 거리 (Codex): 끝 미끄러짐까지(틱 단위), 뒤로 빠지기면 그 거리·시간 배수.
func test_dash_reach_glide_and_backstep() -> void:
	var p: Player = auto_free(Player.new())
	var h := (load("res://data/heroes/yi_sun_sin.tres") as HeroData).duplicate() as HeroData
	h.dash_dir = h.dash_dir.duplicate() as DashDirData
	h.dash_dir.backstep_enabled = true  # 지금 영웅 넷은 꺼 둠: 켜졌을 때의 거리
	p.hero = h
	p.dash_distance = 260.0
	var to_enemy := Vector2.UP * 200.0
	var d := 260.0
	var side := PlayerDash.reach(p, Vector2.RIGHT, to_enemy)
	var back := PlayerDash.reach(p, Vector2.DOWN, to_enemy)
	var dk := h.dash_dir.backstep_dist_mult
	var tk := h.dash_dir.backstep_time_mult
	# 틱 단위 미끄러짐은 연속 삼각형(G/2)보다 길다 (첫 틱이 줄기 전 속도 그대로) — 실제 거리와는 test_reach_matches_a_real_dash가 견준다
	assert_float(side).is_greater(d + d / p.dash_duration * p.dash_glide_ratio * p.dash_glide_time / 2.0)
	assert_float(back).is_greater(d * dk + d * dk / (p.dash_duration * tk) * p.dash_glide_ratio * p.dash_glide_time / 2.0)
	assert_float(back).is_less(side)
	p._dash_dk = dk
	p._dash_tk = tk
	assert_float(PlayerDash.reach_now(p)).is_equal_approx(back, 0.01)  # 시작한 내닫기 배수 그대로


## 실제 무대 장치·다른 표시·다른 적 예고가 내닫기 끝을 모두 막으면 띠를 깔지 않는다 (막히지 않으면 깐다).
func _all_blocked_by(prep: Callable) -> void:
	var got := _flanks_in(Rect2(-1000, -1000, 2000, 2000), prep)
	assert_int((got[0] as Array).size()).is_equal(0)


func test_armed_cannon_lane_blocks() -> void:
	_all_blocked_by(func(sp: EnemySpawner) -> void:
		var d := (load("res://data/stages/hazards/hansan_cannon.tres") as LaneStrikeData).duplicate() as LaneStrikeData
		d.rows = PackedVector3Array([Vector3(250, -2000, 2000)])
		d.half_width = 2000.0
		var ls: LaneStrike = auto_free(LaneStrike.new(d))
		ls.set_physics_process(false)
		ls.visible = false  # 그림은 무대(host)가 있어야 한다: 판정만
		ls.rim.visible = false
		sp.add_child(ls)
		ls.row = 0
		ls.clock.warn = 0.2)  # 예고 중 (무장)


func test_grass_fire_ember_blocks_and_unarmed_does_not() -> void:
	var fire: Array = []
	var mk := func(sp: EnemySpawner) -> void:
		var d := (load("res://data/stages/hazards/manchuria_fire.tres") as FireData).duplicate() as FireData
		d.patches = PackedVector3Array([Vector3(0, 250, 120)])
		d.ember_radius = 2000.0
		var g: GrassFire = auto_free(GrassFire.new(d))
		g.set_physics_process(false)
		sp.add_child(g)
		fire.append(g)
	var free := _flanks_in(Rect2(-1000, -1000, 2000, 2000), mk)
	assert_int((free[0] as Array).size()).is_equal(2)  # 불씨 없음 (타는 칸도 없음) → 띠
	for m: BossMark in free[0]:
		m.queue_free()
	_all_blocked_by(func(sp: EnemySpawner) -> void:
		mk.call(sp)
		(fire.back() as GrassFire).ember = 0)  # 불씨 예고 중


func test_other_unfired_mark_blocks() -> void:
	_all_blocked_by(func(sp: EnemySpawner) -> void:
		var m := BossMark.new()
		var md := BossMarkData.new()
		md.radius = 5000.0
		m.data = md
		sp.add_child(m)
		m.set_physics_process(false))


func test_other_enemy_windup_blocks() -> void:
	_all_blocked_by(func(sp: EnemySpawner) -> void:
		var o: Enemy = ENEMY_SCENE.instantiate()
		o.data = load("res://data/enemies/chaser.tres")
		sp.add_child(o)
		o.set_physics_process(false)
		var w := EnemyAttackData.new()
		w.kind = EnemyAttackData.Kind.SHOCKWAVE
		w.radius = 5000.0
		o.attack.data = w
		o.attack.state = EnemyAttack.State.WINDUP)


## 진짜 Player를 내닫게 해 실제로 간 거리를 잰다 (Codex 재검 3): reach와 ±2px. 보통 내닫기와 뒤로 빠지기 배수 둘 다.
func _dash_travel(back: bool) -> Array:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	p.set_physics_process(false)
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	p.compute_velocity(dt)  # 쿨타임 등 한 틱 흘림
	assert_bool(p.request_dash(Vector2.RIGHT)).is_true()
	if back:  # DashDirection이 뒤로 빠지기로 갈랐을 때와 같은 배수
		p._dash_dk = 0.5
		p._dash_tk = 0.4
		p._dash_time_left = p.dash_duration * 0.4
	var want := PlayerDash.reach_now(p)
	var x := 0.0
	for i in 90:
		x += p.compute_velocity(dt).x * dt
	return [x, want]


func test_reach_matches_a_real_dash() -> void:
	var side := _dash_travel(false)
	assert_float(side[0]).override_failure_message("dash %.1f vs reach %.1f" % [side[0], side[1]]).is_equal_approx(side[1], 2.0)
	var back := _dash_travel(true)
	assert_float(back[0]).override_failure_message("backstep %.1f vs reach %.1f" % [back[0], back[1]]).is_equal_approx(back[1], 2.0)
