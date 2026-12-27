extends CardsV4Rig
## 기술마다의 범위 끝 (SkillDef.range_end, 12-26): 0이면 모두의 끝 340 그대로, 정하면 상한도 고르기도 그 값. 340보다 멀리 닿는 기술은 맞는 순간 화면 안의 적만.

const FAR: Array[StringName] = [&"pado", &"constellation", &"jeongeum", &"meteor", &"sundial"]  ## 끝을 안 정했어도 화면 밖까지 닿는 기술
const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func before_test() -> void:
	super()
	CardFree.cap_all = true


func after_test() -> void:
	CardFree.cap_all = false
	super()


## 끝을 안 정한 기술은 상한도 고르는 끝도 화면 규칙도 예전과 같다.
func test_skills_without_an_end_are_as_before() -> void:
	var g := SkillGrowthData.get_default()
	var seen := 0
	for id: String in HEROES:
		var kit := (load("res://data/heroes/%s.tres" % id) as HeroData).kit
		for d: SkillDef in [kit.tap, kit.dash, kit.charge, kit.counter]:
			if d.range_end > 0.0:
				continue
			seen += 1
			assert_float(d.reach_end()).is_equal(340.0)
			assert_bool(d.only_seen()).override_failure_message(String(d.id)).is_equal(d.id in FAR)
			for n in g.free_radius_props:
				var narrow: bool = "cone_deg" in d and float(d.get("cone_deg")) <= g.narrow_cone_deg
				var k := float(d.call(&"reach_scale")) if d.has_method(&"reach_scale") else 1.0
				assert_float(g.free_cap(d, StringName(n))).is_equal_approx((g.free_length_cap if narrow else 340.0) / maxf(k, 0.01), 0.001)
	assert_int(seen).is_greater_equal(12)


func test_an_end_moves_both_the_cap_and_the_pick() -> void:
	var g := SkillGrowthData.get_default()
	var s := ConquerorSkill.new()
	s.radius = 500.0
	assert_float((g.scaled_def(s) as ConquerorSkill).radius).is_equal(340.0)
	s.range_end = 363.0
	assert_float((g.scaled_def(s) as ConquerorSkill).radius).is_equal(363.0)
	assert_float(g.free_cap(s, &"length")).is_equal(g.free_length_cap)  # 긴 것의 끝은 그대로
	_build(GW)
	var foes: Array[Enemy] = [_foe(Vector2(350, 0), SOLDIER), _foe(Vector2(370, 0), SOLDIER)]
	assert_int(StrongestFoe.fair(foes, Vector2.ZERO).size()).is_equal(0)
	assert_int(StrongestFoe.fair(foes, Vector2.ZERO, s.reach_end()).size()).is_equal(1)


## 곧은 기술로 좁아진 부채는 끝을 정해도 긴 것의 끝 그대로 (칼바람 외줄기).
func test_a_narrow_cone_keeps_the_long_end() -> void:
	var g := SkillGrowthData.get_default()
	var s := BladeStormSkill.new()
	s.range_end = 450.0
	s.cone_deg = 220.0
	assert_float(g.free_cap(s, &"radius")).is_equal(450.0)
	s.cone_deg = 44.0
	assert_float(g.free_cap(s, &"radius")).is_equal(g.free_length_cap)


## 340보다 멀리 닿는 기술만 화면 밖의 적을 못 맞힌다.
func test_only_far_skills_need_the_foe_on_screen() -> void:
	_build(GW)
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	cam.make_current()
	cam.force_update_scroll()
	var out := _foe(CameraView.rect(get_viewport()).end + Vector2(400, 400), SOLDIER)
	var inside := _foe(CameraView.rect(get_viewport()).get_center(), SOLDIER)
	assert_bool(StrongestFoe.seen(out)).is_false()
	for row: Array in [[0.0, true], [340.0, true], [363.0, false]]:
		var s := ConquerorSkill.new()
		s.range_end = row[0]
		ctx.skill = s
		assert_bool(ctx.hit(inside, 1)).is_true()
		assert_bool(ctx.hit(out, 1)).override_failure_message("끝 %.0f" % row[0]).is_equal(row[1])


## 여러 타 기술: 한 타 동안 화면 밖에 있던 적은 그 타만 빗나가고 남은 타는 맞는다.
func test_a_beat_off_screen_only_misses_that_beat() -> void:
	_build(GW)
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	cam.make_current()
	cam.force_update_scroll()
	var inside := CameraView.rect(get_viewport()).get_center()
	var foe := _foe(inside, SOLDIER)
	var s := ConquerorSkill.new()
	s.range_end = 363.0
	ctx.skill = s
	var rake := BeatHits.start(ctx, inside, [foe] as Array[Enemy], 30, 3, 0.1, 1.0)
	rake.set_physics_process(false)
	rake._physics_process(0.01)
	assert_int(int(foe.get_meta(&"n"))).is_equal(1)
	foe.global_position = CameraView.rect(get_viewport()).end + Vector2(400, 400)
	rake._physics_process(0.1)
	assert_int(int(foe.get_meta(&"n"))).is_equal(1)
	foe.global_position = inside
	rake._physics_process(0.1)
	assert_int(int(foe.get_meta(&"n"))).is_equal(2)


## 먼 데 닿는 기술 (파도격의 600px 물길, 겨눈 자리에 놓이는 세종의 넷): 끝(range_end)을 안 정해도 화면 밖의 적은 어느 길로도 안 맞는다.
func test_long_skills_leave_the_foes_off_screen_alone() -> void:
	for row: Array in [["yi_sun_sin", &"dash"], ["sejong", &"charge"], ["sejong", &"tap"], ["sejong", &"dash"], ["sejong", &"counter"]]:
		var h := load("res://data/heroes/%s.tres" % row[0]) as HeroData
		assert_bool((h.kit.get(row[1]) as SkillDef).only_seen()).is_true()
		var full := {}
		for u: UpgradeDef in h.upgrade_pool.upgrades:
			if u.row != &"" and u.weight > 0.0 and u.mods[0].target == row[1]:
				full[u.id] = SkillRows.full()
		enemies = []
		var rb := _build(h, full)
		player.facing = Vector2.RIGHT
		var cam := Camera2D.new()
		player.add_child(cam)
		cam.make_current()
		cam.force_update_scroll()
		var edge := CameraView.rect(get_viewport()).end.x
		player.position.x = edge - 300.0  # 화면 끝 가까이 (카메라는 전장 끝에 막혀 못 따라온 셈)
		cam.top_level = true
		cam.global_position = Vector2.ZERO
		cam.force_update_scroll()
		_foe(Vector2(edge - 40.0, 0), UnframedBoss.of(BOSS))
		for i in 4:
			for y: float in [-70.0, 0.0, 70.0]:
				_foe(Vector2(edge + 30.0 + 50.0 * i, y), SOLDIER)
		await _use(rb, row[1], 3.0)
		assert_int(int(enemies[0].get_meta(&"n"))).override_failure_message("%s 화면 안" % [row]).is_greater(0)
		for e: Enemy in enemies.slice(1):
			assert_int(int(e.get_meta(&"n"))).override_failure_message("%s 화면 밖 %s" % [row, e.position]).is_equal(0)
		for n in get_children():  # 기술이 남긴 글자·판·별까지
			if n is Node2D:
				n.free()


## 몸이 화면에 조금이라도 걸치면 보이는 적이다. 끌어서 거리까지 고른 성좌진만 화면 밖도 맞힌다 (다른 기술은 끌어도 화면 안만).
func test_a_body_across_the_edge_counts_and_a_dragged_constellation_goes_past_it() -> void:
	_build(load("res://data/heroes/sejong.tres"))
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	cam.make_current()
	cam.force_update_scroll()
	var view := CameraView.rect(get_viewport())
	var half := _foe(Vector2(view.end.x + 8.0, view.get_center().y), SOLDIER)  # 발은 밖, 몸은 걸침
	var out := _foe(Vector2(view.end.x + 200.0, view.get_center().y), SOLDIER)
	for row: Array in [[&"charge", false, false], [&"charge", true, true]]:
		ctx.skill = player.hero.kit.get(row[0])
		ctx.aim_steered = row[1]
		ctx.aim_reach_chosen = row[1]
		assert_bool(ctx.hit(half, 1)).is_true()
		assert_bool(ctx.hit(out, 1)).override_failure_message(str(row)).is_equal(row[2])
	ctx.skill = (load("res://data/heroes/yi_sun_sin.tres") as HeroData).kit.dash
	assert_bool(ctx.hit(out, 1)).is_false()


## 정음진 완성의 글자는 탄으로 날아가 ctx.hit을 안 거친다: 그래도 화면 안의 적만 맞는다.
func test_flying_letters_leave_the_foes_off_screen_alone() -> void:
	_build(load("res://data/heroes/sejong.tres"))
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	cam.make_current()
	cam.force_update_scroll()
	var edge := CameraView.rect(get_viewport()).end.x
	ctx.projectile_scene = load("res://scenes/projectile.tscn")
	ctx.skill = player.hero.kit.tap
	var j := (ctx.skill as JeongeumSkill).duplicate() as JeongeumSkill
	j.burst_glyphs = 28
	var inside := _foe(Vector2(edge - 450.0, 0), SOLDIER)  # 터진 자리에서 양쪽 270: 글자는 고리에서 바깥으로만 난다
	var out := _foe(Vector2(edge + 90.0, 0), SOLDIER)
	assert_int(j.burst(ctx, Vector2(edge - 180.0, 0))).is_equal(28)
	for i in 150:
		await get_tree().physics_frame
	assert_int(int(inside.get_meta(&"n"))).is_greater(0)
	assert_int(int(out.get_meta(&"n"))).is_equal(0)
	for n in get_children():
		if n is Projectile:
			n.free()


func _view_now() -> Rect2:
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	cam.make_current()
	cam.force_update_scroll()
	return CameraView.rect(get_viewport())


## 겨눈 자리에 놓이는 기술 (세종): 쓰는 순간 보이던 적은 떨어질 때 화면을 벗어났어도 맞고, 처음부터 안 보이던 적은 안 맞는다.
## 다른 영웅의 먼 기술 (파도격)은 예전처럼 맞는 순간만 본다.
func test_a_foe_seen_at_the_cast_is_still_hit_after_it_leaves_the_screen() -> void:
	for row: Array in [["sejong", &"dash", true], ["sejong", &"tap", true], ["sejong", &"counter", true], ["yi_sun_sin", &"dash", false]]:
		enemies = []
		_build(load("res://data/heroes/%s.tres" % row[0]))
		var view := _view_now()
		var seen := _foe(view.get_center(), SOLDIER)
		var never := _foe(view.end + Vector2(400, 400), SOLDIER)
		ctx.skill = player.hero.kit.get(row[1])
		ctx.note_seen()
		seen.global_position = view.end + Vector2(420, 400)  # 영웅이 내닫아 화면이 옮겨 간 셈
		assert_bool(StrongestFoe.seen(seen)).is_false()
		assert_bool(ctx.hit(seen, 1)).override_failure_message("%s 보이던 적" % [row]).is_equal(row[2])
		assert_bool(ctx.hit(never, 1)).override_failure_message("%s 안 보이던 적" % [row]).is_false()


## 게임이 쓰는 길 그대로 (SkillCaster.cast): 유성이 떨어지는 사이 화면이 옮겨 가도 겨눈 적은 맞고, 그 옆의 안 보이던 적은 안 맞는다.
func test_a_real_meteor_lands_on_the_foe_it_was_cast_at() -> void:
	_build(load("res://data/heroes/sejong.tres"))
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	cam.make_current()
	cam.force_update_scroll()
	var edge := CameraView.rect(get_viewport()).end.x
	player.global_position = Vector2(edge - 250.0, 0)
	var aimed := _foe(Vector2(edge - 20.0, 0), SOLDIER)
	var never := _foe(Vector2(edge + 70.0, 0), SOLDIER)
	assert_bool(StrongestFoe.seen(never)).is_false()
	var caster: SkillCaster = auto_free(SkillCaster.new())
	caster.player = player
	caster.kit = player.hero.kit
	caster.world = self
	caster.enemy_source = func() -> Array: return enemies
	caster.hit_stop_enabled = false
	add_child(caster)
	caster.set_physics_process(false)
	caster.cast(SkillCaster.Slot.DASH)
	assert_int(int(aimed.get_meta(&"n"))).is_equal(0)  # 아직 떨어지는 중
	cam.global_position.x -= 600.0
	cam.force_update_scroll()
	assert_bool(StrongestFoe.seen(aimed)).is_false()
	for i in 120:
		caster.tick(1.0 / 60.0, i / 60.0)
		await get_tree().physics_frame
	assert_int(int(aimed.get_meta(&"n"))).is_greater(0)
	assert_int(int(never.get_meta(&"n"))).is_equal(0)
	for c in get_children():
		if c is Node2D:
			c.free()


## 화면 밖이면 피해만이 아니라 느려짐·기절·더 아픈 표식도 안 걸린다 (해시계와 그 그늘, 유성).
func test_no_slow_stun_or_mark_off_screen() -> void:
	for slot: StringName in [&"counter", &"dash"]:
		enemies = []
		_build(load("res://data/heroes/sejong.tres"))
		var at := Vector2(_view_now().end.x, 0)
		var inside := _foe(at + Vector2(-60, 0), SOLDIER)
		var out := _foe(at + Vector2(60, 0), SOLDIER)
		ctx.skill = (player.hero.kit.get(slot) as SkillDef).duplicate() as SkillDef
		if slot == &"dash":
			(ctx.skill as MeteorSkill).strike(ctx, at, 10, 200.0)
			(ctx.skill as MeteorSkill).beats = 1
			(ctx.skill as MeteorSkill).strike(ctx, at, 10, 200.0)
			assert_bool(inside.is_stunned()).is_true()
		else:
			player.global_position = at
			var s := ctx.skill as SundialSkill
			s.freeze_time = 0.5
			s.expose_bonus = 0.2
			s.radius = 200.0
			s.cast(ctx, 0.0)
			assert_float(inside._slow_left).is_greater(0.0)
			assert_bool(inside.is_stunned()).is_true()
		assert_float(out._slow_left).override_failure_message(slot).is_equal(0.0)
		assert_bool(out.is_stunned()).override_failure_message(slot).is_false()
		assert_float(DamageMark.bonus_of(out)).is_equal(0.0)
		await get_tree().create_timer(0.1).timeout
		for n in get_children():
			if n is Node2D:
				n.free()


## 정음진: 화면 밖 졸병은 안쪽 인원으로 안 센다 (보이는 졸병이 첫 타를 쉬지 않게). 빗나간 적은 간격을 쓰지 않는다.
func test_foes_off_screen_do_not_pay_for_the_opening() -> void:
	_build(load("res://data/heroes/sejong.tres"))
	ctx.skill = player.hero.kit.tap
	var at := Vector2(_view_now().end.x + 40.0, 0)
	var row := _foe(at + Vector2(-200, 0), SOLDIER)  # 글자 줄에 선, 보이는 졸병
	var out := _foe(at + Vector2(40, 0), SOLDIER)  # 안쪽이지만 화면 밖
	var o := OrbitGlyphs.new()
	o.set_physics_process(false)
	o.ctx = ctx
	o.radius = 200.0
	o.glyph_radius = 40.0
	o.open_time = 0.2
	o.open_at = 0.0
	add_child(o)
	o.global_position = at
	assert_int(GlyphOpen._pay(o)).is_equal(0)
	assert_bool(o._last_hit.has(row.get_instance_id())).is_false()
	o._age = 0.19
	GlyphOpen.tick(o)
	assert_bool(o._last_hit.has(out.get_instance_id())).is_false()
	o.free()


## 후보 고르기도 같은 규칙: 몸 끝만 걸친 적은 고를 수 있고, 다 나간 적은 아니다.
func test_picking_uses_the_same_edge() -> void:
	_build(load("res://data/heroes/sejong.tres"))
	var x := _view_now().end.x
	var half := _foe(Vector2(x + 8.0, 0), SOLDIER)
	var out := _foe(Vector2(x + 200.0, 0), SOLDIER)
	assert_array(StrongestFoe.fair([half, out] as Array[Enemy], Vector2(x, 0))).contains_exactly([half])
	assert_array(StrongestFoe.in_sight([half, out])).contains_exactly([half])
