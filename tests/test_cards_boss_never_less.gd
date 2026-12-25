extends CardsV4Rig
## 네 영웅의 모든 보통 기술 패 (메인 12-25, 30): 장 수가 늘어도 대장 피해가 0장보다 줄지 않는다 (고르면 손해인 패 없음).
## 두 자리에서 본다: 대장 혼자, 졸병 셋 뒤의 대장 (겨눔이 졸병에게 갈 수 있다). 대장은 벌레·글자 고리를 0.25초에 떨쳐 낸다 (BossShake).
## 틱은 1/60초 그대로 두고 빨리 감는다.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const SLOTS: Array[StringName] = [&"tap", &"dash", &"charge", &"counter"]
const SPOTS := {"혼자": [], "졸병 뒤": [Vector2(75, 30), Vector2(95, -45), Vector2(60, 70)]}
const SECS := {&"tap": 3.0, &"dash": 3.6, &"charge": 3.0, &"counter": 3.0}
const FAST := 12

var _now := 100.0
var _fling := 0.0


func before_test() -> void:
	super()
	EnemyAttack.clock = func() -> float: return _now
	_fling = EnemyFlingData.get_default().chance
	EnemyFlingData.get_default().chance = 0.0  # 졸병이 우연히 날아가 대장을 치는 몫 (다섯에 한 번)은 패의 몫이 아니다
	SkillGrowthData.mode = 1
	SkillGrowthData.top_open = true
	Engine.physics_ticks_per_second = 60 * FAST
	Engine.max_physics_steps_per_frame = 64
	Engine.time_scale = FAST


func after_test() -> void:
	EnemyFlingData.get_default().chance = _fling
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = ProjectSettings.get_setting("physics/common/physics_ticks_per_second", 60)
	Engine.max_physics_steps_per_frame = ProjectSettings.get_setting("physics/common/max_physics_steps_per_frame", 8)
	EnemyAttack.clock = Callable()
	super()


## 넓게·많이 n장으로 한 번 낸 기술이 대장과 졸병에게 준 피해 [대장, 졸병].
func _deal(hero: HeroData, slot: StringName, id: StringName, n: int, minions: Array) -> Array[int]:
	enemies.clear()
	seed(7)
	VfxRng.seed_for_test(7)
	var rb := _build(hero, {id: n} if n > 0 else {})
	player.facing = Vector2.RIGHT
	player.set("_dash_start_pos", Vector2(-220, 0))
	var boss := _foe(Vector2(60, 0) if slot == &"dash" else Vector2(150, 0), BOSS)
	for at: Vector2 in minions:
		_foe(at, SOLDIER)
	var d := SkillGrowthData.get_default().scaled_def(rb.hero.kit.get(slot) as SkillDef)
	ctx.skill = d
	var run := d.cast(ctx, 1.0)
	for i in ceili(float(SECS[slot]) * 60.0):
		await get_tree().physics_frame
		_now += 1.0 / 60.0
		if run and not run.finished:
			run.tick(1.0 / 60.0)
		BossShake.tick(boss)
	var out: Array[int] = [int(boss.get_meta(&"raw")), 0]
	for e: Enemy in enemies.slice(1):
		out[1] += int(e.get_meta(&"raw"))
	for c in get_children():
		if c is DamageZone or c is SummonCritter or c is WaveRake or c is OrbitGlyphs or c is Projectile or c is PlumBuds or c is Enemy:
			c.free()
	player.free()
	return out


func _check(hero_id: String) -> void:
	var hero := load("res://data/heroes/%s.tres" % hero_id) as HeroData
	assert_bool(SkillRows.on(hero)).is_true()
	for slot in SLOTS:
		for spot: String in SPOTS:
			var bare: Array[int] = await _deal(hero, slot, &"", 0, SPOTS[spot])
			for u in hero.upgrade_pool.upgrades:
				if u.row == &"" or u.weight <= 0.0 or u.mods[0].target != slot:
					continue
				var line := [bare]
				for n: int in [1, 2, 4]:
					var got: Array[int] = await _deal(hero, slot, u.id, n, SPOTS[spot])
					line.append(got)
					assert_int(got[0]).override_failure_message("%s %s %s %d장: 대장 %d → %d" % [hero_id, u.id, spot, n, bare[0], got[0]]).is_greater_equal(bare[0])
				print("[대장 몫] %s %s %s 0·1·2·4장 [대장, 졸병] %s" % [hero_id, u.id, spot, line])


func test_yi_cards_never_cost_boss_damage() -> void:
	await _check(HEROES[0])


func test_gwanggaeto_cards_never_cost_boss_damage() -> void:
	await _check(HEROES[1])


func test_sejong_cards_never_cost_boss_damage() -> void:
	await _check(HEROES[2])


func test_saimdang_cards_never_cost_boss_damage() -> void:
	await _check(HEROES[3])
