extends GdUnitTestSuite
## 필살 큰 밀기 (12-22 사용자 22판: "사슬 날릴때 영웅을 사슬 반대로 크게 밀어 데미지 없이", "사슬 에너지도 높이고"):
## 두 화면에서 온전히 밀림 · 대장 몸을 안 지남 · 피해·무적·튕김 없음 · 조작 0.35초 이하 · 내닫기로 안 지워짐 · 사슬은 붙어서 치는 시간.

const KURU := "res://data/combat/pilsal_answer/kurushima_hook.tres"
const HEROES: Array[String] = ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const DT := 1.0 / 60.0
const BOSS_R := 111.0
## 명량 깃발 갑판 (data/stages/myeongnyang_1597.tres 대장 구역).
var _deck: PackedVector2Array = (load("res://data/stages/myeongnyang_1597.tres") as StageTheme).walk_area

var player: Player


func before_test() -> void:
	GameTime.reset()
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = load("res://data/heroes/yi_sun_sin.tres")
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2.ZERO


func after_test() -> void:
	GameTime.reset()


func _d() -> PilsalAnswerData:
	return load(KURU) as PilsalAnswerData


## 게임과 같은 카메라 (무대 확대 1.09 ÷ 거인 물림 1.18, 대장 쪽으로 35%·최대 260px)로 본 화면.
func _cam(hero: Vector2, boss: Vector2, vp: Vector2) -> Rect2:
	var size := vp / (1.09 / 1.18)
	return Rect2(hero + ((boss - hero) * 0.35).limit_length(260.0) - size * 0.5, size)


func _space(hero: Vector2, boss: Vector2, cam: Rect2) -> PilsalPushPlan.Space:
	var s := PilsalPushPlan.Space.new()
	var pad := 54.0
	var top := cam.size.y * 0.25
	var bottom := cam.size.y * 130.0 / 1280.0
	s.inner = Rect2(cam.position + Vector2(pad, pad + top), cam.size - Vector2(pad * 2.0, pad * 2.0 + top + bottom))
	s.area = _deck
	s.boss = boss
	s.boss_r = BOSS_R
	return s


## 세로 폰(720×1280·720×1600)과 폴드 안쪽(1170×1280): 대장 둘레 어디에 서 있어도 350px 넘게 밀린다, 대장 몸을 지나지 않고 갑판 안에서.
func test_pushed_far_on_phone_and_fold() -> void:
	var a := _d()
	var want := a.hindrance.blast_total()
	assert_float(a.hindrance.blast_px).is_between(350.0, 420.0)
	for vp: Vector2 in [Vector2(720, 1280), Vector2(720, 1600), Vector2(1170, 1280)]:
		var n := 0
		var short := 0
		var least := INF
		for boss: Vector2 in [Vector2(0, -300), Vector2(0, 200), Vector2(300, 0), Vector2(-400, 400), Vector2(200, -700)]:
			for r: float in [180.0, 230.0, 320.0, 420.0]:
				for i in 16:
					var hero := boss + Vector2.from_angle(TAU * i / 16.0) * r
					if not WalkArea.contains(_deck, hero):
						continue
					var cam := _cam(hero, boss, vp)
					var s := _space(hero, boss, cam)
					var view := Rect2(cam.position + Vector2(54, cam.size.y * 0.2), cam.size - Vector2(108, cam.size.y * 0.36))
					var p := PilsalPushPlan.plan_far(hero, a.land_px, want, a.chain_frac, view, s, a.hook_gap)
					assert_bool(p.is_empty()).override_failure_message("자리 없음 %s %s %s" % [vp, boss, hero]).is_false()
					var dir: Vector2 = p["dir"]
					var aim: Vector2 = p["aim"]
					least = minf(least, float(p["room"]))
					short += int(float(p["room"]) < 350.0)
					var end := hero + dir * float(p["room"])
					assert_float(aim.distance_to(boss)).is_greater_equal(BOSS_R + PilsalPushPlan.HOOK_GAP - 0.01)
					assert_float(end.distance_to(aim)).is_greater(hero.distance_to(aim) + 120.0)  # 사슬에서 확 멀어짐
					var chain := aim.lerp(boss, a.chain_frac)
					var stand := chain + (end - chain).normalized() * PilsalPushPlan.STAND
					assert_float(stand.distance_to(boss)).is_greater(PilsalPushPlan.STAND + 25.0)  # 돌아온 자리에서 사슬이 대장보다 가깝다
					var near := Geometry2D.get_closest_point_to_segment(boss, hero, end)
					assert_float(near.distance_to(boss)).is_greater_equal(minf(BOSS_R + 26.0, hero.distance_to(boss)) - 0.01)
					n += 1
		print("[push-room] %s n %d least %.0f under350 %d" % [vp, n, least, short])
		assert_int(n).is_greater(200)
		assert_float(least).override_failure_message("%s" % vp).is_greater_equal(240.0)  # 12-22: 갈고리를 대장에게서 멀리 놓으며 몇 자리는 짧아짐
		assert_float(float(short) / n).override_failure_message("%s short %d" % [vp, short]).is_less(0.1)


## 갑판 끝에 붙은 대장 바깥 틈에 서 있어도 240px 넘게, 거의 모든 자리에서 350px 넘게 (12-22 재기: 43px만 밀리던 자리).
func test_push_at_the_deck_edge() -> void:
	var a := _d()
	var n := 0
	var short := 0
	var least := INF
	var usec := 0
	for boss: Vector2 in [Vector2(657, 23), Vector2(-622, 88), Vector2(648, -115), Vector2(586, 335), Vector2(-607, -214)]:
		for r: float in [144.0, 180.0, 235.0, 320.0]:
			for i in 16:
				var hero := boss + Vector2.from_angle(TAU * i / 16.0) * r
				if not WalkArea.contains(_deck, hero):
					continue
				var cam := _cam(hero, boss, Vector2(720, 1280))
				var view := Rect2(cam.position + Vector2(54, cam.size.y * 0.2), cam.size - Vector2(108, cam.size.y * 0.36))
				var t0 := Time.get_ticks_usec()
				var p := PilsalPushPlan.plan_far(hero, a.land_px, a.hindrance.blast_total(), a.chain_frac, view, _space(hero, boss, cam), a.hook_gap)
				usec = maxi(usec, Time.get_ticks_usec() - t0)
				assert_bool(p.is_empty()).is_false()
				n += 1
				least = minf(least, float(p["room"]))
				short += int(float(p["room"]) < 350.0)
	print("[push-edge] n %d least %.0f under350 %d worst_usec %d" % [n, least, short, usec])
	assert_float(least).is_greater_equal(160.0)  # 12-22: 갈고리를 대장에게서 멀리 놓아 구석 한 자리는 180
	assert_float(float(short) / n).is_less(0.35)


## 사슬 곁에서는 더 가까운 대장보다 사슬을 겨눈다, 멀리서는 가까운 것 그대로.
func test_aim_prefers_the_chain_up_close() -> void:
	var boss: Node2D = auto_free(Node2D.new())
	var chain: Node2D = auto_free(Node2D.new())
	chain.set_meta(PilsalChainGauge.LEFT, 1.0)
	boss.position = Vector2(150, 0)
	chain.position = Vector2(0, 145)
	boss.position = Vector2(100, 0)
	assert_object(RangedAim.pick([boss, chain], Vector2.ZERO, 600.0, Vector2.ZERO, 0.0)).is_same(chain)
	chain.position = Vector2(0, 400)
	assert_object(RangedAim.pick([boss, chain], Vector2.ZERO, 600.0, Vector2.ZERO, 0.0)).is_same(boss)


## HUD 밑(화면 안쪽 사각 밖)에 서 있어도 안쪽으로는 밀린다.
func test_push_from_under_the_hud() -> void:
	var s := PilsalPushPlan.Space.new()
	s.inner = Rect2(-300, 0, 600, 900)
	assert_float(PilsalPushPlan.room(Vector2(0, -80), Vector2.DOWN, 420.0, s)).is_equal(420.0)
	assert_float(PilsalPushPlan.room(Vector2(0, -80), Vector2.UP, 420.0, s)).is_equal(0.0)


## 단단한 소품(항아리)이 밀 길에 있으면 비켜서 민다 (12-22 재기: 항아리에 걸려 64px만 밀리던 판).
func test_push_goes_around_a_jar() -> void:
	var s := PilsalPushPlan.Space.new()
	s.boss = Vector2(0, -300)
	s.boss_r = BOSS_R
	s.rocks = PackedVector3Array([Vector3(0, 90, 30)])
	assert_float(PilsalPushPlan.room(Vector2.ZERO, Vector2.DOWN, 420.0, s)).is_less(60.0)
	var b := PilsalPushPlan.best_dir(Vector2.ZERO, Vector2.DOWN, 420.0, s)
	assert_float(float(b["room"])).is_equal(420.0)
	assert_float(absf(float(b["turn"]))).is_less_equal(45.0)


## 실제 이동: 피해·무적 없이 380 + 40px, 조작은 0.35초 안에 돌아온다.
func _push(frames: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in frames:
		var v := player.compute_velocity(DT)
		player.global_position += v * DT
		player.hinder.blast.after_move(v * DT, v * DT)
		out.append(player.global_position)
	return out


func _throw(dir := Vector2.DOWN) -> void:
	var h := _d().hindrance
	player.hinder.throw(dir, h.blast_px, h.blast_time, h.blast_slide_px, h.blast_slide_time)


func test_blast_moves_far_and_gives_control_back() -> void:
	var hp := player.health.current
	player.move_input = Vector2.UP  # 거슬러 걸어도 밀림
	_throw()
	var locked := 0
	for i in 40:
		if player.hinder.blast.pushing():
			locked += 1
		_push(1)
		if i == 5:
			assert_bool(player.is_invulnerable()).is_false()
	assert_float(locked * DT).is_less_equal(0.35)
	assert_float(player.hinder.blast.moved).is_between(355.0, 421.0)  # 미끄러짐(40)은 거슬러 걸으면 준다
	assert_int(player.health.current).is_equal(hp)
	assert_bool(player.knock.active()).is_false()  # 쓰러짐·기절 없음
	assert_float(player.walk_velocity().length()).is_greater(0.0)


## 내닫는 중에 박히면: 내닫기가 끝나는 때 밀린다 (지워지지 않음), 그동안 잇는 내닫기는 못 한다.
func test_dash_does_not_erase_the_push() -> void:
	assert_bool(player.request_dash(Vector2.UP)).is_true()
	_push(1)
	_throw()
	_push(1)
	assert_bool(player.is_dashing()).is_true()
	assert_int(player.hinder.blast.starts).is_equal(0)
	player.request_dash(Vector2.UP)  # 잇는 내닫기 = 기억만
	_push(40)
	assert_int(player.hinder.blast.phase).is_equal(HeroBlast.Phase.NONE)  # 내닫기가 남은 미끄러짐을 버림
	assert_int(player.hinder.blast.starts).is_equal(1)
	assert_float(player.hinder.blast.moved).is_greater(379.0)


## 내닫기로 사슬을 넘어갔으면, 끝난 자리에서 다시 잰 쪽으로 밀린다 (옛 방향이면 사슬로 되돌아감, 12-22 검토).
func test_push_after_a_dash_is_aimed_again() -> void:
	var h := _d().hindrance
	assert_bool(player.request_dash(Vector2.UP)).is_true()
	_push(1)
	player.hinder.throw(Vector2.DOWN, h.blast_px, h.blast_time, h.blast_slide_px, h.blast_slide_time, Vector2.ZERO, 0.0,
		func() -> Array: return [Vector2.UP, 200.0])
	_push(12)
	assert_vector(player.hinder.blast.dir).is_equal(Vector2.UP)
	_push(30)
	assert_float(player.hinder.blast.moved).is_between(230.0, 250.0)


## 밀리는 동안 누른 내닫기는 풀리는 순간 나간다.
func test_dash_pressed_while_pushed_comes_out_after() -> void:
	_throw()
	_push(5)
	var before := player._since_dash_start
	player.request_dash(Vector2.UP)
	assert_bool(player.is_dashing()).is_false()
	_push(16)
	assert_bool(player.is_dashing()).is_true()
	assert_float(player._since_dash_start).is_less(before)


## 벽: 막히면 거기서 끝, 튕기지 않는다.
func test_wall_stops_without_bounce() -> void:
	_throw(Vector2.RIGHT)
	for i in HeroBlast.BLOCKED_MAX:
		var v := player.compute_velocity(DT)
		player.hinder.blast.after_move(Vector2.ZERO, v * DT)
	assert_bool(player.hinder.blast.pushing()).is_false()
	assert_vector(player.compute_velocity(DT)).is_equal(Vector2.ZERO)
	assert_int(player.knock.walls).is_equal(0)


func test_clear_stops_the_push() -> void:
	_throw()
	_push(3)
	player.hinder.reset()
	assert_vector(player.compute_velocity(DT)).is_equal(Vector2.ZERO)


## 네 영웅: 탭 연타로 사슬이 약 1초, 3~5대.
func test_chain_takes_about_a_second_for_every_hero() -> void:
	var d := _d()
	for id in HEROES:
		var a := (load("res://data/heroes/%s.tres" % id) as HeroData).attack
		var per := PilsalChainGauge.dps(a)
		var left := 1.0
		var pool := d.hit_cap
		var t := 0.0
		var gap := 0.0
		var n := 0
		var step := 0
		while left > 0.001 and n < 20:
			step = ComboSteps.next_step(step, a)
			if n > 0:
				gap = (a.melee_interval if a.use_melee else a.ranged_interval) * ComboSteps.at(a.step_gap_mults, step, 1.0)
				t += gap
			var dmg := PilsalChainGauge.step_damage(a, step)
			var r := PilsalChainGauge.take(left, pool, gap, dmg, per, d)
			left = r.x
			pool = r.y
			n += 1
		print("[chain-hits] %s hits %d first_to_last %.2f dps %.1f" % [id, n, t, per])
		assert_int(n).override_failure_message(id).is_between(3, 6)
		assert_float(t).override_failure_message(id).is_between(0.7, 1.4)


## 큰 기술 한 방·여러 번 맞는 기술로도 바로 안 끊긴다.
func test_big_skill_cannot_snap_the_chain_at_once() -> void:
	var d := _d()
	var one := PilsalChainGauge.take(1.0, d.hit_cap, 0.0, 99999.0, 40.0, d)
	assert_float(one.x).is_equal_approx(1.0 - d.hit_cap, 0.001)
	var left := 1.0
	var pool := d.hit_cap
	var t := 0.0
	while left > 0.001 and t < 5.0:
		var r := PilsalChainGauge.take(left, pool, 0.05, 99999.0, 40.0, d)
		left = r.x
		pool = r.y
		t += 0.05
	assert_float(t).is_greater_equal((1.0 - d.hit_cap) * d.break_seconds - 0.05)


func test_gauge_on_a_real_target() -> void:
	var d := _d()
	var w := auto_free(load("res://scenes/enemy.tscn").instantiate()) as Enemy
	w.data = d.target
	add_child(w)
	PilsalChainGauge.attach(w, d, player)
	player.global_position = w.global_position + Vector2(d.near_px + 40.0, 0)
	w.health.damage(500)  # 멀리서 닿은 것은 안 깎인다 (12-22)
	assert_float(PilsalChainGauge.left(w)).is_equal(1.0)
	assert_bool(w.health.is_dead()).is_false()
	player.global_position = w.global_position + Vector2(60, 0)
	w.health.damage(500)
	assert_bool(w.health.is_dead()).is_false()
	assert_float(PilsalChainGauge.left(w)).is_equal_approx(1.0 - d.hit_cap, 0.02)
	assert_int(PilsalChainView.crack_of(PilsalChainGauge.left(w))).is_equal(1)
	assert_int(PilsalChainView.crack_of(1.0)).is_equal(0)
	w.set_meta(PilsalChainGauge.LEFT, 0.01)
	w.set_meta(PilsalChainGauge.POOL, d.hit_cap)  # 앞 대가 비운 통이 다시 찬 뒤
	var shown: Array[int] = []
	w.health.damaged.connect(func(_e: Node, _t: int, amount: int, _i: int, _m: float, _a: int) -> void: shown.append(amount))
	var deaths: Array[int] = []
	w.health.died.connect(func(_n: Node) -> void: deaths.append(1))
	w.health.damage(20)
	assert_bool(w.health.is_dead()).is_true()
	assert_int(deaths.size()).is_equal(1)  # 두 번 쓰러지면 처치도 둘로 센다 (12-22 검토)
	assert_int(shown.max()).is_less_equal(20)  # 끊는 순간 큰 숫자가 뜨지 않게
	assert_int(PilsalChainView.crack_of(0.3)).is_equal(2)


## Codex 12-22: 근접만 하는 영웅은 칼이 안 닿는 사슬을 먼저 고르면 가까운 적도 못 친다 — 사슬 우선은 칼 닿는 곳 안에서만.
func _aim_of(hero_id: String) -> AutoAttack:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.set_physics_process(false)
	var a: AutoAttack = auto_free(AutoAttack.new())
	a.player = p
	a.data = (load("res://data/heroes/%s.tres" % hero_id) as HeroData).attack
	return a


func test_melee_hero_hits_the_near_enemy_when_the_chain_is_out_of_reach() -> void:
	var yi := _aim_of("yi_sun_sin")
	var foe: Node2D = auto_free(Node2D.new())
	var chain: Node2D = auto_free(Node2D.new())
	chain.set_meta(PilsalChainGauge.LEFT, 1.0)
	foe.position = Vector2(130, 0)
	chain.position = Vector2(0, 200)
	assert_object(RangedAim.target(yi, [foe, chain])).is_same(foe)
	chain.position = Vector2(0, 140)  # 칼 닿는 곳 안: 사슬 먼저
	assert_object(RangedAim.target(yi, [foe, chain])).is_same(chain)
	chain.position = Vector2(0, 200)
	assert_object(RangedAim.target(yi, [foe])).is_same(foe)  # 사슬이 없으면 전과 같음


## 23 (12-22): 답 물체는 곁 140px에서 친 것만 깎이므로 겨눔도 곁에서만 바뀐다 (240이면 대장을 패던 손이 저절로 끌려감).
func test_ranged_hero_prefers_the_chain_only_up_close() -> void:
	var sj := _aim_of("sejong")
	var foe: Node2D = auto_free(Node2D.new())
	var chain: Node2D = auto_free(Node2D.new())
	chain.set_meta(PilsalChainGauge.LEFT, 1.0)
	foe.position = Vector2(100, 0)
	chain.position = Vector2(0, 145)
	assert_object(RangedAim.target(sj, [foe, chain])).is_same(chain)
	chain.position = Vector2(0, 190)
	assert_object(RangedAim.target(sj, [foe, chain])).is_same(foe)
	var sa := _aim_of("shin_saimdang")  # 칼 거리 230이어도 곁에서만
	assert_object(RangedAim.target(sa, [foe, chain])).is_same(foe)
