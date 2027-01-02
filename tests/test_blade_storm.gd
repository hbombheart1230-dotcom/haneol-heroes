extends GdUnitTestSuite
## 순신 해일검기 '칼바람' (사용자 12-08 승인): 제자리 연속 베기 + 마지막 큰 두 칼·화면 안 해일.
## 적 하나당 총 피해 = 예전 물결 셈 (charge_scaling.damage_at), 잔 칼 동안 묶고 넉백 없음, 마지막에 크게 날림,
## 칼질 동안 무적·제자리, 갈래 변형(세 갈래·물길·큰 해일 패)과 원정 도움(예전 물결)이 그대로 이어진다.

const HERO := preload("res://data/heroes/yi_sun_sin.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const HEAVY := preload("res://data/enemies/heavy.tres")
const DT := 1.0 / 60.0

var player: Player
var enemies: Array = []
var ctx: SkillContext


func before_test() -> void:
	enemies = []
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2.ZERO
	player.facing = Vector2.UP
	ctx = SkillContext.new()
	ctx.player = player
	ctx.world = self
	ctx.projectile_scene = PROJECTILE_SCENE
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return enemies


func after_test() -> void:
	for c in get_children():
		if c is YiWaterPath or c is Projectile:
			remove_child(c)
			c.free()


func _enemy_at(pos: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = HEAVY
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = pos
	e.health.max = 99999
	e.health.current = 99999
	enemies.append(e)
	return e


func _storm() -> BladeStormSkill:
	var s: BladeStormSkill = (HERO.kit.charge as BladeStormSkill).duplicate()
	s.look = null  # 그림 없이 판정만
	return s


## 영웅 아래 TickDelay를 seconds초 굴린다 (물리 틱).
func _run(seconds: float) -> void:
	for i in ceili(seconds / DT):
		for n in player.get_children():
			if n is TickDelay:
				(n as TickDelay).tick(DT)


func _taken(e: Enemy) -> int:
	return e.health.max - e.health.current


func test_hero_charge_is_the_blade_storm() -> void:
	var s := HERO.kit.charge as BladeStormSkill
	assert_object(s).is_not_null()
	assert_str(String(s.id)).is_equal("haeil")  # 젖음 짝·패가 id로 찾는다
	assert_object(s.look).is_not_null()
	assert_float(s.radius).is_equal(330.0)
	assert_float(s.cone_deg).is_equal(100.0)  # 0장부터 앞으로 길게 (12-27)
	assert_int(s.cut_count(0.0)).is_equal(10)  # 환영검기 (01-02): 8~18칼 → 10~22칼, 1.1초 → 1초
	assert_int(s.cut_count(1.0)).is_equal(22)
	assert_float(s.cut_total(0.0)).is_equal_approx(0.545, 0.001)
	assert_float(s.cut_total(1.0)).is_equal_approx(1.0, 0.001)


## 적 하나당 총 피해 = 예전 물결 한 줄기 셈 (바로 놓음·반·가득), 부채 밖·반경 밖은 안 맞음.
func test_total_damage_matches_the_old_wave() -> void:
	for c in [0.0, 0.5, 1.0]:
		before_test()
		var s := _storm()
		var front := _enemy_at(Vector2(0, -150))
		var behind := _enemy_at(Vector2(0, 150))  # 220° 부채 밖 (등 뒤)
		var far := _enemy_at(Vector2(0, -420))
		s.cast(ctx, c)
		_run(s.cut_total(c) + 0.2)
		assert_int(_taken(front)).override_failure_message("c=%s" % c).is_equal(s.charge_scaling.damage_at(s.min_damage, s.max_damage, c))
		assert_int(_taken(behind)).is_equal(0)
		assert_int(_taken(far)).is_equal(0)


## 잔 칼 동안 묶이고 밀리지 않다가, 마지막 큰 칼에서 크게 날아간다.
func test_held_then_flung_on_the_last_cut() -> void:
	var s := _storm()
	var e := _enemy_at(Vector2(30, -140))
	s.cast(ctx, 1.0)
	_run(s.cut_total(1.0) * 0.5)
	assert_bool(e.is_stunned()).is_true()
	assert_float(e.knockback.length()).is_less(1.0)
	_run(s.cut_total(1.0) * 0.5 + 0.05)
	assert_float(e.knockback.length()).is_greater(100.0)


## 칼질 동안 무적·제자리 (마지막 칼 뒤 invuln_tail까지).
func test_invulnerable_and_standing_while_cutting() -> void:
	var s := _storm()
	s.cast(ctx, 1.0)
	assert_bool(player.is_invulnerable()).is_true()
	assert_float(player.skill_invuln_left()).is_equal_approx(s.cut_total(1.0) + s.invuln_tail, 0.001)
	assert_float(player.stand_left).is_equal_approx(s.cut_total(1.0) + s.invuln_tail, 0.001)


## 세 갈래 (side_cuts, 30): 옆 칼질이 앞쪽 양옆의 적을 더 벤다. 뒤의 적은 안 맞는다.
func test_side_cuts_hit_the_front_flanks_only() -> void:
	var s := _storm()
	var flank := _enemy_at(Vector2.UP.rotated(deg_to_rad(50.0)) * 150.0)
	var back := _enemy_at(Vector2.DOWN * 150.0)
	enemies = [flank, back]
	s.cast(ctx, 1.0)
	_run(s.cut_total(1.0) + 0.05)
	var plain := flank.health.max - flank.health.current
	flank.health.current = flank.health.max
	s.side_cuts = 4
	s.cast(ctx, 1.0)
	_run(s.cut_total(1.0) + 0.05)
	assert_int(flank.health.max - flank.health.current).is_greater(plain)
	assert_int(back.health.max - back.health.current).is_equal(0)


## 완성의 먼저 스치는 획 (31): 겨눈 대장 자리를 지나가니 막타보다 먼저 한 번 더 벤다. 한 적이 받는 합은 완성 전과 같고, 획 밖의 적은 막타를 온전히 맞는다.
func test_finish_small_stroke_hits_ahead_and_keeps_the_sum() -> void:
	var s := _storm()
	s.grand = true
	s.look = (HERO.kit.charge as BladeStormSkill).look.duplicate()
	s.look.burst = null  # 번지는 바람은 초승달이 먼 적에 닿는 때가 달라 환영검기에서는 잔 칼 몫이 다르다: 막타에서 빼는 셈만 본다
	# 획의 크기·각·몫이 여기 있다
	assert_object(s.look.crescent).is_not_null()
	var l := s.look.crescent
	var near := _enemy_at(Vector2(0, -120))
	var far := _enemy_at(Vector2(0, -s.radius * 0.95))
	enemies = [near, far]
	s.cast(ctx, 1.0)
	_run(s.cut_total(1.0) + 0.05)
	var sum := [_taken(near), _taken(far)]
	near.health.current = near.health.max
	far.health.current = far.health.max
	s.side_cuts = 4
	s.cast(ctx, 1.0)
	_run(YiFinalWave.hit_total(s, s.cut_total(1.0)) - l.pre_lead - 0.02)
	var before := [_taken(near), _taken(far)]
	_run(0.05)
	var part := roundi(_last_of(s) * l.pre_share)
	assert_int(part).is_greater(1)
	assert_int(_taken(near) - before[0]).is_greater_equal(part)  # 가까운 적은 스치는 획의 몫을 받는다 (12-27: 먼 적은 줄이 닿는 때부터 맞아 잔 칼 몫이 달라진다)
	_run(l.pre_lead + 0.1)
	assert_int(_taken(near)).is_equal(sum[0])  # 정면 적: 옆 칼은 안 닿고, 합은 그대로
	assert_int(_taken(far)).is_equal(sum[1])


## 다 모은 막타의 몫 (BladeStormSkill.cast와 같은 셈).
func _last_of(s: BladeStormSkill) -> int:
	var dmg := s.charge_scaling.damage_at(s.min_damage, s.max_damage, 1.0)
	var n := s.cut_count(1.0) - s.extra_cuts
	return dmg - maxi(roundi(dmg * (1.0 - s.final_share) / float(n - 1)), 1) * (n - 1)


## 스치는 획 때 피해가 안 들어가는 적(무적·막힘)에게는 막타에서 빼지 않는다.
func test_finish_small_stroke_takes_nothing_off_when_it_did_not_land() -> void:
	var s := _storm()
	s.grand = true
	s.look = (HERO.kit.charge as BladeStormSkill).look
	s.side_cuts = 4
	var e := _enemy_at(Vector2(0, -120))
	s.cast(ctx, 1.0)
	_run(YiFinalWave.hit_total(s, s.cut_total(1.0)) - s.look.crescent.pre_lead - 0.02)
	var keep := e.health.modifiers.duplicate()
	for k in [HealthActionType.Enum.NONE, HealthActionType.Enum.KINETIC]:
		e.health.modifiers[k] = HealthModifier.new(0, 0.0)
	_run(0.05)
	e.health.modifiers = keep
	_run(s.look.crescent.pre_lead - 0.03 - 0.05)
	var before := _taken(e)
	_run(0.1)
	assert_int(_taken(e) - before).is_greater_equal(_last_of(s))


## 대장의 무력화 게이지: 스치는 획으로 나뉘어도 깎는 합은 완성 전과 같다 (획이 가벼운 타면 줄어든다).
func test_finish_small_stroke_keeps_the_boss_break_sum() -> void:
	var s := _storm()
	s.grand = true
	s.look = (HERO.kit.charge as BladeStormSkill).look
	var gauge: Array[float] = []
	for cuts: int in [0, 4]:
		s.side_cuts = cuts
		var b: Enemy = ENEMY_SCENE.instantiate()
		b.data = UnframedBoss.of(preload("res://data/enemies/waegun_commander.tres"))
		add_child(auto_free(b))
		b.set_physics_process(false)
		b.global_position = Vector2(0, -120)
		b.health.max = 99999
		b.health.current = 99999
		b.phase_invuln = 0.0
		b.poise.gauge_max = 99999.0  # 다 깎여 잘리지 않게
		assert_bool(BossBreak.applies(b)).is_true()
		enemies = [b]
		s.cast(ctx, 1.0)
		_run(s.cut_total(1.0) + 0.1)
		gauge.append(b.poise.gauge)
	assert_float(gauge[0]).is_greater(0.0)
	assert_float(gauge[1]).is_equal_approx(gauge[0], 0.01)


## 물길 갈래 변형: 끝 해일이 간 길에 물길 (패가 있을 때만).
func test_path_reward_leaves_a_path_along_the_finish_wave() -> void:
	var s := _storm()
	s.cast(ctx, 1.0)
	_run(s.cut_total(1.0) + 0.05)
	assert_int(get_children().filter(func(n: Node) -> bool: return n is YiWaterPath).size()).is_equal(0)
	after_test()
	s.path_time = 4.0
	s.cast(ctx, 1.0)
	_run(s.cut_total(1.0) + 0.05)
	var paths := get_children().filter(func(n: Node) -> bool: return n is YiWaterPath)
	assert_int(paths.size()).is_equal(1)
	var w: YiWaterPath = paths[0]
	assert_float(w.a.distance_to(Vector2.ZERO)).is_less(1.0)
	assert_float(w.b.y).is_less(-s.radius)  # 앞(위)으로


## 큰 해일 패 = 범위(radius), 성장 단계도 범위를 키운다 (hit_props "radius").
func test_card_and_growth_widen_the_reach() -> void:
	var big: UpgradeDef = null
	for u in HERO.upgrade_pool.upgrades:
		if u.id == &"haeil_big":
			big = u
	assert_object(big).is_not_null()
	assert_str(String(big.mods[0].property)).is_equal("radius")  # 30 두 줄 셈: 거리와 폭이 함께
	var s := HERO.kit.charge.duplicate() as BladeStormSkill
	s.vfx_level = SkillRows.pack(1, 3, 0)  # 넓게 석 장
	big = big.duplicate()
	for i in 3:
		s.radius = big.mods[0].apply_to(s.radius)
	var g := SkillGrowthData.get_default().scaled_def(s) as BladeStormSkill
	var zero := SkillGrowthData.get_default().scaled_def(HERO.kit.charge) as BladeStormSkill
	assert_float(g.radius).is_greater(zero.radius * 1.15)  # 330 → 400쯤


## 원정 도움으로 불려 온 순신도 칼바람 (제 모으기 기술 그대로, 12-24).
func test_home_summon_uses_blade_storm() -> void:
	var yi := load("res://data/heroes/yi_sun_sin.tres") as HeroData
	var r := HomeSummonRules.new()
	assert_bool(r.begin([yi], load("res://data/heroes/sejong.tres") as HeroData, &"hansan_1592")).is_true()
	assert_object(r.skill()).is_same(yi.kit.charge)
	assert_bool(r.skill() is BladeStormSkill).is_true()


## 묶기: 잡몹은 칼마다, 정예(CcResist)는 첫 칼에 한 번 칼질 내내, 우두머리는 안 묶음 (CC 저항·무력화 게이지를 칼 수만큼 쓰지 않게).
func test_hold_spends_cc_once_on_elites_and_none_on_bosses() -> void:
	var s := _storm()
	var elite := _enemy_at(Vector2(0, -140))
	elite.data = elite.data.duplicate()
	elite.data.is_elite = true
	var boss := _enemy_at(Vector2(60, -140))
	boss.data = boss.data.duplicate()
	boss.data.is_boss = true
	s.cast(ctx, 1.0)
	assert_bool(elite.is_stunned()).is_true()
	assert_float(elite._stun_left).is_greater(s.cut_total(1.0) * 0.5)
	assert_bool(boss.is_stunned()).is_false()
	_run(s.cut_total(1.0) * 0.5)
	assert_int(CcResist.of(elite).chain).is_less_equal(1)


## 구역 넘기 전 그만두기 (ZoneHop → SkillCaster.cancel_runs, Codex 19.0): 남은 칼·마지막 칼이 치지 않고 제자리 묶임도 풀린다.
## 그만두지 않으면 마지막 칼까지 쳐서 끝난다.
func test_cancel_stops_the_late_cuts() -> void:
	var s := _storm()
	var e := _enemy_at(Vector2(30, -140))
	var run := s.cast(ctx, 1.0)
	assert_bool(run.finished).is_false()
	assert_int(run.announce_hits).is_equal(1)
	var after_first := _taken(e)
	assert_bool(run.cancel()).is_true()
	assert_float(player.stand_left).is_equal(0.0)
	_run(s.cut_total(1.0) + 0.1)
	assert_int(_taken(e)).is_equal(after_first)
	assert_float(e.knockback.length()).is_less(1.0)
	assert_bool(run.tick(DT)).is_true()
	var run2 := s.cast(ctx, 1.0)
	_run(s.cut_total(1.0) + 0.1)
	assert_bool(run2.finished).is_true()
	assert_bool(run2.cancel()).is_false()
	assert_int(run2.hits).is_equal(s.cut_count(1.0) - 1)


## 칼질 도중 쓰러지면 진행이 끝나고 제자리 묶임도 풀린다 (Codex 19.0 둘째).
func test_death_releases_the_stand() -> void:
	var s := _storm()
	_enemy_at(Vector2(30, -140))
	var run := s.cast(ctx, 1.0)
	assert_float(player.stand_left).is_greater(0.0)
	player.health.current = 0
	assert_bool(run.tick(DT)).is_true()
	assert_float(player.stand_left).is_equal(0.0)


## 12-19 환영검무식: 잔 칼 간격이 점점 빨라지고 막타 앞 한 박 쉼, 첫 칼 0·막타 = 총 시간.
func test_cuts_speed_up_then_pause_before_the_final() -> void:
	var s := (HERO.kit.charge as BladeStormSkill).duplicate() as BladeStormSkill
	s.look = s.look.duplicate()
	s.look.burst = null  # 예전 박자 (환영검기 박자는 test_yi_storm_burst)
	var at := s.cut_times(18, 1.1)
	assert_int(at.size()).is_equal(18)
	assert_float(at[0]).is_equal(0.0)
	assert_float(at[17]).is_equal_approx(1.1, 0.0001)
	for i in range(2, 17):
		assert_float(at[i] - at[i - 1]).is_less_equal(at[i - 1] - at[i - 2] + 0.0001)  # 빨라짐
	assert_float(at[17] - at[16]).is_greater(at[16] - at[15])  # 막타 앞 쉼


## 고정 적 하나, 다 모음 18타: 첫 타는 누르는 순간, 맞은 횟수 18, 피해 합 = 예전 물결 셈.
func test_eighteen_cuts_on_a_fixed_enemy() -> void:
	var s := _storm()
	var e := _enemy_at(Vector2(0, -150))
	s.cast(ctx, 1.0)
	assert_int(_taken(e)).is_greater(0)  # 첫 명중 = 누르는 순간
	var hits := 1
	var last := _taken(e)
	for i in ceili((s.cut_total(1.0) + 0.2) / DT):
		_run(DT)
		if _taken(e) != last:
			hits += 1
			last = _taken(e)
	assert_int(hits).is_equal(18)
	assert_int(_taken(e)).is_equal(s.charge_scaling.damage_at(s.min_damage, s.max_damage, 1.0))


## 12-21 사용자 '칼바람 칼질 크기·범위·형태 + 몸짓 = 20.14', '막타는 해일 덩어리로 끝내지 말고 마무리 한 획':
## 20.14 정리판 칼줄(환영검무식 아님)·몸 번쩍 벰·잔상, 막타 = 일필휘지 한 획 (초승달·물보라 없음).
func test_storm_look_is_jeongri_2014_with_one_stroke_final() -> void:
	var s := HERO.kit.charge as BladeStormSkill
	assert_bool(s.look.flurry).is_false()
	assert_bool(s.look.final_stroke).is_true()
	assert_object(s.look.final_stroke_tex).is_not_null()
	assert_float(s.look.final_soot_k).is_equal(1.0)  # 먹 밑칠은 획과 같은 폭 (크기 그대로)
	assert_object(s.look.final_tex).is_null()
	assert_object(s.look.final_spray).is_null()
	assert_float(s.look.body_motion.blink_px).is_equal(70.0)
	assert_bool(s.look.body_motion.blink_ghost).is_true()


## 칼날 패 '칼바람 · 잔칼' (12-19 사용자 승인): 겹마다 베기 +3, 총 시간은 하나당 extra_cut_time 더 (잔 칼 간격 ≥ 약 25ms), 피해 합은 같은 셈.
func test_flurry_card_adds_cuts_and_keeps_gaps_readable() -> void:
	var s := _storm()
	s.extra_cuts = 9  # 3겹
	assert_int(s.cut_count(1.0)).is_equal(27)
	var at := s.cut_times(27, s.cut_total(1.0))
	for i in range(1, 26):
		assert_float(at[i] - at[i - 1]).is_greater_equal(0.025)
	var e := _enemy_at(Vector2(0, -150))
	s.cast(ctx, 1.0)
	_run(s.cut_total(1.0) + 0.2)
	# 왜 이 값이 맞나 (12-25): '잔칼'(extra_cuts) 카드는 한 번 더 베는 패다. 한 칼 피해(small)는 칼 수가 늘어도 그대로,
	# 큰 칼은 원래 몫 → 총 피해 = 기본 피해 + 잔칼 수 × 한 칼 피해. (예전 시험은 '총 피해 그대로'였고 그러면 패를 골라도 한 번 더 맞지 않았다)
	var dmg := s.charge_scaling.damage_at(s.min_damage, s.max_damage, 1.0)
	var small := maxi(roundi(dmg * (1.0 - s.final_share) / float(maxi(s.cut_count(1.0) - 1 - s.extra_cuts, 1))), 1)
	assert_int(_taken(e)).is_equal(dmg + small * s.extra_cuts)


## 12-28: 누르는 순간 알림은 언제나 (31처럼 부채 안·닿는 끝까지 서 있는 적 수, 아무도 없으면 0, -1 없음). 적이 몸 앞 130px 밖(240px)이면 1, 끝에 다시 안 알리고, 그려진 줄에 닿아 맞는다.
func test_announce_is_at_release_even_when_nobody_is_near() -> void:
	var s := (HERO.kit.charge as BladeStormSkill).duplicate() as BladeStormSkill  # 그림을 켠 채: 줄 판정
	var fx := FxLayer.new()
	add_child(auto_free(fx))
	ctx.fx = fx
	var e := _enemy_at(Vector2(0, -240))
	var run := s.cast(ctx, 1.0)
	assert_int(run.announce_hits).is_equal(1)
	_run(s.cut_total(1.0) + 0.3)
	assert_int(_taken(e)).is_greater(0)
	assert_int(run.hits).is_greater(0)
	assert_int(run.announce_hits).is_equal(1)  # 끝에 다시 안 알림


func test_announce_is_zero_when_nobody_is_there() -> void:
	var s := (HERO.kit.charge as BladeStormSkill).duplicate() as BladeStormSkill
	var fx := FxLayer.new()
	add_child(auto_free(fx))
	ctx.fx = fx
	var run := s.cast(ctx, 1.0)
	assert_int(run.announce_hits).is_equal(0)
