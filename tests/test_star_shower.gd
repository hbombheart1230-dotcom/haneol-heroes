extends GdUnitTestSuite
## 세종 4번 성좌진 · 별자리 유성우 (StarShower, 사용자 고른 안 A): 별마다 유성, 다 모으면 큰 별.
## 테스터 "다 모아도 효과가 아쉬움" — 다 모음이 반 모음보다 확실히 세야 한다 (예전엔 둘 다 24마리 중 3마리).

const HERO := "res://data/heroes/sejong.tres"
const SOLDIER := "res://data/enemies/waegun_soldier.tres"
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const DT := 1.0 / 60.0


func after_test() -> void:
	BossSim.reset_globals()


## 앞 무리 24마리에 한 번 쏜다 (test_sejong_charge_report와 같은 판). [맞은 적 수, 준 피해, 적 목록].
func _cast(c: float, s: int, shower := true) -> Array:
	BossSim.reset_globals()
	seed(s)
	var kept := {}
	for n in get_children():
		kept[n] = true
	var hero := ResourceLoader.load(HERO, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData
	(hero.kit.charge as ConstellationSkill).shower = shower
	var p := Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = hero
	add_child(p)
	p.set_physics_process(false)
	p.facing = Vector2.RIGHT
	var list: Array = []
	var d := (ResourceLoader.load(SOLDIER, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData).duplicate() as EnemyData
	d.max_hp = 100000
	for i in 24:
		var e: Enemy = ENEMY_SCENE.instantiate()
		e.data = d
		e.target = p
		add_child(e)
		e.set_physics_process(false)
		e.global_position = Vector2(randf_range(60.0, 620.0), randf_range(-300.0, 300.0))
		list.append(e)
	var caster := SkillCaster.new()
	caster.player = p
	caster.kit = hero.kit
	caster.projectile_scene = PROJECTILE_SCENE
	caster.world = self
	caster.hit_stop_enabled = false
	caster.enemy_source = func() -> Array: return list
	add_child(caster)
	caster.set_physics_process(false)
	caster.cast(SkillCaster.Slot.CHARGE, c)
	for i in 150:
		caster.tick(DT, i * DT)
		for n in get_children():
			if n is WaveRake:
				(n as WaveRake)._physics_process(DT)
	var hit := 0
	var dmg := 0
	for e in list:
		var lost: int = e.health.max - e.health.current
		hit += 1 if lost > 0 else 0
		dmg += lost
	for n in get_children():
		if not kept.has(n):
			n.queue_free()
	await get_tree().process_frame
	return [hit, dmg]


func _avg(c: float, shower := true) -> Vector2:
	var r := Vector2.ZERO
	for s in [5, 17, 29]:
		var a: Array = await _cast(c, s, shower)
		r += Vector2(a[0], a[1]) / 3.0
	return r


func test_full_charge_clearly_beats_half() -> void:
	var half := await _avg(0.5)
	var full := await _avg(1.0)
	var old_full := await _avg(1.0, false)
	print("[star-shower] half %.1f hit %.0f dmg · full %.1f hit %.0f dmg · old full %.1f hit %.0f dmg" % [half.x, half.y, full.x, full.y, old_full.x, old_full.y])
	assert_float(full.x).is_greater_equal(half.x + 3.0)  # 다 모으면 별 둘 더 + 큰 별
	assert_float(full.y).is_greater_equal(half.y * 1.5)
	assert_float(full.x).is_greater_equal(old_full.x * 2.0)  # 예전 다 모음(3마리)보다 확실히 많이


## 큰 별은 다 모았을 때만, 유성은 별자리 하나에서 적마다 한 번 (큰 별은 따로 한 번).
func test_core_only_on_full_and_meteors_hit_once() -> void:
	var sk := (load(HERO) as HeroData).kit.charge.duplicate() as ConstellationSkill
	assert_bool(sk.shower).is_true()
	assert_bool(sk._is_full(1.0)).is_true()
	assert_bool(sk._is_full(0.5)).is_false()
	var ctx := SkillContext.new()
	ctx.skill = sk
	var sh := StarShower.new(sk, ctx)
	sh.add_star(Vector2.ZERO, 0)
	sh.add_star(Vector2(10, 0), 1)
	assert_bool(sh.done()).is_false()
	sh.tick(sk.fall_delay + 0.01)
	assert_bool(sh.done()).is_true()
	sh.add_core(Vector2.ZERO)
	sh.tick(sk.fall_delay)
	assert_bool(sh.done()).is_false()  # 큰 별은 유성들보다 늦게
	sh.tick(sk.core_delay + 0.01)
	assert_bool(sh.done()).is_true()


## 값은 데이터: 큰 별이 유성보다 크고 세다, 붉은 인주 색(적 위험 전용)은 쓰지 않는다.
func test_values_are_data_and_not_seal_red() -> void:
	var sk := (load(HERO) as HeroData).kit.charge as ConstellationSkill
	assert_float(sk.core_radius_mult).is_greater(1.0)
	assert_float(sk.core_damage_mult).is_greater(sk.shower_damage_mult)
	assert_object(sk.fall_art).is_not_null()
	assert_object(sk.shower_vfx).is_not_null()
	var c: Color = sk.fx_color
	assert_bool(c.r > 0.8 and c.g > 0.6).override_failure_message("금빛이어야: %s" % c).is_true()
	assert_int(SkillGrowthData.get_default().hit_props.count("splash_radius")).is_equal(1)  # 유성 반경도 강화 단계 따라 큼
