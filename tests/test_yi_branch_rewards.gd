extends GdUnitTestSuite
## 순신 갈래 변형 (카드 개편 4a, 메인 12-08 계획대로): 물결 = 해일검기 물길 + 파도격이 그 길을 따라 다시 침,
## 칼 = 4타 마무리(해룡참) 뒤 반격의 순간이동 벰 (12-13부터 큰 변형 형 '이어 베기'), 칼 갈래 간판 = 검기 폭풍.

const HERO := preload("res://data/heroes/yi_sun_sin.tres")
## 예전 해일 물결 (12-08 칼바람 뒤로는 원정 도움 순신만 씀). 물결·조준 길 규칙은 이것으로 잰다.
const WAVE := preload("res://data/heroes/yi_sun_sin_haeil_wave.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")

var player: Player
var enemies: Array = []
var ctx: SkillContext


func before_test() -> void:
	enemies = []
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.global_position = Vector2.ZERO
	ctx = SkillContext.new()
	ctx.player = player
	ctx.world = self
	ctx.projectile_scene = PROJECTILE_SCENE
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return enemies


func after_test() -> void:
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


func _paths() -> Array:
	return get_children().filter(func(c: Node) -> bool: return c is YiWaterPath and not c.is_queued_for_deletion())


func test_both_branches_have_their_reward_card() -> void:
	var pool := HERO.upgrade_pool
	var want := {&"wave": [&"charge", &"path_time"], &"blade": [&"tap", &"finish_blades"]}  # 12-13: 이어 베기는 형으로, 칼 갈래는 검기 폭풍 (6장)
	for br in pool.branches:
		assert_object(br.reward).is_not_null()
		assert_str(String(br.reward.branch)).is_equal(String(br.id))
		assert_int(br.reward.max_stacks).is_equal(1)
		var m: StatMod = br.reward.mods[0]
		assert_str(String(m.target)).is_equal(String(want[br.id][0]))
		assert_str(String(m.property)).is_equal(String(want[br.id][1]))
		assert_float(m.value).is_greater(0.0)
	# 바꾸는 속성이 기술에 있고 기본은 꺼짐
	assert_float(HERO.kit.charge.get(&"path_time")).is_equal(0.0)
	assert_float(HERO.kit.tap.get(&"counter_follow_ratio")).is_equal(0.0)
	assert_int(HERO.kit.tap.get(&"finish_blades")).is_equal(0)
	assert_object((HERO.kit.charge as BladeStormSkill).path_tex).is_null()  # 12-18 '칼질 우선' 되짚어 베기: 남는 물길 그림 없음 (판정만)


func test_haeil_leaves_a_path_only_with_the_card() -> void:
	var s: HaeilSkill = WAVE.duplicate()  # 예전 물결의 물길 규칙
	s.cut = null
	s.full_back = 0
	s.cast(ctx, 1.0)
	assert_int(_paths().size()).is_equal(0)
	s.path_time = 2.0
	s.cast(ctx, 1.0)
	assert_int(_paths().size()).is_equal(1)
	var w: YiWaterPath = _paths()[0]
	assert_float(w.a.distance_to(Vector2.ZERO)).is_less(1.0)
	assert_float(w.a.distance_to(w.b)).is_equal_approx(s.aim_length(1.0), 1.0)
	for i in 125:  # 2초 지나면 사라짐 (게임 시간)
		w._physics_process(1.0 / 60.0)
	assert_bool(w.is_queued_for_deletion()).is_true()


func test_pado_strikes_along_a_left_path() -> void:
	var e := _enemy_at(Vector2(0, 300))  # 파도격 길(오른쪽) 밖, 물길 위
	YiWaterPath.leave(ctx, Vector2(0, 150), Vector2(0, 450), 100.0, 3.0, null)
	var s: PadoSkill = HERO.kit.dash.duplicate()
	player.facing = Vector2.RIGHT
	var hp0: int = e.health.current
	var run := s.cast(ctx, 0.0)
	assert_int(e.health.current).is_less(hp0)
	assert_int(run.hits).is_greater_equal(1)
	# 물길이 없으면 그 적은 안 맞는다
	for w in _paths():
		remove_child(w)
		w.free()
	var hp1: int = e.health.current
	s.cast(ctx, 0.0)
	assert_int(e.health.current).is_equal(hp1)


func test_follow_cuts_use_counter_fan_and_keep_its_damage() -> void:
	var c: CounterSlashSkill = HERO.kit.counter.duplicate()
	var dmg0 := c.damage
	var e := _enemy_at(Vector2(60, 0))
	var hp0: int = e.health.current
	var n := c.follow_cuts(ctx, 0.6)
	assert_int(n).is_equal(1)
	assert_int(e.health.current).is_less(hp0)
	assert_int(c.damage).is_equal(dmg0)  # 반격 자신의 피해는 그대로
	var round_fan: CounterSlashSkill = HERO.kit.counter.duplicate()
	round_fan.cone_deg = 0.0
	assert_int(round_fan.follow_cuts(ctx, 0.6)).is_equal(0)


func test_finisher_follow_needs_the_card_and_a_caster() -> void:
	var s: HaeryongSkill = HERO.kit.tap.duplicate()
	assert_bool(s.counter_follow(ctx)).is_false()  # 패 없음
	s.counter_follow_ratio = 0.6
	assert_bool(s.counter_follow(ctx)).is_false()  # SkillCaster 없는 몸 (집 소환 등)


## 검토 12-08: 길이 겹쳐도 한 번의 파도격에 한 적은 한 번, 남의 물길은 따라 치지 않는다.
func test_overlapping_paths_hit_once_and_only_own_paths() -> void:
	var e := _enemy_at(Vector2(0, 300))
	YiWaterPath.leave(ctx, Vector2(0, 150), Vector2(0, 450), 100.0, 3.0, null)
	YiWaterPath.leave(ctx, Vector2(0, 160), Vector2(0, 460), 100.0, 3.0, null)
	assert_int(YiWaterPath.strike_all(ctx, 7, null)).is_equal(1)
	var other := SkillContext.new()
	other.player = auto_free(Player.new())
	add_child(other.player)
	other.world = self
	other.enemy_source = func() -> Array: return enemies
	assert_int(YiWaterPath.strike_all(other, 7, null)).is_equal(0)
	assert_bool(is_instance_valid(e)).is_true()
