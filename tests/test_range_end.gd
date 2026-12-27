extends CardsV4Rig
## 기술마다의 범위 끝 (SkillDef.range_end, 12-26): 0이면 모두의 끝 340 그대로, 정하면 상한도 고르기도 그 값. 340보다 멀리 닿는 기술은 맞는 순간 화면 안의 적만.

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
			assert_bool(d.only_seen()).is_false()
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


## 영웅의 네 기술을 0장 · 두 줄 가득(완성) · 변형 둘로 쓴다: 보이는 화면 끝에 대장 하나, 그 바깥에 졸병 떼. 줄 [far]. 반환: 화면 밖을 때린 칸들.
func _hit_off_screen(id: String) -> Array:
	var keep := [Engine.time_scale, Engine.max_physics_steps_per_frame, SkillGrowthData.mode, SkillGrowthData.top_open]
	Engine.time_scale = 6.0
	Engine.max_physics_steps_per_frame = 24
	SkillGrowthData.mode = 1
	SkillGrowthData.top_open = true
	var h := load("res://data/heroes/%s.tres" % id) as HeroData
	var bad := []
	for slot: StringName in [&"tap", &"dash", &"charge", &"counter"]:
		var full := {}
		for u: UpgradeDef in h.upgrade_pool.upgrades:
			if u.row != &"" and u.weight > 0.0 and u.mods[0].target == slot:
				full[u.id] = SkillRows.full()
		var decks := [["0장", {}], ["완성", full]]
		for f in FormSides.cards(h, slot):
			var c := full.duplicate()
			c[f.id] = 1
			decks.append([String(f.id), c])
		for deck: Array in decks:
			enemies = []
			var rb := _build(h, deck[1])
			player.facing = Vector2.RIGHT
			var cam := Camera2D.new()
			player.add_child(cam)
			cam.zoom = Vector2.ONE * get_viewport().get_visible_rect().size.x / 720.0  # 폰 세로 화면의 가로
			cam.make_current()
			cam.force_update_scroll()
			player.set("_dash_start_pos", Vector2(-240, 0))
			var edge := CameraView.rect(get_viewport()).end.x
			_foe(Vector2(minf(edge - 60.0, 300.0), 0), UnframedBoss.of(BOSS))
			for i in 9:
				for j in 5:
					_foe(Vector2(edge + 30.0 + 60.0 * i, 70.0 * (j - 2)), SOLDIER)
			await _use(rb, slot, 2.5)
			var out := 0
			var far := 0.0
			for e: Enemy in enemies.slice(1):
				if int(e.get_meta(&"n")) > 0:
					out += 1
					far = maxf(far, e.global_position.x)
			print("[far] %s %s %s: 화면 끝 %.0f · 대장 %d타 · 화면 밖 %d마리 · 가장 먼 %.0f" % [id, slot, deck[0], edge, int(enemies[0].get_meta(&"n")), out, far])
			if out > 0:
				bad.append("%s/%s" % [slot, deck[0]])
			for n in get_children():
				if n is Node2D:
					n.free()
	Engine.time_scale = keep[0]
	Engine.max_physics_steps_per_frame = keep[1]
	SkillGrowthData.mode = keep[2]
	SkillGrowthData.top_open = keep[3]
	return bad


func test_off_screen_yi() -> void:
	assert_array(await _hit_off_screen("yi_sun_sin")).is_empty()


func test_off_screen_gwanggaeto() -> void:
	assert_array(await _hit_off_screen("gwanggaeto")).is_empty()


func test_off_screen_sejong() -> void:
	assert_array(await _hit_off_screen("sejong")).is_empty()


func test_off_screen_saimdang() -> void:
	assert_array(await _hit_off_screen("shin_saimdang")).is_empty()
