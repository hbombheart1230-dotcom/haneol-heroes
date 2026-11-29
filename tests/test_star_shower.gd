extends GdUnitTestSuite
## 세종 4번 성좌진 · 별자리 유성우 (StarShower, 사용자 고른 안 A): 별마다 유성, 다 모으면 큰 별.
## 테스터 "다 모아도 효과가 아쉬움" — 다 모음이 반 모음보다 확실히 세야 한다 (예전엔 둘 다 24마리 중 3마리).

const HERO := "res://data/heroes/sejong.tres"
const SOLDIER := "res://data/enemies/waegun_soldier.tres"
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const DT := 1.0 / 60.0
## 유성우 전 성좌진 다 모음이 앞 무리 24마리 중 맞힌 수 (test_sejong_charge_report 기록, 2026-11-29).
const OLD_FULL_HITS := 3.0


func after_test() -> void:
	BossSim.reset_globals()


## 앞 무리 24마리에 한 번 쏜다 (test_sejong_charge_report와 같은 판). [맞은 적 수, 준 피해, 적 목록].
func _cast(c: float, s: int, shower := true) -> Array:
	BossSim.reset_globals()
	seed(s)
	var kept := {}
	for n in get_children():
		kept[n] = true
	var hero := ResourceLoader.load(HERO, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData
	(hero.kit.charge as ConstellationSkill).shower = shower
	var p := Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = hero
	add_child(p)
	p.set_physics_process(false)
	p.facing = Vector2.RIGHT
	var list: Array = []
	var d := (ResourceLoader.load(SOLDIER, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData).duplicate() as EnemyData
	d.max_hp = 100000
	for i in 24:
		var e: Enemy = ENEMY_SCENE.instantiate()
		e.data = d
		e.target = p
		add_child(e)
		e.set_physics_process(false)
		e.global_position = Vector2(randf_range(60.0, 620.0), randf_range(-300.0, 300.0))
		list.append(e)
	var caster := SkillCaster.new()
	caster.player = p
	caster.kit = hero.kit
	caster.projectile_scene = PROJECTILE_SCENE
	caster.world = self
	caster.hit_stop_enabled = false
	caster.enemy_source = func() -> Array: return list
	add_child(caster)
	caster.set_physics_process(false)
	caster.cast(SkillCaster.Slot.CHARGE, c)
	for i in 150:
		caster.tick(DT, i * DT)
		for n in get_children():
			if n is WaveRake:
				(n as WaveRake)._physics_process(DT)
	var hit := 0
	var dmg := 0
	for e in list:
		var lost: int = e.health.max - e.health.current
		hit += 1 if lost > 0 else 0
		dmg += lost
	for n in get_children():
		if not kept.has(n):
			n.queue_free()
	await get_tree().process_frame
	return [hit, dmg]


func _avg(c: float, shower := true) -> Vector2:
	var r := Vector2.ZERO
	for s in [5, 17, 29]:
		var a: Array = await _cast(c, s, shower)
		r += Vector2(a[0], a[1]) / 3.0
	return r


func test_full_charge_clearly_beats_half() -> void:
	var half := await _avg(0.5)
	var full := await _avg(1.0)
	var old_full := await _avg(1.0, false)
	print("[star-shower] half %.1f hit %.0f dmg · full %.1f hit %.0f dmg · old full %.1f hit %.0f dmg" % [half.x, half.y, full.x, full.y, old_full.x, old_full.y])
	# 넓게 퍼진 뒤(aim_body_reach)로 덜 모음도 더 많이 맞아 맞은 수 차는 줄었다 — 다 모음은 피해로 확실히 (큰 별).
	assert_float(full.x).is_greater_equal(half.x + 2.0)  # 다 모으면 별 둘 더 + 큰 별
	assert_float(full.y).is_greater_equal(half.y * 2.0)
	assert_float(full.x).is_greater_equal(OLD_FULL_HITS * 2.0)  # 유성우 전 다 모음(3마리, 테스터 "아쉬움")보다 확실히 많이
	assert_float(full.y).is_greater_equal(old_full.y * 2.0)  # 같은 모양 선만보다 피해 두 배 이상


## 실제 적으로: 성좌진을 쏘고 run을 돌린다. [run, 적 목록, 영웅].
func _rig(charge: float, at: Array[Vector2], hp := 100000) -> Array:
	BossSim.reset_globals()
	var hero := ResourceLoader.load(HERO, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = hero
	add_child(p)
	p.set_physics_process(false)
	p.facing = Vector2.RIGHT
	var d := (ResourceLoader.load(SOLDIER, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData).duplicate() as EnemyData
	d.max_hp = hp
	var list: Array = []
	for pos in at:
		var e: Enemy = auto_free(ENEMY_SCENE.instantiate())
		e.data = d
		e.target = p
		add_child(e)
		e.set_physics_process(false)
		e.global_position = pos
		list.append(e)
	var ctx := SkillContext.new()
	ctx.player = p
	ctx.world = self
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return list
	var sk := SkillGrowthData.get_default().scaled_def(hero.kit.charge) as ConstellationSkill
	ctx.skill = sk
	var run: SkillRun = sk.cast(ctx, charge)
	return [run, list, p, sk]


func _step(run: SkillRun, secs: float) -> void:
	var t := 0.0
	while t < secs and not run.finished:
		run.tick(DT)
		for n in get_children():
			if n is WaveRake:
				(n as WaveRake)._physics_process(DT)
		t += DT


func _lost(e: Enemy) -> int:
	return e.health.max - e.health.current


## 유성은 별자리 하나에서 적마다 한 번 (선 피해 + 유성 한 번), 큰 별은 다 모았을 때만 따로 한 번.
func test_meteors_hit_each_enemy_once_and_core_only_on_full() -> void:
	for c in [0.0, 0.5, 1.0]:
		var r := _rig(c, [Vector2(150, 0)] as Array[Vector2])
		var run: SkillRun = r[0]
		var sk: ConstellationSkill = r[3]
		var e: Enemy = (r[1] as Array)[0]
		var core_seen := false
		var t := 0.0
		while not run.finished and t < 3.0:
			if (run as ConstellationSkill.StarChainRun).shower.has_core():
				core_seen = true
			_step(run, DT)
			t += DT
		assert_bool(run.finished).override_failure_message("charge %.1f" % c).is_true()
		assert_bool(core_seen).override_failure_message("core at charge %.1f" % c).is_equal(c >= 1.0)
		var line := sk.damage  # 선(별빛 두 타 합)
		var meteor := roundi(sk.damage * sk.shower_damage_mult)
		var most := line + meteor + (roundi(sk.damage * sk.core_damage_mult) if c >= 1.0 else 0)
		assert_int(_lost(e)).override_failure_message("charge %.1f lost %d" % [c, _lost(e)]).is_between(meteor, most)
		await get_tree().process_frame


## 멈춤 한 번: 다 모으면 선 별빛 끝 멈춤(rake.finale)을 끄고 큰 별 core_stop만, 덜 모으면 선 멈춤만.
func test_single_hit_stop_rule() -> void:
	var full := _rig(1.0, [Vector2(150, 0)] as Array[Vector2])
	var run_full := full[0] as ConstellationSkill.StarChainRun
	assert_object(run_full.rake).is_not_null()
	assert_bool(run_full.rake.finale).is_false()
	assert_float((full[3] as ConstellationSkill).core_stop).is_greater(0.0)
	var half := _rig(0.5, [Vector2(150, 0)] as Array[Vector2])
	var run_half := half[0] as ConstellationSkill.StarChainRun
	assert_bool(run_half.rake.finale).is_true()
	_step(run_full, 3.0)
	_step(run_half, 3.0)
	await get_tree().process_frame


## 그만두기 (구역 넘기 SkillCaster.cancel_runs): 남은 유성은 떨어지지 않는다.
func test_cancel_drops_pending_meteors() -> void:
	var r := _rig(1.0, [Vector2(150, 0), Vector2(300, 40)] as Array[Vector2])
	var run := r[0] as ConstellationSkill.StarChainRun
	_step(run, 0.05)  # 첫 별만 박힘, 유성은 아직 하늘
	var before: Array = (r[1] as Array).map(func(e: Enemy) -> int: return _lost(e))
	assert_bool(run.cancel()).is_true()
	assert_bool(run.finished).is_true()
	assert_bool(run.shower.done()).is_true()
	for i in 30:
		run.tick(DT)
	var after: Array = (r[1] as Array).map(func(e: Enemy) -> int: return _lost(e))
	for i in before.size():
		assert_int(int(after[i]) - int(before[i])).is_equal(0)  # 유성도 선 별빛 남은 타도 없음
	await get_tree().process_frame


## 그만두면 선 별빛 긁기(WaveRake)도 끝 멈춤 없이 사라지고, 하늘의 유성 그림도 지워진다 (구역을 넘은 뒤 떨어지지 않게).
func test_cancel_frees_rake_and_fall_art() -> void:
	var r := _rig(0.5, [Vector2(150, 0), Vector2(300, 40)] as Array[Vector2])
	var run := r[0] as ConstellationSkill.StarChainRun
	var fx: FxLayer = auto_free(FxLayer.new())
	add_child(fx)
	run.ctx.fx = fx
	_step(run, (r[3] as ConstellationSkill).star_step + 0.02)  # 다음 별이 박혀 유성이 하늘에 (첫 별은 cast 때 이미)
	var rake := run.rake
	assert_object(rake).is_not_null()
	assert_int(_kinds(fx, "fall")).is_greater(0)
	var before: Array = (r[1] as Array).map(func(e: Enemy) -> int: return _lost(e))
	assert_bool(run.cancel()).is_true()
	assert_int(_kinds(fx, "fall")).is_equal(0)
	assert_bool(rake.is_queued_for_deletion()).is_true()
	assert_bool(rake.finale).is_false()
	for i in 60:
		rake._physics_process(DT)
	var after: Array = (r[1] as Array).map(func(e: Enemy) -> int: return _lost(e))
	assert_array(after).is_equal(before)
	await get_tree().process_frame


func _kinds(fx: FxLayer, kind: String) -> int:
	return fx._fx.filter(func(f: Dictionary) -> bool: return f["kind"] == kind).size()


## 영웅이 쓰러지면 남은 유성은 치지 않는다.
func test_dead_hero_drops_pending_meteors() -> void:
	var r := _rig(1.0, [Vector2(150, 0)] as Array[Vector2])
	var run := r[0] as ConstellationSkill.StarChainRun
	_step(run, 0.02)
	(r[2] as Player).health.kill()
	_step(run, 3.0)
	assert_bool(run.finished).is_true()  # 남은 별도 더 잇지 않는다
	assert_object(run.rake).is_null()
	assert_bool(run.shower.done()).is_true()
	assert_int(_lost((r[1] as Array)[0])).is_less_equal((r[3] as ConstellationSkill).damage)  # 선만
	await get_tree().process_frame


## 떨어지는 시간은 받은 delta대로 (게임 속도·멈춤을 따른다): 반만 흐르면 아직 안 떨어진다.
func test_falls_follow_delta() -> void:
	var sk := (load(HERO) as HeroData).kit.charge.duplicate() as ConstellationSkill
	var ctx := SkillContext.new()
	ctx.skill = sk
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	ctx.player = p
	var sh := StarShower.new(sk, ctx, 1.0)
	sh.add_star(Vector2.ZERO, 0)
	sh.tick(sk.fall_delay * 0.5)
	assert_bool(sh.done()).is_false()
	sh.tick(sk.fall_delay * 0.6)
	assert_bool(sh.done()).is_true()
	sh.add_core(Vector2.ZERO)
	sh.tick(sk.fall_delay + 0.001)
	assert_bool(sh.done()).is_false()  # 큰 별은 유성들보다 늦게
	sh.tick(sk.core_delay)
	assert_bool(sh.done()).is_true()


## 값은 데이터 (sejong.tres에 직접): 큰 별이 유성보다 크고 세다, 금빛 (붉은 인주 없음).
func test_values_are_data_and_not_seal_red() -> void:
	var src := FileAccess.get_file_as_string(HERO)
	for k in ["splash_radius", "shower_damage_mult", "shower_min_radius_mult", "fall_delay", "fall_size", "core_radius_mult",
			"core_damage_mult", "core_delay", "core_shake", "core_stop", "star_shake", "star_sfx", "core_sfx",
			"shower_vfx", "shower_ring_time", "shower_ring_color", "aim_body_reach", "aim_view_margin", "spread_degrees"]:
		assert_bool(src.contains("\n%s = " % k)).override_failure_message("sejong.tres에 %s 없음" % k).is_true()
	var sk := (load(HERO) as HeroData).kit.charge as ConstellationSkill
	assert_float(sk.core_radius_mult).is_greater(1.0)
	assert_float(sk.core_damage_mult).is_greater(sk.shower_damage_mult)
	assert_object(sk.fall_art).is_not_null()
	assert_object(sk.shower_vfx).is_not_null()
	var c: Color = sk.fx_color
	assert_bool(c.r > 0.8 and c.g > 0.6).override_failure_message("금빛이어야: %s" % c).is_true()
	assert_int(SkillGrowthData.get_default().hit_props.count("splash_radius")).is_equal(1)


## 다른 기술은 그만두지 않는다 (기본 SkillRun.cancel = false): 구역 넘기에도 예전처럼 이어진다.
func test_other_runs_are_not_cancelled() -> void:
	var r := SkillRun.new()
	assert_bool(r.cancel()).is_false()
	assert_bool(r.finished).is_false()


## 유성우 도중 영웅이 쓰러지면 발동 알림(skill_cast: 점수·소리)이 나지 않는다 (구역 넘기 cancel_runs와 같게). 안 쓰러지면 한 번.
func test_death_mid_shower_emits_no_skill_cast() -> void:
	for die in [false, true]:
		var hero := ResourceLoader.load(HERO, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData
		var p: Player = auto_free(Player.new())
		var h := Health.new()
		h.name = "Health"
		p.add_child(h)
		p.hero = hero
		add_child(p)
		p.set_physics_process(false)
		p.facing = Vector2.RIGHT
		var e: Enemy = auto_free(ENEMY_SCENE.instantiate())
		e.data = (ResourceLoader.load(SOLDIER, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData).duplicate()
		e.data.max_hp = 100000
		e.target = p
		add_child(e)
		e.set_physics_process(false)
		e.global_position = Vector2(150, 0)
		var caster: SkillCaster = auto_free(SkillCaster.new())
		caster.player = p
		caster.kit = hero.kit
		caster.projectile_scene = PROJECTILE_SCENE
		caster.world = self
		caster.hit_stop_enabled = false
		caster.enemy_source = func() -> Array: return [e]
		add_child(caster)
		caster.set_physics_process(false)
		var casts := [0]
		caster.skill_cast.connect(func(slot: SkillCaster.Slot, _h: int) -> void:
			if slot == SkillCaster.Slot.CHARGE:
				casts[0] += 1)
		caster.cast(SkillCaster.Slot.CHARGE, 1.0)
		assert_int(casts[0]).is_equal(0)  # 유성이 다 떨어져야 끝난다
		for i in 6:
			caster.tick(DT, i * DT)
		if die:
			p.health.kill()
		for i in 200:
			caster.tick(DT, (i + 6) * DT)
		assert_int(casts[0]).override_failure_message("die=%s casts=%d" % [die, casts[0]]).is_equal(0 if die else 1)
	await get_tree().process_frame


## 넓게 (aim_body_reach): 가까운 적을 겨눠도 가운데 별들은 reach까지 퍼지고, 마지막 별은 겨눈 자리 그대로. 0이면 예전 모양.
func test_wide_body_keeps_last_star_on_target() -> void:
	var sk := (load(HERO) as HeroData).kit.charge.duplicate() as ConstellationSkill
	assert_float(sk.aim_body_reach).is_greater_equal(1.0)  # 세종 데이터: 넓게
	assert_float(sk.aim_view_margin).is_greater_equal(0.0)
	var near := 240.0
	var wide := sk.star_points(Vector2.ZERO, Vector2.UP, 7, near)
	assert_vector(wide[6]).is_equal_approx(Vector2.UP * near, Vector2.ONE * 0.01)
	sk.aim_body_reach = 0.0
	var old := sk.star_points(Vector2.ZERO, Vector2.UP, 7, near)
	assert_vector(old[6]).is_equal_approx(Vector2.UP * near, Vector2.ONE * 0.01)
	var span := func(pts: PackedVector2Array) -> float:
		var far := 0.0
		for i in pts.size() - 1:
			far = maxf(far, pts[i].length())
		return far
	assert_float(span.call(wide)).is_greater(span.call(old) * 1.8)


## 유성 터짐은 세종 전용 금빛 별가루 (대시 유성 터짐과 따로, 먹 연기는 아주 옅게·작게, 붉은 인주 없음).
func test_shower_burst_is_gold_and_light_ink() -> void:
	var h := load(HERO) as HeroData
	var sk := h.kit.charge as ConstellationSkill
	var v := sk.shower_vfx
	assert_object(v).is_not_same(h.kit.dash.vfx_impact)
	for c in [v.color, v.glow_color, sk.shower_ring_color]:
		assert_bool(c.r > 0.9 and c.g > 0.75).override_failure_message("금빛이어야: %s" % c).is_true()
	assert_float(v.ground_color.a).is_less_equal(0.15)
	assert_float(v.ground_size).is_less_equal(150.0)
	assert_float(sk.shower_ring_time).is_greater(0.0)


## 화면 안으로 당기기는 가운데 별만: 마지막 별(겨눈 적)은 화면 가장자리 밖이어도 그 자리 그대로.
func test_view_clamp_keeps_last_star() -> void:
	var sk := (load(HERO) as HeroData).kit.charge.duplicate() as ConstellationSkill
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	cam.make_current()
	await get_tree().process_frame
	var ctx := SkillContext.new()
	ctx.player = p
	var c := cam.get_screen_center_position()
	var out := c + Vector2(100000, 0)
	var pts := sk.in_view(ctx, PackedVector2Array([out, out]))
	assert_float(pts[0].x).is_less(out.x)  # 가운데 별은 화면 안으로
	assert_vector(pts[1]).is_equal(out)  # 마지막 별은 그대로
