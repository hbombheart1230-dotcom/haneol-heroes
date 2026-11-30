extends GdUnitTestSuite
## 세종 4번 성좌진 겨눔·넓게·화면 안 (test_star_shower에서 나눔) + 쓰러짐 때 발동 알림 없음.

const HERO := "res://data/heroes/sejong.tres"
const SOLDIER := "res://data/enemies/waegun_soldier.tres"
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const DT := 1.0 / 60.0


func after_test() -> void:
	BossSim.reset_globals()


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


## 겨눈 적이 있으면(keep_last) 화면 안으로 당기기는 가운데 별만: 마지막 별(겨눈 적)은 화면 가장자리 밖이어도 그 자리 그대로.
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
	var pts := sk.in_view(ctx, PackedVector2Array([out, out]), true)
	assert_float(pts[0].x).is_less(out.x)  # 가운데 별은 화면 안으로
	assert_vector(pts[1]).is_equal(out)  # 마지막 별은 그대로


## 끌어 겨눔·대상 없음(far ≤ 0)이면 마지막 별도 화면 안으로 (큰 별·터짐이 화면 밖에서 나지 않게).
func test_view_clamp_pulls_last_star_when_not_on_target() -> void:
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
	var pts := sk.star_points(c, Vector2.UP.rotated(1.2), sk.max_stars)  # 끌어 겨눔: far 없음, 옆으로 멀리
	var out := sk.in_view(ctx, pts.duplicate())
	var half := get_viewport().get_visible_rect().size / cam.zoom * 0.5 - Vector2.ONE * sk.aim_view_margin
	for q in out:
		assert_bool(absf(q.x - c.x) <= half.x + 0.01 and absf(q.y - c.y) <= half.y + 0.01) \
			.override_failure_message("화면 밖: %s" % q).is_true()


## 실제 cast 길: 끌지 않고 대상도 없으면(바라보는 쪽 기본 거리) 옆을 봐도 모든 별(마지막 큰 별 포함)이 화면 안.
## 적이 있으면 마지막 별은 그 적 자리 (가장자리 적은 test_view_clamp_keeps_last_star), 가운데 별은 화면 안.
## 시험 창 크기에 기대지 않게: 적은 720폭 화면 안쪽에, 적 자리 별은 화면 검사에서 뺀다.
func test_real_cast_stars_in_view() -> void:
	for with_foe in [false, true]:
		var hero := ResourceLoader.load(HERO, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData
		var p: Player = auto_free(Player.new())
		var h := Health.new()
		h.name = "Health"
		p.add_child(h)
		p.hero = hero
		add_child(p)
		p.set_physics_process(false)
		p.facing = Vector2.RIGHT  # 옆을 본다
		var cam: Camera2D = auto_free(Camera2D.new())
		add_child(cam)
		cam.make_current()
		await get_tree().process_frame
		var c := cam.get_screen_center_position()
		p.global_position = c
		var list: Array = []
		if with_foe:
			var e: Enemy = auto_free(ENEMY_SCENE.instantiate())
			e.data = (ResourceLoader.load(SOLDIER, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData).duplicate()
			e.data.max_hp = 100000
			e.target = p
			add_child(e)
			e.set_physics_process(false)
			e.global_position = c + Vector2(-200, -100)  # 720폭 화면 안쪽 (반폭 360 − 70 = 290 안)
			list.append(e)
		var ctx := SkillContext.new()
		ctx.player = p
		ctx.world = self
		ctx.hit_stop_enabled = false
		ctx.enemy_source = func() -> Array: return list
		var sk := SkillGrowthData.get_default().scaled_def(hero.kit.charge) as ConstellationSkill
		ctx.skill = sk
		var run := sk.cast(ctx, 1.0) as ConstellationSkill.StarChainRun
		var half := get_viewport().get_visible_rect().size / cam.zoom * 0.5 - Vector2.ONE * sk.aim_view_margin
		var last := run.pts[run.pts.size() - 1]
		if with_foe:
			assert_vector(last).is_equal_approx((list[0] as Enemy).global_position, Vector2.ONE * 0.01)
		var check := run.pts.slice(0, run.pts.size() - 1) if with_foe else run.pts  # 적이 있으면 마지막 별은 위에서 적 자리로 봄
		for q in check:
			assert_bool(absf(q.x - c.x) <= half.x + 0.01 and absf(q.y - c.y) <= half.y + 0.01) \
				.override_failure_message("foe=%s 화면 밖: %s" % [with_foe, q]).is_true()
		run.cancel()
		cam.queue_free()
		await get_tree().process_frame
