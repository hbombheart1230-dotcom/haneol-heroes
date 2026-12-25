extends GdUnitTestSuite
## 순신 형 고르기 + 갈래 잠금 (사용자 12-13 '추천' 1+2): FormPick·BranchLock·새 형 동작·패 화면 줄.

const HERO := preload("res://data/heroes/yi_sun_sin.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")

var rules: UpgradeFormsData
var keep := {}
var player: Player
var enemies: Array = []
var ctx: SkillContext


func before_test() -> void:
	rules = UpgradeFormsData.get_default()
	keep = {"forms_on": rules.forms_on, "lock_on": rules.lock_on, "lock_at": rules.lock_at, "lock_weight": rules.lock_weight,
		"lock_lifts_cap": rules.lock_lifts_cap}
	rules.forms_on = true
	rules.lock_on = true
	enemies = []
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	ctx = SkillContext.new()
	ctx.player = player
	ctx.world = self
	ctx.projectile_scene = PROJECTILE_SCENE
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return enemies


func after_test() -> void:
	for k in keep:
		rules.set(k, keep[k])
	for c in get_children():
		if c is YiWaterPath or c is Projectile or c is DamageZone:
			remove_child(c)
			c.free()


func _enemy_at(pos: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = pos
	enemies.append(e)
	return e


func _rng() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	return r


func test_every_skill_has_two_forms_with_distinct_targets() -> void:
	var pool := HERO.major_pool
	for slot in [&"tap", &"dash", &"charge", &"counter"]:
		var forms := pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.form_of == slot)
		assert_int(forms.size()).is_equal(2)  # 패 v4: 기술마다 큰 변형 둘 (해룡참 거듭 베기·검기 폭풍, 파도격 되짚어 베기·물살, 칼바람 외줄기·세 갈래, 울돌목 이어 베기·사방 검기)
		for u: UpgradeDef in forms:
			assert_int(u.max_stacks).is_equal(1)
			for m in u.mods:
				assert_str(String(m.target)).is_equal(String(slot))
				assert_bool(m.property in HERO.kit.get(slot)).is_true()


func test_trail_form_leaves_a_path_that_later_dashes_strike() -> void:
	var s: PadoSkill = HERO.kit.dash.duplicate()
	player.facing = Vector2.RIGHT
	s.cast(ctx, 0.0)
	assert_int(get_children().filter(func(c: Node) -> bool: return c is YiWaterPath).size()).is_equal(0)
	s.leave_path_time = 4.0
	s.cast(ctx, 0.0)
	assert_int(get_children().filter(func(c: Node) -> bool: return c is YiWaterPath).size()).is_equal(1)
	var e := _enemy_at(Vector2(200, 0))  # 남은 물길 위
	player.facing = Vector2.DOWN  # 다음 파도격은 다른 쪽으로
	var hp0: int = e.health.current
	s.cast(ctx, 0.0)
	assert_int(e.health.current).is_less(hp0)


func test_storm_sign_fires_counter_blades_from_haeryong() -> void:
	var p := Player.new()
	p.hero = HERO
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(auto_free(p))
	ctx.player = p
	var s: HaeryongSkill = HERO.kit.tap.duplicate()
	assert_int(s.storm_blades(ctx)).is_equal(0)
	s.finish_blades = 8
	s.storm_every = 1  # (세 번에 한 번은 test_yi_three_cards)
	assert_int(s.storm_blades(ctx)).is_equal(8)
	assert_int(s.storm_blades(ctx)).is_equal(0)  # 같은 마무리를 메아리가 다시 써도 한 번만


func test_storm_blades_are_not_eight_identical_strokes() -> void:
	var seen := {}
	for v in CounterSlashSkill.UNEVEN:
		assert_float(v.w).is_less_equal(1.0)  # 맞는 끝 안
		seen[v] = true
	assert_int(seen.size()).is_equal(CounterSlashSkill.UNEVEN.size())
	var sizes := {}
	for v in CounterSlashSkill.UNEVEN:
		sizes[snappedf(v.y, 0.01)] = true
	assert_int(sizes.size()).is_greater_equal(6)
