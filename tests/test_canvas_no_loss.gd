extends CardsV4Rig
## 화폭: 완성(겹화폭)이 저절로 붙어도 약해지는 자리가 없다. 곁에 다른 무리가 없으면 가장자리 대장이 336 → 276으로 줄었다 (아스트라 12-27 8번).
## 적마다 따로 잰다: 앞 장의 화폭 안에 선 적은 누구든 다음 장에서 덜 맞지 않는다.


## 넓게 wide · 많이 many장의 화폭 한 번이 자리마다 준 피해. 자리는 화폭 가운데에서 px, 홀수째는 대장.
func _dealt(mode: int, wide: int, many: int, spots: Array, rim := true) -> Array:
	SkillGrowthData.mode = mode
	SkillGrowthData.top_open = true
	enemies.clear()
	var s := _canvas(wide, many)
	if not rim:
		s.twin_rim = 0.0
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


func _canvas(wide: int, many: int) -> CanvasSkill:
	var rb := _build(SA)
	for row: Array in [[&"wide", wide], [&"many", many]]:
		var c := rb.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == row[0] and u.weight > 0.0 and u.mods[0].target == &"charge")[0] as UpgradeDef
		for i in int(row[1]):
			rb.apply(c)
	return SkillGrowthData.get_default().scaled_def(rb.hero.kit.charge) as CanvasSkill


@warning_ignore("unused_parameter")
func test_the_last_card_never_weakens_anyone(timeout := 300000) -> void:
	for step: Array in [[0, 3, 2, 3, 3], [0, 2, 3, 3, 3], [1, 4, 3, 4, 4], [1, 3, 4, 4, 4]]:  # 난이도, 앞 장, 완성
		SkillGrowthData.mode = step[0]
		SkillGrowthData.top_open = true
		assert_int(_canvas(step[3], step[4]).twin).is_equal(1)
		var r := _canvas(step[1], step[2]).radius_for(1.0)
		var spots := []
		for k: float in [0.2, 0.45, 0.58, 0.64, 0.7, 0.78, 0.85, 0.97]:
			spots.append_array([r * k, r * k])
		var was := await _dealt(step[0], step[1], step[2], spots)
		var now := await _dealt(step[0], step[3], step[4], spots)
		var bare := await _dealt(step[0], step[3], step[4], spots, false)  # 덤이 없으면 (고치기 전) 가장자리 대장이 정말 약해진다
		assert_bool(range(1, spots.size(), 2).any(func(i: int) -> bool: return bare[i] < was[i])).is_true()
		print("[form-dmg] 화폭 넓게 %d 많이 %d → %d %d (난이도 %d): %s → %s (덤 없이 %s)" % [step[1], step[2], step[3], step[4], step[0], was, now, bare])
		for i in spots.size():
			assert_int(int(was[i])).is_greater(0)
			assert_int(int(now[i])).override_failure_message("난이도 %d 넓게 %d 많이 %d → 완성, %s %.0fpx: %d → %d" % [step[0], step[1], step[2], "대장" if i % 2 == 1 else "졸병", spots[i], was[i], now[i]]).is_greater_equal(int(was[i]))
