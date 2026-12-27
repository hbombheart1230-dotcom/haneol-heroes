extends CardsV4Rig
## 다 채우고 변형을 고르기 전 (32, 사용자 12-27): 실제로 쳐서 여섯(여덟) 칸이 앞 장보다 덜 주지 않는지 잰다. 표 줄 [six-dealt].

const SLOTS: Array[StringName] = [&"tap", &"dash", &"charge", &"counter"]


func before_test() -> void:
	super()
	Engine.physics_ticks_per_second = 240  # 한 틀은 그대로 1/60초, 네 배 빨리 돌린다
	Engine.max_physics_steps_per_frame = 32
	Engine.time_scale = 4.0


func after_test() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	Engine.max_physics_steps_per_frame = 8
	super()


func _dealt(hero: HeroData, slot: StringName, wide: int, many: int, crowd: bool, base: bool) -> int:
	enemies.clear()
	var rb := _build(hero)
	for row: Array in [[&"wide", wide], [&"many", many]]:
		var u: UpgradeDef = rb.hero.upgrade_pool.upgrades.filter(func(x: UpgradeDef) -> bool: return x.row == row[0] and x.weight > 0.0 and x.mods[0].target == slot)[0]
		for i in int(row[1]):
			rb.apply(u)
	if base and FormSides.base_of(rb.hero, slot):
		rb.apply(FormSides.base_of(rb.hero, slot))
	for i in 24 if crowd else 0:
		_foe(Vector2.from_angle(TAU * i / 24.0 + 0.1) * (70.0 + 60.0 * (i % 4)), SOLDIER)
	if not crowd:
		_foe(Vector2(110, 0), BOSS)
	VfxRng.seed_for_test(3)
	FightRng.seed_run(3)
	var d := SkillGrowthData.get_default().scaled_def(rb.hero.kit.get(slot))
	ctx.skill = d
	var run := d.cast(ctx, 1.0)
	for i in 270:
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
		if c != player:
			c.queue_free()
	player.free()
	return sum


func _table(id: String) -> void:
	var hero := load("res://data/heroes/%s.tres" % id) as HeroData
	for mode in 2:
		SkillGrowthData.mode = mode
		var n := SkillRows.full()
		for slot in SLOTS:
			for crowd: bool in [true, false]:
				var w := await _dealt(hero, slot, n - 1, n, crowd, false)
				var m := await _dealt(hero, slot, n, n - 1, crowd, false)
				var six := await _dealt(hero, slot, n, n, crowd, false)
				var old := await _dealt(hero, slot, n, n, crowd, true)
				print("[six-dealt] %d %s %s %s 넓게 앞 %d · 많이 앞 %d → 다 참 %d (×%.2f ×%.2f) 예전 완성 %d" % [mode, id, slot, "떼" if crowd else "대장", w, m, six, float(six) / maxi(w, 1), float(six) / maxi(m, 1), old])


@warning_ignore("unused_parameter")
func test_yi(timeout := 900000) -> void:
	await _table("yi_sun_sin")


@warning_ignore("unused_parameter")
func test_gw(timeout := 900000) -> void:
	await _table("gwanggaeto")


@warning_ignore("unused_parameter")
func test_se(timeout := 900000) -> void:
	await _table("sejong")


@warning_ignore("unused_parameter")
func test_sa(timeout := 900000) -> void:
	await _table("shin_saimdang")
