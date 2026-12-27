extends CardsV4Rig
## 화폭: 마지막 장(변형을 고르기 전)도, 변형과 함께 얹히는 완성(겹화폭)도 약해지는 자리가 없다. 곁에 다른 무리가 없으면 가장자리 대장이 336 → 276으로 줄었다 (아스트라 12-27 8번).
## 적마다 따로 잰다: 앞 장의 화폭 안에 선 적은 누구든 다음 장에서 덜 맞지 않는다 (반올림과 크기 채움의 2%까지는 본다).
## 넓게가 늘면 먹이 감기 시작하는 금이 몇 px 옮겨, 그 틈의 졸병은 감김을 안 맞는다. 완성의 감산과 다른 일이라 여기서는 건너뛴다.


## 넓게 wide · 많이 many장의 화폭 한 번이 자리마다 준 피해. 자리는 화폭 가운데에서 px, 홀수째는 대장.
func _dealt(mode: int, wide: int, many: int, spots: Array, bare := false, base := true) -> Array:
	SkillGrowthData.mode = mode
	SkillGrowthData.top_open = true
	enemies.clear()
	var s := _canvas(wide, many, base)
	if bare:
		s.twin_k = 0.0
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
		if c is DamageZone or c is CanvasSwirl or c is WaveRake:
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
	for step: Array in [[0, 3, 2, 3, 3], [0, 2, 3, 3, 3], [1, 4, 3, 4, 4], [1, 3, 4, 4, 4]]:  # 난이도, 앞 장, 완성
		SkillGrowthData.mode = step[0]
		SkillGrowthData.top_open = true
		assert_int(_canvas(step[3], step[4]).twin).is_equal(1)
		assert_int(_canvas(step[3], step[4], false).twin).is_equal(0)  # 고르기 전
		var next := _canvas(step[3], step[4])
		var old := _canvas(step[1], step[2])
		var r := old.radius_for(1.0)
		var spots := []
		for k: float in [0.2, 0.45, 0.58, 0.64, 0.7, 0.78, 0.85, 0.97]:
			spots.append_array([r * k, r * k])
		var was := await _dealt(step[0], step[1], step[2], spots)
		var now := await _dealt(step[0], step[3], step[4], spots)
		var wait := await _dealt(step[0], step[3], step[4], spots, false, false)
		var bare := await _dealt(step[0], step[3], step[4], spots, true)  # 덤이 없으면 (고치기 전) 가장자리 대장이 정말 약해진다
		assert_bool(range(1, spots.size(), 2).any(func(i: int) -> bool: return bare[i] < was[i])).is_true()
		print("[form-dmg] 화폭 넓게 %d 많이 %d → %d %d (난이도 %d): %s → %s (고르기 전 %s, 덤 없이 %s)" % [step[1], step[2], step[3], step[4], step[0], was, now, wait, bare])
		for i in spots.size():
			assert_int(int(was[i])).is_greater(0)
			if CanvasSwirl.under(Vector2(spots[i], 0), r, CanvasSwirl.land_of(old, step[1])) and not CanvasSwirl.under(Vector2(spots[i], 0), next.radius_for(1.0), CanvasSwirl.land_of(next, step[3])):
				continue
			assert_int(int(now[i])).override_failure_message("난이도 %d 넓게 %d 많이 %d → 완성, %s %.0fpx: %d → %d" % [step[0], step[1], step[2], "대장" if i % 2 == 1 else "졸병", spots[i], was[i], now[i]]).is_greater_equal(floori(int(was[i]) * 0.98))
			assert_int(int(wait[i])).override_failure_message("난이도 %d 넓게 %d 많이 %d → 고르기 전, %s %.0fpx: %d → %d" % [step[0], step[1], step[2], "대장" if i % 2 == 1 else "졸병", spots[i], was[i], wait[i]]).is_greater_equal(floori(int(was[i]) * 0.98))
