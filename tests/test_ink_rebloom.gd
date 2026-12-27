extends FormGroundRig
## 사임당 2번 발묵 '거듭 번짐' (메인 12-25 30, 옛 '먹 길게' 자리): 패 한 장마다 같은 길에 먹이 한 번 더 번져 한 번 더 친다. 숨은 피해 % 없이 눈에 보이는 횟수.
## 뒤쪽: 남은 먹은 구역을 넘기거나 영웅이 쓰러지면 새 적을 치지 않는다 (아스트라 12-27 3번). 화폭 변형·겹화폭·정음진 되울림도 여기서 본다.

const SJ := preload("res://data/heroes/sejong.tres")
const YI := preload("res://data/heroes/yi_sun_sin.tres")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const FATES := ["그대로", "구역", "쓰러짐"]
var spawner: EnemySpawner
var _fling := 0.0


## 진짜 ZoneHop이 도는 데 필요한 것만 있는 판.
class HopMain extends Node2D:
	var player: Player
	var spawner: EnemySpawner
	var run_config := RunConfig.new()
	var hud: Node = null
	var state := HopState.new()

	func is_choosing() -> bool:
		return false


class HopState extends RefCounted:
	func is_playing() -> bool:
		return true


## 센 타격에 졸병이 가끔 날아가는 것(EnemyFling)은 끈다: 물리를 꺼 둔 적은 비행이 끝나지 않아, 뒤에 서는 새 적마다 한 대씩 친다
## (게임에서는 0.74초면 끝난다). 주사위라 다른 시험과 묶어 돌릴 때만 걸렸다 (12-27).
func before_test() -> void:
	super()
	_fling = EnemyFlingData.get_default().chance
	EnemyFlingData.get_default().chance = 0.0


func after_test() -> void:
	super()
	EnemyFlingData.get_default().chance = _fling
	for c in get_children():
		if c is TickDelay:
			c.free()


func _ctx() -> SkillContext:
	player = Player.new()
	player.hero = SA.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(auto_free(player))
	player.facing = Vector2.RIGHT
	var c := SkillContext.new()
	c.player = player
	c.world = self
	c.projectile_scene = PROJECTILE_SCENE
	c.hit_stop_enabled = false
	c.enemy_source = func() -> Array: return []
	return c


func test_card_adds_one_more_bloom_per_stack_up_to_three() -> void:
	var b := RunBuild.new()
	b.hero = SA.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	var d := b.hero.kit.dash as InkBleedSkill
	var u: UpgradeDef = null
	for x in b.hero.upgrade_pool.upgrades:
		if x.id == &"ink_long":
			u = x
	assert_str(u.description).contains("한 번 더 번진다")
	assert_int(u.max_stacks).is_equal(3)
	assert_int(d.rebloom).is_equal(0)
	for n in range(1, 4):
		b.apply(u)
		assert_int(d.rebloom).is_equal(n)


func test_waves_are_scheduled_only_with_the_card() -> void:
	var c := _ctx()
	var ink: InkBleedSkill = player.hero.kit.dash
	assert_int(ink.rebloom_waves(c, Vector2.ZERO, Vector2(240, 0), 2)).is_equal(0)
	ink.rebloom = 3
	assert_int(ink.rebloom_waves(c, Vector2.ZERO, Vector2(240, 0), 2)).is_equal(3)
	assert_float(ink.rebloom_share).is_less(1.0)  # 처음보다 약하게 (눈에 보이는 몫)
	assert_float(ink.rebloom_fade).is_less(1.0)


func _wait(secs: float) -> void:
	for i in ceili(secs * 60.0):
		await get_tree().physics_frame


## 패를 붙인 발묵과 구역 번호가 있는 판.
func _ink(cards: Dictionary = {}) -> InkBleedSkill:
	var d := _build(SA, cards).hero.kit.dash as InkBleedSkill
	spawner = auto_free(EnemySpawner.new())
	enemies.clear()
	ctx.skill = d
	return d


## 그 일이 일어난 뒤 같은 자리에 새 적이 서고 secs초가 지난다. 반환: 새 적이 맞은 횟수.
func _then(fate: String, secs: float, at := Vector2(60, 10)) -> int:
	if fate == "구역":
		spawner.zone_gen += 1
	elif fate == "쓰러짐":
		player.health.current = 0
	var foe := _foe(at, SOLDIER)
	await _wait(secs)
	return int(foe.get_meta(&"n"))


func _check(fate: String, n: int, what: String) -> void:
	assert_bool(n > 0).override_failure_message("%s · %s: 새 적이 %d번 맞았다" % [what, fate, n]).is_equal(fate == "그대로")


func test_left_pools_do_not_strike_a_new_zone() -> void:
	for fate: String in FATES:
		var d := _ink()
		d.cast(ctx, 0.0)
		await _wait(0.3)
		_check(fate, await _then(fate, d.duration + 0.3), "웅덩이와 마무리")


func test_waiting_waves_do_not_come_to_a_new_zone() -> void:
	for fate: String in FATES:
		var d := _ink({&"ink_long": 3})
		assert_int(d.rebloom_waves(ctx, Vector2(-120, 0), Vector2(120, 0), 2)).is_equal(3)
		await _wait(0.1)
		_check(fate, await _then(fate, d.rebloom_delay * 3.0 + 0.4), "거듭 번짐")


func test_the_ink_butterfly_does_not_fly_in_a_new_zone() -> void:
	for late: bool in [false, true]:  # 뜨기 전에 넘거나, 나는 사이에 넘거나
		for fate: String in FATES:
			var d := _ink()
			var eff := player.hero.upgrade_pool.synergies.filter(func(s: SynergyDef) -> bool: return s.id == &"sa_pair_ink")[0].effect as SynergyInkButterfly
			if late:
				_foe(Vector2(90, 0), SOLDIER)
				assert_bool(eff.rise(ctx, PackedVector2Array([Vector2(-100, 0), Vector2(100, 0)]), Vector2.ZERO)).is_true()
			else:
				eff.on_cast(ctx, 0.0)
			await _wait(0.2)
			_check(fate, await _then(fate, 1.2 if late else d.duration + eff.delay + 1.2, Vector2(90, 0)), "나는 나비" if late else "뜰 나비")


func test_ink_forms_do_not_strike_a_new_zone() -> void:
	for burst: bool in [false, true]:
		for fate: String in FATES:
			var d := _ink()
			d.spatter_ratio = 0.0 if burst else 1.0
			d.burst_ratio = 1.0 if burst else 0.0
			if burst:
				_foe(Vector2(100, 0), SOLDIER)
			InkForms.cast(d, ctx, Vector2(-100, 0), Vector2(100, 0))
			await _wait(0.45 if burst else 0.1)
			_check(fate, await _then(fate, 1.2, Vector2(100, 0)), "터지는 먹" if burst else "흩뿌린 먹")


## 제 틱을 따로 도는 영역도 같은 규칙: 튀는 벼락의 그물, 해시계의 남는 그늘.
func test_zones_with_their_own_tick_end_too() -> void:
	for fate: String in FATES:
		_ink()
		var web := BoltWebZone.new()
		web.ctx = ctx
		web.damage = 5
		web.wait = 0.2
		web.first = _foe(Vector2.ZERO, SOLDIER)
		add_child(web)
		await _wait(0.05)
		_check(fate, await _then(fate, 1.2, Vector2(80, 0)), "튀는 벼락")
		_ink()
		var s := SJ.kit.counter.duplicate() as SundialSkill
		s.shade_time = 2.0
		var shade := SundialShade.lay(ctx, s, Vector2.ZERO, 1)
		await _then(fate, 0.05)
		assert_bool(is_instance_valid(shade)).override_failure_message("남는 그늘 · " + fate).is_equal(fate == "그대로")


## 화폭을 펼치고 넘어가면, 뒤늦게 끝난 화폭이 새 구역에 먹 자국을 남기지 않는다.
func test_a_canvas_leaves_no_mark_in_a_new_zone() -> void:
	for fate: String in FATES:
		_ink()
		var run := CanvasSkill.TrapRun.new(player.hero.kit.charge as CanvasSkill, ctx, [] as Array[Enemy], Vector2.ZERO, 90.0)
		run.mark_time = 0.5
		var n := await _then(fate, 0.05)
		assert_int(n).is_equal(0)
		run.tick(9.0)
		await _wait(0.7)
		_check(fate, int(enemies[-1].get_meta(&"n")), "화폭 먹 자국")


## 화폭 변형 (풀리기 전·풀리는 사이·조이기 전)과 겹화폭의 작은 화폭.
func test_canvas_forms_do_not_strike_a_new_zone() -> void:
	for what: String in ["풀릴 화폭", "풀리는 화폭", "조일 화폭", "겹화폭"]:
		for fate: String in FATES:
			_ink()
			var s := player.hero.kit.charge as CanvasSkill
			var at := Vector2(80, 0)
			ctx.skill = s
			if what == "겹화폭":
				s.twin = 1
				s._twin_after(ctx, 1.0, Vector2.ZERO, at)
			else:
				s.unroll_ratio = 0.0 if what == "조일 화폭" else 1.0
				s.clamp_ratio = 1.0 - s.unroll_ratio
				CanvasForms.after(s, ctx, Vector2.ZERO, 200.0)
			if what == "풀리는 화폭":
				at = Vector2(180, 0)
				await _wait(s.delay + s.curl_secs + 0.06)
			else:
				await _wait(0.1)
			_check(fate, await _then(fate, s.twin_gap + s.delay + s.curl_secs + 1.0, at), what)


func test_a_waiting_letter_does_not_echo_in_a_new_zone() -> void:
	for fate: String in FATES:
		_ink()
		var s := SJ.kit.tap.duplicate() as JeongeumSkill
		s.echo_hits = 1
		s.echo_frac = 0.5
		s.echo_max = 4
		ctx.skill = s
		var g := GlyphEcho.make(ctx, s)
		g.note(_foe(Vector2(80, 0), SOLDIER), "ㄱ")
		g.close()
		await _wait(0.1)
		_check(fate, await _then(fate, s.echo_wait + GlyphEcho.LIFE + 0.3, Vector2(80, 0)), "되울림")
		assert_bool(is_instance_valid(g)).override_failure_message("되울림이 안 지워짐 · " + fate).is_false()


## 손으로 번호를 올리지 않고 진짜로 건너뛴다 (한산): 난간 쪽으로 내닫고, 그 내닫기의 발묵과 거듭 번짐이 남은 채 다음 배로.
func test_a_real_hop_leaves_the_ink_behind() -> void:
	var d := _ink({&"ink_long": 3})
	var m: HopMain = auto_free(HopMain.new())
	add_child(m)
	player.reparent(m)
	spawner = EnemySpawner.new()
	spawner.enemy_scene = ENEMY_SCENE
	m.add_child(spawner)
	spawner.set_physics_process(false)
	spawner.target = player
	var st := load("res://data/stages/hansan_1592.tres") as StageTheme
	spawner.set_waves(st.waves)
	m.player = player
	m.spawner = spawner
	m.run_config.stage = st
	ctx.world = m
	var hop := ZoneHop.attach(m)
	hop._physics_process(0.0)  # 첫 구역을 입힌다
	hop.state = ZoneHop.State.AWAIT  # 구역의 물결을 다 깬 때
	var gen := spawner.zone_gen
	var rail := hop.plan.nearest_exit(hop.plan.zone().entry)
	var dir := hop.plan.zone().exit_dir.normalized() if rail == Vector2.INF else hop.plan.zone().entry.direction_to(rail)
	player.global_position = hop.plan.zone().entry if rail == Vector2.INF else rail - dir * 60.0
	var landed := [false]
	hop.hopped.connect(func(_i: int) -> void:
		landed[0] = true
		player.set_physics_process(false))
	player.request_dash(dir)
	for i in 60:
		player.compute_velocity(1.0 / 60.0)
		if not player.is_dashing():
			break
	d.cast(ctx, 0.0)
	var pools := m.get_children().filter(func(c: Node) -> bool: return c is DamageZone)
	assert_int(pools.size()).is_greater(0)
	var spots := pools.map(func(z: DamageZone) -> Vector2: return z.global_position)
	var secs := 0.0
	while spawner.zone_gen == gen and secs < 3.0:
		await get_tree().physics_frame
		secs += 1.0 / 60.0
	assert_int(spawner.zone_gen).is_equal(gen + 1)
	assert_int(hop.plan.current).is_equal(1)
	assert_float(secs).override_failure_message("먹이 다 마른 뒤에 넘었다 (%.2f초)" % secs).is_less(d.duration)
	for at: Vector2 in spots:  # 옛 먹 자리에 새 구역의 적이 선다
		_foe(at, SOLDIER)
	await _wait(d.duration + 1.0)
	assert_bool(landed[0]).is_true()
	for e: Enemy in enemies:
		assert_int(int(e.get_meta(&"n"))).is_equal(0)
	BossSim.reset_globals()
	GameTime.reset()


## 구역을 넘기 전에 그만둔 진행(유성·물길·화폭)은 남은 타도 발동 알림도 내지 않고, 멈칫 표도 닫는다 (아스트라 둘째 1·15번).
func test_cancelled_runs_do_not_come_back() -> void:
	CastFreeze.reset()
	var d := CastFreezeData.get_default()
	for what: String in ["유성", "물길", "화폭"]:
		_ink()
		var foe := _foe(Vector2.ZERO, SOLDIER)
		var run: SkillRun
		var from := GameTime.now_ms()
		if what == "유성":
			run = MeteorSkill.StarRun.new(SJ.kit.dash.duplicate() as MeteorSkill, ctx, Vector2.ZERO)
		elif what == "물길":
			run = PadoSkill.PadoRun.new(YI.kit.dash.duplicate() as PadoSkill, ctx, Vector2(-50, 0), Vector2(50, 0))
		else:
			run = CanvasSkill.TrapRun.new(player.hero.kit.charge as CanvasSkill, ctx, [foe] as Array[Enemy], Vector2.ZERO, 90.0)
		run.freeze_token = CastFreeze.open(from, d)
		var runs := SkillRuns.new()
		runs.add(0, run)
		runs.cancel()
		assert_bool(run.cancelled).override_failure_message(what + ": 안 그만뒀다").is_true()
		assert_bool(int(CastFreeze._open[run.freeze_token][0]) < from + int(d.window_s * 1000.0)).override_failure_message(what + ": 멈칫 표가 열린 채").is_true()
		var told := [0]
		for i in 240:
			runs.tick(1.0 / 60.0, func(_slot: int, _hits: int) -> void: told[0] += 1)
			run.tick(1.0 / 60.0)
		assert_int(told[0]).override_failure_message(what + ": 거짓 발동 알림").is_equal(0)
		assert_int(int(foe.get_meta(&"n"))).override_failure_message(what + ": 남은 타가 쳤다").is_equal(0)
		CastFreeze.reset()


## 장판 밖에서 따로 도는 것: 나눠 치는 긁기, 낙뢰의 여운, 화폭의 감김 (아스트라 둘째 4번).
func test_loose_strikes_end_with_the_zone() -> void:
	for fate: String in FATES:
		_ink()
		var beats := [0]
		var old := _foe(Vector2(300, 0), SOLDIER)
		var rake := WaveRake.standalone(ctx, Vector2.ZERO, 0.05)
		rake.schedule(old, 0.3, PackedInt32Array([5, 5]), PackedFloat32Array([0.0, 0.0]), Vector2.RIGHT)
		rake.schedule_fx(0.3, func() -> void: beats[0] += 1)
		await _wait(0.1)
		await _then(fate, 0.8)
		_check(fate, int(old.get_meta(&"n")), "나눠 치는 타")
		_check(fate, beats[0], "나눠 치는 박자")
		_ink()
		var bolt := GW.kit.charge.duplicate() as LightningSkill
		ctx.skill = bolt
		assert_int(bolt._linger(ctx, Vector2(60, 0), 0.2)).is_greater(0)
		await _wait(0.1)
		_check(fate, await _then(fate, 0.4 + bolt.linger_delay + bolt.linger_interval * bolt.linger_pulses), "낙뢰 여운")
		_ink()
		var s := player.hero.kit.charge as CanvasSkill
		ctx.skill = s
		var swirl := CanvasSwirl.start(ctx, s, Vector2.ZERO, 300.0, 3)
		await _wait(0.1)
		_check(fate, await _then(fate, s.delay + s.curl_secs + 0.5, Vector2(285, 0)), "화폭 감김")
		if is_instance_valid(swirl):
			swirl.free()


## 판을 다시 시작하면 무대가 통째로 사라진다: 남은 먹도 걸어 둔 번짐도 함께.
func test_nothing_is_left_after_a_restart() -> void:
	var d := _ink({&"ink_long": 3})
	var stage := Node2D.new()
	add_child(stage)
	player.reparent(stage)
	ctx.world = stage
	d.cast(ctx, 0.0)
	await _wait(0.2)
	assert_int(stage.get_children().filter(func(c: Node) -> bool: return c is DamageZone).size()).is_greater(0)
	stage.free()
	var foe := _foe(Vector2(60, 10), SOLDIER)
	await _wait(d.rebloom_delay * 3.0 + 0.4)
	assert_int(int(foe.get_meta(&"n"))).is_equal(0)
