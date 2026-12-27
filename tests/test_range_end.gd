extends CardsV4Rig
## 기술마다의 범위 끝 (SkillDef.range_end, 12-26): 0이면 모두의 끝 340 그대로, 정하면 상한도 고르기도 그 값.
## 화면 (사용자 12-27): 겨누고 고르는 것은 보이는 적만, 맞는 것은 그림이 닿으면 화면 끝 밖이라도 (31과 같음, 모든 영웅 하나로).

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func before_test() -> void:
	super()
	CardFree.cap_all = true


func after_test() -> void:
	CardFree.cap_all = false
	super()


## 끝을 안 정한 기술은 상한도 고르는 끝도 예전과 같다.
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


## 끝이 짧든 길든 닿으면 맞는다: 화면 밖이라고 빗나가지 않는다.
func test_a_foe_off_screen_is_still_hit() -> void:
	_build(GW)
	var out := _foe(_view_now().end + Vector2(400, 400), SOLDIER)
	assert_bool(StrongestFoe.seen(out)).is_false()
	for e: float in [0.0, 340.0, 363.0]:
		var s := ConquerorSkill.new()
		s.range_end = e
		ctx.skill = s
		assert_bool(ctx.hit(out, 1)).override_failure_message("끝 %.0f" % e).is_true()


## 여러 타 기술: 맞던 적이 화면 밖으로 밀려나도 남은 타가 다 맞는다.
func test_beats_follow_a_foe_off_screen() -> void:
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
	rake._physics_process(0.1)
	assert_int(int(foe.get_meta(&"n"))).is_equal(3)


## 화면 끝의 적에게 쓰면 끝을 걸친 그림이 그 밖의 적도 친다 (파도격, 세종의 넷).
func test_skills_reach_past_the_edge() -> void:
	for row: Array in [["yi_sun_sin", &"dash"], ["sejong", &"charge"], ["sejong", &"tap"], ["sejong", &"dash"], ["sejong", &"counter"]]:
		var h := load("res://data/heroes/%s.tres" % row[0]) as HeroData
		var full := {}
		for u: UpgradeDef in h.upgrade_pool.upgrades:
			if u.row != &"" and u.weight > 0.0 and u.mods[0].target == row[1]:
				full[u.id] = SkillRows.full()
		var top := FormSides.base_of(h, row[1])  # 완성까지 (32부터 줄이 다 차도 저절로 안 붙는다)
		if top != null:
			full[top.id] = 1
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
		var past: int = enemies.slice(1).reduce(func(n: int, e: Enemy) -> int: return n + int(e.get_meta(&"n")), 0)
		assert_int(past).override_failure_message("%s 화면 밖" % [row]).is_greater(0)
		for n in get_children():  # 기술이 남긴 글자·판·별까지
			if n is Node2D:
				n.free()


## 정음진 완성의 나는 글자도 같다.
func test_flying_letters_reach_past_the_edge() -> void:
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
	assert_int(int(out.get_meta(&"n"))).is_greater(0)
	for n in get_children():
		if n is Projectile:
			n.free()


func _view_now() -> Rect2:
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	cam.make_current()
	cam.force_update_scroll()
	return CameraView.rect(get_viewport())


## 느려짐·기절·더 아픈 표식도 피해와 같이 걸린다 (해시계, 유성).
func test_slow_and_stun_reach_past_the_edge() -> void:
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
			assert_float(out._slow_left).is_greater(0.0)
			assert_float(DamageMark.bonus_of(out)).is_greater(0.0)
		assert_bool(out.is_stunned()).override_failure_message(slot).is_true()
		await get_tree().create_timer(0.1).timeout
		for n in get_children():
			if n is Node2D:
				n.free()


## 고르기는 보이는 적만: 몸 끝만 걸친 적은 고를 수 있고, 다 나간 적은 아니다. 맞는 것은 거리만.
func test_picking_uses_the_same_edge() -> void:
	_build(load("res://data/heroes/sejong.tres"))
	var x := _view_now().end.x
	var half := _foe(Vector2(x + 8.0, 0), SOLDIER)
	var out := _foe(Vector2(x + 200.0, 0), SOLDIER)
	assert_array(StrongestFoe.fair([half, out] as Array[Enemy], Vector2(x, 0))).contains_exactly([half])
	assert_array(StrongestFoe.in_sight([half, out])).contains_exactly([half])
	assert_array(StrongestFoe.within([half, out] as Array[Enemy], Vector2(x, 0))).contains_exactly([half, out])
	assert_array(StrongestFoe.within([out] as Array[Enemy], Vector2(x, 0), 199.0)).is_empty()
