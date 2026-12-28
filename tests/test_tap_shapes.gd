extends GdUnitTestSuite
## 1번 4타 모양 (사용자 2026-12-08 '응 그러자'): 순신 해룡참 = 앞으로 펴지는 부채 파도 + 내딛어 베기 (뒤는 못 맞힘),
## 광개토 뇌진격 = 뛰어올라 내리찍고 착지한 자리에서 앞으로 땅이 갈라짐 (12-09, 원은 3번만). 순신은 스위치로 끄면 예전 원. 숫자는 데이터에서 읽는다.

const YI := preload("res://data/heroes/yi_sun_sin.tres")
const GW := preload("res://data/heroes/gwanggaeto.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const HEAVY := preload("res://data/enemies/heavy.tres")
## 12-09 앞 금 가르기 부채 (12-14 18.9 되돌림 뒤에는 시험 스위치 '광개토 1번·3타' 끔 차례에만 쓰임).
const GW_FAN := preload("res://data/heroes/fan/gwanggaeto_quake_fan.tres")

var player: Player
var view: PlayerView
var enemies: Array = []
var ctx: SkillContext


func before_test() -> void:
	GameTime.reset()
	enemies = []
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = YI
	add_child(player)
	player.global_position = Vector2(400, 300)
	player.facing = Vector2.RIGHT
	view = PlayerView.new()
	view.name = "PlayerView"
	view.player = player
	player.add_child(view)
	view.set_physics_process(false)
	ctx = SkillContext.new()
	ctx.player = player
	ctx.world = self
	ctx.projectile_scene = PROJECTILE_SCENE
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return enemies


func after_test() -> void:
	GameTime.reset()
	for c in get_children():
		if c is FanWaveFx or c is InkDragonFx or c is DamageZone:
			remove_child(c)
			c.free()


func _enemy(off: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = HEAVY
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = player.global_position + off
	enemies.append(e)
	return e


func _lost(e: Enemy) -> int:
	return e.health.max - e.health.current


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run(run: SkillRun, sec: float) -> void:
	var t := 0.0
	while t < sec and not run.finished:
		await get_tree().physics_frame
		run.tick(1.0 / Engine.physics_ticks_per_second)
		t += 1.0 / Engine.physics_ticks_per_second


func test_yi_fan_hits_front_and_sides_not_behind() -> void:
	var s := YI.kit.tap as HaeryongSkill
	assert_object(s.fan).is_not_null()
	var reach := s.fan_reach() * 0.9
	var front := _enemy(Vector2(reach * 0.5, 0))  # 가장 가까운 적 = 부채 쪽
	var side := _enemy(Vector2.from_angle(deg_to_rad(s.fan.deg * 0.5 - 10.0)) * reach)
	var back := _enemy(Vector2(-reach, 0))
	var run := s.cast(ctx, 0.0)
	await _run(run, s.fan.wave_time + 0.1)
	assert_int(_lost(front)).is_equal(s.damage)
	assert_int(_lost(side)).is_equal(s.damage)
	assert_int(_lost(back)).is_equal(0)  # 뒤쪽은 못 맞힌다 (원 → 부채의 값, 짝으로 띠 확인)


## 파도가 닿는 순서: 가까운 적이 먼저, 먼 적은 wave_time 안에 늦게.
func test_yi_fan_wave_reaches_near_first() -> void:
	var s := YI.kit.tap as HaeryongSkill
	var near := _enemy(Vector2(20, 0))
	var far := _enemy(Vector2(s.fan_reach() * 0.95, 0))
	var run := s.cast(ctx, 0.0)
	assert_int(_lost(near)).is_equal(s.damage)  # 몸 앞(near_share 안)은 누르는 순간
	assert_int(_lost(far)).is_equal(0)
	await _run(run, s.fan.wave_time + 0.05)
	assert_int(_lost(far)).is_equal(s.damage)


## 그림: 부채 파도 노드가 생겼다가 사라지고, 몸은 적 쪽으로 내딛는다 (평타 내딛기 곡선).
func test_yi_fan_draws_wave_and_lunges_toward_target() -> void:
	var s := YI.kit.tap as HaeryongSkill
	var foe: Enemy = _enemy(Vector2(0, 120))
	s.cast(ctx, 0.0)
	if s.dragon:  # 먹 용 (12-08): 부채 파도 마루 대신 용 하나
		var dr: Array = get_children().filter(func(c: Node) -> bool: return c is InkDragonFx)
		assert_int(dr.size()).is_equal(1)
		assert_int(get_children().filter(func(c: Node) -> bool: return c is FanWaveFx).size()).is_equal(0)
		var tooth := (dr[0] as InkDragonFx).tooth(0.0)  # 33: 과녁이 하나면 길을 돌려 이빨이 그 적에게 닿는다
		assert_float(tooth.distance_to((dr[0] as InkDragonFx).prey_at(foe))).is_less(foe.body_radius * foe.size_mult)
		(dr[0] as InkDragonFx)._process((dr[0] as InkDragonFx).life() + 0.01)
		assert_bool((dr[0] as InkDragonFx).is_queued_for_deletion()).is_true()
		assert_vector(view._lunge).is_equal_approx(Vector2.DOWN * s.body_motion.lunge_px, Vector2(0.01, 0.01))
		return
	var fx: Array = get_children().filter(func(c: Node) -> bool: return c is FanWaveFx)
	assert_int(fx.size()).is_equal(1)
	assert_vector((fx[0] as FanWaveFx).dir).is_equal_approx(Vector2.DOWN, Vector2(0.01, 0.01))
	assert_vector(view._lunge).is_equal_approx(Vector2.DOWN * s.body_motion.lunge_px, Vector2(0.01, 0.01))
	assert_str(view._oneshot).is_equal(String(s.body_motion.anims[0]))
	assert_vector(player.global_position).is_equal(Vector2(400, 300))  # 몸 그림만 내딛음
	(fx[0] as FanWaveFx)._process(s.fan.wave_time + s.fan.fade_time + 0.01)
	assert_bool((fx[0] as FanWaveFx).is_queued_for_deletion()).is_true()


## 12-18 사용자 '순신은 원형 스킬 쓰지 말자': 원 갈래는 지움 — 부채가 없으면 아무도 안 맞는다 (뒤 적 그대로).
func test_yi_fan_off_has_no_ring() -> void:
	var s := (YI.kit.tap as HaeryongSkill).duplicate() as HaeryongSkill
	s.fan = null
	var back := _enemy(Vector2(-s.radius * 0.5, 0))
	var run := s.cast(ctx, 0.0)
	assert_bool(run.finished).is_true()
	await _run(run, 0.3)
	assert_int(_lost(back)).is_equal(0)


## 광개토: 착지(leap_up초)까지 판정이 없고, 착지한 자리에서 충격파. 몸 그림은 떴다가 내려온다.
func test_gw_leap_strikes_on_landing() -> void:
	player.hero = GW
	var q := GW.kit.tap as QuakeSkill
	var m := q.body_motion
	assert_int(m.kind).is_equal(BodyMotionData.Kind.LEAP)
	assert_float(q.land_delay()).is_equal(m.leap_up)
	var e := _enemy(Vector2(q.radius * 0.5, 0))
	BodyMotion.on_cast(view, q)
	assert_float(BodyMotion.offset(view).y).is_equal(0.0)  # 뜬 몫은 따로 (그림자가 땅에 남게)
	if m.leap_rise_share > 0.0:  # 부드럽게 떠오름 (12-10): 오르는 몫이 지나면 거의 꼭대기
		await _frames(ceili(m.leap_up * m.leap_rise_share * Engine.physics_ticks_per_second) + 1)
		assert_float(view.position.y).is_less(-m.leap_px * 0.6)  # 한 틀 어긋남 허용
	else:
		assert_float(view.position.y).is_equal(-m.leap_px)
	var run := q.cast(ctx, 0.0)
	assert_bool(run.finished).is_false()
	assert_int(_lost(e)).is_equal(0)
	await _run(run, m.leap_up + 0.1)
	await _frames(ceili((q.beat_interval * q.beats + 0.1) * Engine.physics_ticks_per_second))  # 착지 뒤 쿵-쾅
	assert_int(_lost(e)).is_equal(q.damage)
	assert_float(view.position.y).is_equal(0.0)


## 구역 넘기로 그만두면 착지 전 충격파는 나가지 않는다.
func test_gw_leap_cancelled_before_landing_does_not_strike() -> void:
	player.hero = GW
	var q := GW.kit.tap as QuakeSkill
	var e := _enemy(Vector2(q.radius * 0.5, 0))
	var run := q.cast(ctx, 0.0)
	assert_bool(run.cancel()).is_true()
	await _run(run, 0.3)
	assert_int(_lost(e)).is_equal(0)


## 스위치 '광개토 4타 몸' 끔 = 예전처럼 누르는 순간.
func test_gw_without_leap_strikes_at_once() -> void:
	var q := (GW.kit.tap as QuakeSkill).duplicate() as QuakeSkill
	q.body_motion = null
	var e := _enemy(Vector2(q.radius * 0.5, 0))
	q.cast(ctx, 0.0)
	await _frames(3)  # 첫 쿵은 다음 물리 틱 (BeatHits)
	assert_int(_lost(e)).is_greater(0)


## 광개토 뇌진격 앞 금 가르기 (사용자 12-09 '1번·3번 둘 다 제자리 원' + '1번 너무 강력'): 겨눈 쪽 부채 (순신 해룡참보다 좁고 길게) —
## 뒤 적은 예전 원 안이어도 안 맞고, 앞 먼 적은 예전 원 밖이어도 맞는다. 그림은 앞으로 뻗는 금. 우두머리 기절은 줄였다.
## 12-14부터 기본은 18.9 원 (test_gw_quake_189_circle) — 부채는 시험 스위치 끔 차례라 장치만 본다.
func test_gw_quake_cracks_forward_only() -> void:
	player.hero = GW
	var q := (GW.kit.tap as QuakeSkill).duplicate() as QuakeSkill
	q.body_motion = null
	q.fan = GW_FAN
	assert_object(q.fan).is_not_null()
	assert_bool(q.fan.radial).is_true()
	assert_float(q.fan.deg).is_less((YI.kit.tap as HaeryongSkill).fan.deg)
	assert_float(q.reach()).is_greater(q.radius)
	assert_float(q.boss_stun_mult).is_less(1.0)
	var near := _enemy(Vector2(q.radius * 0.5, 0))  # 가장 가까운 적 = 겨눔 (SkillAim.cone_dir)
	var far := _enemy(Vector2(q.reach() * 0.9, 0))
	var back := _enemy(Vector2(-q.radius * 0.9, 0))
	q.cast(ctx, 0.0)
	await _frames(ceili((q.beat_interval * q.beats + 0.1) * Engine.physics_ticks_per_second))
	assert_int(_lost(near)).is_greater(0)
	assert_int(_lost(far)).is_greater(0)
	assert_int(_lost(back)).is_equal(0)


## 집 소환으로 다른 영웅 몸이 빌려 쓰면 몸 동작·착지 늦춤 없이 누르는 순간 (HomeSummonCast는 시전 동작을 건드리지 않는다).
func test_borrowed_by_another_hero_body_skips_motion() -> void:
	player.hero = YI
	var q := GW.kit.tap as QuakeSkill
	var e := _enemy(Vector2(q.radius * 0.5, 0))
	assert_bool(BodyMotion.owns(player, q)).is_false()
	assert_bool(q.cast(ctx, 0.0) is QuakeSkill.LandRun).is_false()
	await _frames(3)
	assert_int(_lost(e)).is_greater(0)
	BodyMotion.on_cast(view, q)
	assert_float(view.position.y).is_equal(0.0)


## 여진은 첫 내리찍기 쪽 그대로 (검토 12-09): 그사이 뒤에 가장 가까운 적이 생겨도 뒤로 갈라지지 않는다.
func test_gw_aftershock_keeps_first_direction() -> void:
	player.hero = GW
	var q := (GW.kit.tap as QuakeSkill).duplicate() as QuakeSkill
	q.body_motion = null
	q.fan = GW_FAN  # 부채일 때만 방향이 있다 (18.9 원은 뒤도 맞음)
	q.aftershock_delay = 0.1
	var back := _enemy(Vector2(-q.radius * 0.5, 0))
	var run := QuakeSkill.AftershockRun.new(q, ctx, player.global_position, Vector2.RIGHT)
	await _run(run, 0.8)
	assert_bool(run.finished).is_true()
	assert_int(_lost(back)).is_equal(0)


## 4타 넓힘 (사용자 12-13 '광개토 4타 스킬 범위랑 이펙트 좀 키워'): 부채 때 범위 ×1.3 (180 → 234), 금 굵기·흔들림도 같은 비율.
## 12-14 18.9 원으로 되돌리며 반경은 만주 짝 측정으로 180 (234는 12판 짝 +15.6, 180은 −0.8 — 띠 안). 흔들림 ×1.3은 남김.
## 234·부채는 예전 20.1 값 (스위치는 12-14 접음, 부채 자원은 시험이 꽂아 씀). 피해는 그대로 (성장 규칙: 범위·속도·수만).
func test_gw_quake_big_scales_range_and_fx_together() -> void:
	var q := GW.kit.tap as QuakeSkill
	assert_float(q.radius).is_equal(180.0)
	assert_float(q.shake_mult).is_equal_approx(1.3, 0.01)
	assert_float(GW_FAN.crest_size.y / 48.0).is_equal_approx(1.3, 0.02)
	assert_int(q.damage).is_equal(33)


## 18.9 손맛 (사용자 12-14 '스킬 범위 바꾸면서 쓰는 맛이 확 떨어졌다', 메인): 1번은 다시 제자리 원 — 뒤 적도 맞고, 일반 적 기절 0.5,
## 대장 기절 배율은 그대로 (boss_stun_mult). 그림은 20.0 금 가르기의 색·붓을 원으로 편 것 (사용자 12-14 아침 '이미지는 지금 게 맘에 든다'):
## ring_crack = 부채 금과 같은 그림·색, 360°, 금 끝 = 판정 원 (radius + ring_edge_px), 착지 입자는 20.0 부채 입자를 사방으로.
func test_gw_quake_189_circle() -> void:
	player.hero = GW
	var q := (GW.kit.tap as QuakeSkill).duplicate() as QuakeSkill
	q.body_motion = null
	assert_object(q.fan).is_null()
	assert_float(q.stun_time).is_equal_approx(0.5, 0.001)
	assert_float(q.boss_stun_mult).is_equal_approx(0.4, 0.001)
	# 사용자 20.13 '가' (12-18): 지진 — 금 불똥·고리·여러 장 대신 흙 부스러기 착지 + 가운데 쾅·사방 갈라짐 (QuakeEarthFx)
	assert_str(q.vfx_impact.resource_path).is_equal("res://data/vfx/skill/gw_earth/quake_earth_impact.tres")
	assert_object(q.ring_crack).is_null()
	assert_object(q.flip_cue).is_null()
	assert_object(q.earth).is_not_null()
	assert_float(q.reach()).is_equal(q.radius)
	var back := _enemy(Vector2(-q.radius * 0.9, 0))
	var side := _enemy(Vector2(0, q.radius * 0.9))
	var out := _enemy(Vector2(q.radius * 1.3, 0))
	var was: Array = get_children().filter(func(c: Node) -> bool: return c is QuakeEarthFx)  # 앞 시험이 남긴 것 (수명 ~1초)
	q.cast(ctx, 0.0)
	var fx: Array = get_children().filter(func(c: Node) -> bool: return c is QuakeEarthFx and not c in was)
	assert_int(fx.size()).is_equal(1)  # 지진 그림 하나, 갈라짐 기준 = 판정 원 끝 + 적 몸
	assert_float((fx[0] as QuakeEarthFx).reach).is_equal_approx(q.radius + q.ring_edge_px, 0.01)
	await _frames(ceili((q.beat_interval * q.beats + 0.1) * Engine.physics_ticks_per_second))
	assert_int(_lost(back)).is_greater(0)
	assert_int(_lost(side)).is_greater(0)
	assert_int(_lost(out)).is_equal(0)


## 게임 그대로 뛰어 내리찍어도 '여진' 큰 변형이 정말 한 번 더 친다 (12-24: LandRun이 여진 시계를 늘 0초씩 돌려 한 번도 안 왔다).
func test_aftershock_comes_after_the_leap() -> void:
	var q := (load("res://data/heroes/gwanggaeto.tres") as HeroData).kit.tap.duplicate() as QuakeSkill
	q.aftershock_delay = 0.5
	var run := QuakeSkill.LandRun.new(q, ctx)
	run.after = QuakeSkill.AftershockRun.new(q, ctx, Vector2.ZERO, Vector2.RIGHT)
	for i in 20:
		run.tick(1.0 / 60.0)
	assert_bool(run.finished).is_false()
	for i in 44:  # 0.5초에 솟기 시작해 0.5초 동안 끝까지
		run.tick(1.0 / 60.0)
	assert_bool(run.finished).is_true()
