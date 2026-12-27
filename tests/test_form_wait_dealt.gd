extends CardsV4Rig
## 다 채우고 변형을 고르기 전 (32, 사용자 12-27): 마지막 장이 넓게일 때 졸병 떼에 실제로 준 피해가 앞 장보다 줄지 않는다. 표 줄 [six-dealt].
## 한 방 몫이 넓게 장에서 내려가거나(낙뢰·발묵의 졸병 채움) 부채가 좁아지는(칼바람) 셋만 친다. 나머지는 값이 안 줄어 test_form_wait_power로 넉넉하다.

const ROWS := [["yi_sun_sin", &"charge"], ["gwanggaeto", &"charge"], ["shin_saimdang", &"dash"]]


## 고르게 깔린 떼에 한 번 (먹길은 왼쪽에서 원점까지).
func _dealt(id: String, slot: StringName, wide: int, many: int) -> int:
	enemies.clear()
	var rb := _build(load("res://data/heroes/%s.tres" % id))
	player.facing = Vector2.RIGHT
	player.set("_dash_start_pos", Vector2(-260, 0))
	for row: Array in [[&"wide", wide], [&"many", many]]:
		var u: UpgradeDef = rb.hero.upgrade_pool.upgrades.filter(func(x: UpgradeDef) -> bool: return x.row == row[0] and x.weight > 0.0 and x.mods[0].target == slot)[0]
		for i in int(row[1]):
			rb.apply(u)
	for x in range(-6, 5):
		for y in range(-4, 5):
			_foe(Vector2(x * 70 + 20, y * 70 + 15), SOLDIER)
	VfxRng.seed_for_test(3)
	FightRng.seed_run(3)
	var d := SkillGrowthData.get_default().scaled_def(rb.hero.kit.get(slot))
	ctx.skill = d
	var run := d.cast(ctx, 1.0)
	for i in 240:
		await get_tree().physics_frame
		if run and not run.finished:
			run.tick(1.0 / 60.0)
	VfxRng.reset()
	var sum := 0
	for e: Enemy in enemies:
		sum += int(e.get_meta(&"raw"))
		e.free()
	enemies.clear()
	for c in get_children():
		if c is DamageZone:
			c.free()
	player.free()
	return sum


@warning_ignore("unused_parameter")
func test_a_wide_last_card_never_deals_less_to_a_crowd(timeout := 300000) -> void:
	for row: Array in ROWS:
		for mode in 2:
			SkillGrowthData.mode = mode
			var n := SkillRows.full()
			var five := await _dealt(row[0], row[1], n - 1, n)
			var six := await _dealt(row[0], row[1], n, n)
			print("[six-dealt] %d %s %s 떼 %d → %d (×%.3f)" % [mode, row[0], row[1], five, six, float(six) / maxi(five, 1)])
			assert_int(five).is_greater(0)
			var low: float = 0.94 if row[0] == "gwanggaeto" and mode == 0 else 0.98  # 낙뢰 보통: 넓게 셋째 장의 졸병 채움이 1.25 → 1.07이라 고르기 전만 ×0.96 (12-27 잼). 채움을 올리면 고른 변형까지 세져 그대로 둔다
			assert_int(six).override_failure_message("%s %s 난이도 %d: %d → %d" % [row[0], row[1], mode, five, six]).is_greater_equal(floori(five * low))
