extends GdUnitTestSuite
## 광개토 G안 (사용자 12-13 '묶음으로', docs/research/ggt_tank_12-13.md): 내닫기 충전 1.1 · 되찾기(RallyData/HeroRally) ·
## 안 밀림(HurtPoiseData) · 고구려 전장 똑똑함(StageSmartsData). 숫자는 데이터에서 읽는다.

const GW := "res://data/heroes/gwanggaeto.tres"
const SMARTS := "res://data/stages/smarts/goguryeo.tres"
const DT := 1.0 / 60.0

var _gw: HeroData


func before_test() -> void:
	_gw = load(GW) as HeroData
	GameTime.reset_all()
	StageSmarts.current = null


func after_test() -> void:
	GameTime.reset_all()
	StageSmarts.current = null


func _rally() -> RallyData:
	return _gw.rally


func _player(h: HeroData = null) -> Player:
	var p: Player = auto_free(Player.new())
	var hp := Health.new()
	hp.name = "Health"
	p.add_child(hp)
	var v := Node2D.new()
	v.name = "PlayerView"
	p.add_child(v)
	p.hero = h
	add_child(p)
	p.set_physics_process(false)
	if h:
		p.health.max = h.max_hp
		p.health.current = h.max_hp
	return p


## 묶음 값: 충전 되돌림만, 체력·가 버티기·정복자·기절은 그대로.
func test_hero_data_bundle() -> void:
	assert_float(_gw.dash_recharge_time).is_equal_approx(1.1, 0.0001)
	assert_int(_gw.max_dash_charges).is_equal(2)
	assert_int(_gw.max_hp).is_equal(110)
	assert_float(_gw.swing_guard.damage_taken_mult).is_equal_approx(0.85, 0.0001)
	assert_float((_gw.kit.counter as SkillDef).get(&"radius")).is_equal_approx(250.0, 0.0001)
	assert_object(_gw.rally).is_not_null()
	assert_object(_gw.hurt_poise).is_not_null()
	for other in ["yi_sun_sin", "sejong", "shin_saimdang"]:
		var h := load("res://data/heroes/%s.tres" % other) as HeroData
		assert_object(h.rally).is_null()
		assert_object(h.hurt_poise).is_null()


## 맞은 피해의 ratio가 남고, 비어 있는 체력보다 많이 남지 않는다. 원인 건너뛰기.
func test_rally_pool_from_hurt() -> void:
	var d := _rally()
	var r := HeroRally.new()
	r.on_hurt(d, 20, 50)
	assert_float(r.pool).is_equal_approx(20 * d.ratio, 0.0001)
	assert_float(r.left).is_equal_approx(d.window, 0.0001)
	r.on_hurt(d, 200, 30)
	assert_float(r.pool).is_equal_approx(30.0, 0.0001)
	var skip := d.duplicate() as RallyData
	skip.skip_causes = [&"big"]
	var r2 := HeroRally.new()
	r2.on_hurt(skip, 20, 50, &"big")
	assert_bool(r2.active()).is_false()


## 때리면 준 피해 × per_hit만큼 (우두머리는 × boss_mult) 정수로 돌려주고, 끝수는 다음 때림에.
func test_rally_gain_on_dealt() -> void:
	var d := _rally()
	var r := HeroRally.new()
	r.on_hurt(d, 40, 100)
	var want := 21.0 * d.per_hit
	var got := r.on_dealt(d, 21)
	assert_int(got).is_equal(floori(want))
	assert_float(r.pool).is_equal_approx(40 * d.ratio - want, 0.0001)
	var before := r.pool
	var boss_got := r.on_dealt(d, 10, true)
	assert_float(before - r.pool).is_equal_approx(10.0 * d.per_hit * d.boss_mult, 0.0001)
	var total := got + boss_got
	for i in 20:
		total += r.on_dealt(d, 21)
	assert_int(total).is_between(int(40 * d.ratio) - 2, int(40 * d.ratio))  # 남은 몫보다 많이 돌려주지 않는다
	assert_bool(r.active()).is_false()


## window가 지나면 못 되찾고, fade 동안 사라진다. 데이터가 꺼지면 바로 비운다.
func test_rally_window_and_fade() -> void:
	var d := _rally()
	var r := HeroRally.new()
	r.on_hurt(d, 20, 50)
	var t := 0.0
	while t < d.window + DT:
		r.tick(d, DT)
		t += DT
	assert_int(r.on_dealt(d, 100)).is_equal(0)
	assert_bool(r.active()).is_true()
	t = 0.0
	while t < d.fade + 0.1:
		r.tick(d, DT)
		t += DT
	assert_bool(r.active()).is_false()
	r.on_hurt(d, 20, 50)
	r.tick(null, DT)
	assert_bool(r.active()).is_false()


## 실제 맞음 길: PlayerHurt.take가 몫을 남기고, 영웅을 노리던 적이 맞으면 체력이 돌아온다. 되찾기 없는 영웅은 그대로.
func test_rally_through_hurt_and_enemy_damage() -> void:
	var p := _player(_gw)
	PlayerHurt.take(p, 30, &"attack")
	assert_int(p.health.current).is_equal(_gw.max_hp - 30)
	assert_float(p.rally.pool).is_equal_approx(30 * _rally().ratio, 0.0001)
	var e: Enemy = auto_free(Enemy.new())
	e.target = p
	HeroRally.on_enemy_damaged(e, 40)  # 영웅이 준 피해가 아님 (함정·적끼리): 그대로
	assert_int(p.health.current).is_equal(_gw.max_hp - 30)
	HeroRally.from = p
	HeroRally.on_enemy_damaged(e, 20)  # 20 × per_hit가 남은 몫(30 × ratio)보다 작게
	HeroRally.from = null
	assert_float(20 * _rally().per_hit).is_less_equal(30 * _rally().ratio)
	assert_int(p.health.current).is_equal(_gw.max_hp - 30 + floori(20 * _rally().per_hit))
	var plain := _player(load("res://data/heroes/yi_sun_sin.tres") as HeroData)
	PlayerHurt.take(plain, 30, &"attack")
	assert_bool(plain.rally.active()).is_false()


## 안 밀림: 맞는 순간 밀림 0, 움찔 곱 = flinch_mult. 다른 영웅은 그대로 밀린다.
func test_poise_no_push() -> void:
	var p := _player(_gw)
	var s: Node2D = auto_free(Node2D.new())
	add_child(s)
	s.global_position = p.global_position + Vector2(-50, 0)
	assert_bool(p.hurt_beat.fire(p, s, 1000)).is_true()
	assert_float(p.hurt_beat.flinch_k).is_equal_approx(_gw.hurt_poise.flinch_mult, 0.0001)
	assert_float(absf(p.compute_velocity(DT).x)).is_less(0.001)
	GameTime.reset_all()
	var q := _player(load("res://data/heroes/yi_sun_sin.tres") as HeroData)
	q.global_position = Vector2(300, 0)
	s.global_position = q.global_position + Vector2(-50, 0)
	q.hurt_beat.fire(q, s, 1000)
	assert_float(q.hurt_beat.flinch_k).is_equal(1.0)
	assert_float(q.compute_velocity(DT).x).is_greater(0.0)


## 전장 똑똑함: 만주·요동만 값이 있고, 공통 EnemyAIData 파일은 그대로 3. 없으면 공통 값.
func test_stage_smarts_data() -> void:
	var s := load(SMARTS) as StageSmartsData
	for id in ["manchuria_395", "yodong_402"]:
		assert_object((load("res://data/stages/%s.tres" % id) as StageTheme).smarts).is_same(s)
	var common := Enemy.AI.max_melee_tokens
	assert_int(s.melee_tokens).is_equal(common + 1)  # 공통보다 하나 더 (둘러싸기)
	assert_int(StageSmarts.melee_tokens(common)).is_equal(common)
	assert_float(StageSmarts.ranged_keep_add()).is_equal(0.0)
	StageSmarts.current = s
	assert_int(StageSmarts.melee_tokens(common)).is_equal(common + 1)
	assert_float(StageSmarts.ranged_keep_add()).is_equal_approx(60.0, 0.0001)
	assert_int(s.hunt_from).is_equal(0)  # 보통부터 (사용자 G 묶음 '만주 적 똑똑하게', 12-13)
	for id in ["hansan_1592", "gyeongbokgung_1433", "chochungdo", "silla_relief_400"]:
		var path := "res://data/stages/%s.tres" % id
		if ResourceLoader.exists(path):
			assert_object((load(path) as StageTheme).smarts).is_null()


## 궁수 자리 거리: 활 진형이 쏘는 거리(trigger_range) 안에서만 물러선다.
func test_ranged_keep_inside_shoot_range() -> void:
	var s := load(SMARTS) as StageSmartsData
	for f in ["archer", "khitan_bow_captain", "yodong_bowman"]:
		var d := load("res://data/enemies/%s.tres" % f) as EnemyData
		if d.preferred_range > 0.0 and d.attack:
			assert_float(d.preferred_range + s.ranged_keep_add + 40.0).is_less_equal(d.attack.trigger_range)


## 내닫기 끝 무적: 사용자 12-14 '내닫기 후 무적은 다 없애주고' → 네 영웅 0초, 스위치 기본 끔. 장치(is_invulnerable)는 남아 있다.
func test_dash_after_invuln() -> void:
	var da := DashAfterInvulnData.get_default()
	assert_bool(da.enabled).is_false()
	for id in ["yi_sun_sin", "sejong", "shin_saimdang", "gwanggaeto"]:
		var h := load("res://data/heroes/%s.tres" % id) as HeroData
		assert_float(h.dash_after_invuln).is_equal(0.0)
		assert_float(DashAfterInvulnData.seconds(h)).is_equal(0.0)
		da.enabled = true
		assert_float(DashAfterInvulnData.seconds(h)).is_equal(0.0)  # 스위치를 켜도 0초
		da.enabled = false
	var c := da.rim_color
	assert_bool(c.r > 0.6 and c.g > 0.4).is_false()  # 금색 아님
	assert_bool(c.r > 0.6 and c.g < 0.3).is_false()  # 빨강 아님
	var p := _player(_gw)
	assert_bool(p.is_invulnerable()).is_false()
	p.dash_after_total = 0.25
	p.dash_after_left = 0.25
	assert_bool(p.is_invulnerable()).is_true()
	var t := 0.0
	while t < 0.26:
		p.compute_velocity(DT)
		t += DT
	assert_bool(p.is_invulnerable()).is_false()


## 전장 똑똑함이 실제로 듣는다: 동시 공격권이 공통+1, 되찾는 틈에 둘레 정예만 쉬는 시간이 줄고(hunt_from 아래 난이도·잡몹은 그대로).
## 데이터는 보통(0)부터라 그 아래가 없으니, 난이도 문턱은 hunt_from=1 사본으로 잰다.
func test_stage_smarts_behaviour() -> void:
	var s := load(SMARTS) as StageSmartsData
	StageSmarts.current = s
	AttackTokens.clear()
	var got := 0
	for i in s.melee_tokens + 2:
		var b := EnemyBrain.new(Enemy.AI, null, 9000 + i, true)
		b.ready_in = 0.0
		b.steer(Vector2.RIGHT, 100.0)
		if AttackTokens.has(9000 + i):
			got += 1
	AttackTokens.clear()
	assert_int(got).is_equal(s.melee_tokens)
	var gate := s.duplicate() as StageSmartsData
	gate.hunt_from = 1
	StageSmarts.current = gate
	var p := _player(_gw)
	var scene := preload("res://scenes/enemy.tscn")
	var made: Array[Enemy] = []
	for f in ["elite_warrior_captain", "elite_warrior_captain", "chaser"]:  # 정예 둘(문턱·문턱 아래) + 잡몹 (elite_warrior는 중간 우두머리라 안 노림)
		var e: Enemy = scene.instantiate()
		e.data = load("res://data/enemies/%s.tres" % f) as EnemyData
		e.target = p
		add_child(auto_free(e))
		e.global_position = p.global_position + Vector2(150, 0)
		made.append(e)
	made[0].difficulty_mode = gate.hunt_from
	made[1].difficulty_mode = gate.hunt_from - 1
	made[2].difficulty_mode = gate.hunt_from
	for e in made:
		if e.attack:
			e.attack.interrupt(5.0, 0.0)
	for e in made:
		if e.attack:
			assert_float(e.attack.cooldown_left()).is_greater(s.hunt_wait)  # 맞기 전: 모두 오래 쉼
	PlayerHurt.take(p, 20, &"attack")
	assert_float(made[0].attack.cooldown_left()).is_less_equal(s.hunt_wait + 0.001)  # 문턱 정예만 당겨짐
	assert_float(made[1].attack.cooldown_left()).is_greater(s.hunt_wait)
	if made[2].attack:
		assert_float(made[2].attack.cooldown_left()).is_greater(s.hunt_wait)


## 내닫기 끝 무적 테두리: 먹빛 (스쳐 피함 금테와 다름), 새 내닫기가 앞 끝 무적을 지운다.
## 12-14부터 영웅 값 0: 내닫기가 끝나면 끝 무적·먹빛 테두리 없이 바로 맞는다.
func test_dash_after_rim_and_restart() -> void:
	var p := _player(_gw)
	var rim: EvadeRim = auto_free(EvadeRim.new(p, null))
	p.dash_after_total = 0.25
	p.dash_after_left = 0.25
	var k := rim.strength()
	assert_float(k).is_greater(0.0)
	assert_that(rim.rim_color(k)).is_equal(DashAfterInvulnData.get_default().rim_color)
	p.dash.charges = p.max_dash_charges
	PlayerDash.request(p, Vector2.RIGHT)
	assert_float(p.dash_after_left).is_equal(0.0)
	assert_bool(p.is_invulnerable()).is_true()  # 내닫는 동안
	var t := 0.0
	while p.is_dashing() and t < 1.0:
		p.compute_velocity(DT)
		t += DT
	assert_bool(p.is_dashing()).is_false()
	assert_float(p.dash_after_left).is_equal(0.0)  # 내닫기 끝 무적 없음 (12-14)
	assert_float(rim._after_k()).is_equal(0.0)  # 먹빛 테두리 없음
	assert_float(rim.strength()).is_equal(0.0)
	var hp := p.health.current
	p.apply_hit(10)
	assert_int(p.health.current).is_less(hp)  # 끝나자마자 맞는다
	p.dash.charges = 0
	var left := p.dash_after_left
	PlayerDash.request(p, Vector2.LEFT)  # 충전 없음: 새 내닫기 실패 → 끝 무적 그대로
	assert_float(p.dash_after_left).is_equal(left)
