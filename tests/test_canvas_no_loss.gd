extends CardsV4Rig
## 화폭: 마지막 장(변형을 고르기 전)도, 변형과 함께 얹히는 완성도 약해지는 자리가 없다 (아스트라 12-27 8번).
## 적마다 따로 잰다: 앞 장의 화폭 안에 선 적은 누구든 다음 장에서 덜 맞지 않는다 (반올림과 크기 채움의 2%까지는 본다).


## 넓게 wide · 많이 many장의 화폭 한 번이 자리마다 준 피해. 자리는 화폭 가운데에서 px, 홀수째는 대장.
func _dealt(mode: int, wide: int, many: int, spots: Array, base := true) -> Array:
	SkillGrowthData.mode = mode
	SkillGrowthData.top_open = true
	enemies.clear()
	var s := _canvas(wide, many, base)
	for i in spots.size():
		_foe(Vector2.from_angle(i * 2.39996) * float(spots[i]), BOSS if i % 2 == 1 else SOLDIER)
	ctx.skill = s
	var run := s.cast(ctx, 1.0)
	for i in 300:
		await get_tree().physics_frame
		if run and not run.finished:
			run.tick(1.0 / 60.0)
	var out := enemies.map(func(e: Enemy) -> int: return int(e.get_meta(&"raw")))
	for e: Enemy in enemies:
		e.free()
	enemies.clear()
	for c in get_children():
		if c is DamageZone or c is WaveRake:
			c.free()
	return out


func _canvas(wide: int, many: int, base := true) -> CanvasSkill:
	var rb := _build(SA)
	for row: Array in [[&"wide", wide], [&"many", many]]:
		var c := rb.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == row[0] and u.weight > 0.0 and u.mods[0].target == &"charge")[0] as UpgradeDef
		for i in int(row[1]):
			rb.apply(c)
	if base and mini(wide, many) >= SkillRows.full():
		rb.apply(FormSides.base_of(rb.hero, &"charge"))
	return SkillGrowthData.get_default().scaled_def(rb.hero.kit.charge) as CanvasSkill


@warning_ignore("unused_parameter")
func test_the_last_card_never_weakens_anyone(timeout := 300000) -> void:
	for step: Array in [[0, 3, 2, 3, 3], [0, 2, 3, 3, 3], [1, 4, 3, 4, 4], [1, 3, 4, 4, 4], [1, 2, 0, 3, 0], [1, 3, 0, 4, 0], [1, 3, 3, 4, 3]]:  # 난이도, 앞 장, 완성
		SkillGrowthData.mode = step[0]
		SkillGrowthData.top_open = true
		assert_bool(_canvas(step[3], step[4]).finish_ratio > 0.0).is_equal(step[4] == step[3])
		assert_float(_canvas(step[3], step[4], false).finish_ratio).is_equal(0.0)  # 고르기 전
		var old := _canvas(step[1], step[2])
		var r := old.radius_for(1.0)
		var spots := []
		for k: float in [0.2, 0.45, 0.58, 0.64, 0.7, 0.78, 0.85, 0.97]:
			spots.append_array([r * k, r * k])
		var was := await _dealt(step[0], step[1], step[2], spots)
		var now := await _dealt(step[0], step[3], step[4], spots)
		var wait := await _dealt(step[0], step[3], step[4], spots, false)
		print("[form-dmg] 화폭 넓게 %d 많이 %d → %d %d (난이도 %d): %s → %s (고르기 전 %s)" % [step[1], step[2], step[3], step[4], step[0], was, now, wait])
		for i in spots.size():
			assert_int(int(was[i])).is_greater(0)
			assert_int(int(now[i])).override_failure_message("난이도 %d 넓게 %d 많이 %d → 완성, %s %.0fpx: %d → %d" % [step[0], step[1], step[2], "대장" if i % 2 == 1 else "졸병", spots[i], was[i], now[i]]).is_greater_equal(floori(int(was[i]) * 0.98))
			assert_int(int(wait[i])).override_failure_message("난이도 %d 넓게 %d 많이 %d → 고르기 전, %s %.0fpx: %d → %d" % [step[0], step[1], step[2], "대장" if i % 2 == 1 else "졸병", spots[i], was[i], wait[i]]).is_greater_equal(floori(int(was[i]) * 0.98))


## 대장 하나만 있으면 '풀리는 화폭'은 완성의 덤을 잃는다: 쓸어버리기라 대장에게 약하되 0.7 아래로는 안 내려간다 (메인 12-27).
@warning_ignore("unused_parameter")
func test_the_unrolling_form_keeps_its_share_on_a_lone_boss(timeout := 300000) -> void:
	for st: Array in [[0, 3], [1, 4]]:
		for at: float in [60.0, 150.0, 300.0]:
			var got := []
			for form: float in [0.0, 1.02]:
				SkillGrowthData.mode = st[0]
				SkillGrowthData.top_open = true
				var s := _canvas(st[1], st[1])
				s.unroll_ratio = form
				enemies.clear()
				var e := _foe(Vector2(0, at), BOSS)
				ctx.skill = s
				var run := s.cast(ctx, 1.0)
				for i in 300:
					await get_tree().physics_frame
					if run and not run.finished:
						run.tick(1.0 / 60.0)
				got.append(int(e.get_meta(&"raw")))
				e.free()
				for c in get_children():
					if c is DamageZone or c is WaveRake:
						c.free()
			print("[form-dmg] 풀리는 화폭, 대장 하나 (난이도 %d, %.0fpx): 완성 %d → 변형 %d (%.2f배)" % [st[0], at, got[0], got[1], float(got[1]) / got[0]])
			assert_float(float(got[1]) / got[0]).is_between(0.7, 0.9)


## 두루마리 그림은 art_max에서 멈춰도 화약통은 맞는 반경 끝까지 켜진다.
func test_props_react_to_the_whole_canvas() -> void:
	SkillGrowthData.mode = 1
	SkillGrowthData.top_open = true
	var s := _canvas(4, 0)
	ctx.skill = s
	var heard := []
	var ear := func(_el: StringName, _at: Vector2, r: float) -> void: heard.append(r)
	ElementEvents.listen(ear)
	s.cast(ctx, 1.0)
	ElementEvents.unlisten(ear)
	assert_float(s.radius_for(1.0)).is_greater(s.art_max * 0.5)
	assert_float(float(heard.max())).is_equal_approx(s.radius_for(1.0), 0.5)
