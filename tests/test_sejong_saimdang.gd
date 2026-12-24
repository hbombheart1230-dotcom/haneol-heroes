extends GdUnitTestSuite
## 세 번째·네 번째 영웅: 세종(글자·별·시간), 사임당(소환·먹·화폭). 공통: 느려짐, 글자 고리, 소환물.

const SJ := preload("res://data/heroes/sejong.tres")
const SA := preload("res://data/heroes/shin_saimdang.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const HEAVY := preload("res://data/enemies/heavy.tres")
const DT := 1.0 / 60.0

var player: Player
var enemies: Array = []
var ctx: SkillContext


func before_test() -> void:
	enemies = []
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = SJ
	add_child(player)
	player.global_position = Vector2.ZERO
	ctx = SkillContext.new()
	ctx.player = player
	ctx.world = self
	ctx.projectile_scene = PROJECTILE_SCENE
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return enemies


func after_test() -> void:
	EnemyAttack.clock = Callable()  # 매화 쉬는 시간 시험이 바꾼 시계
	for c in get_children():
		if c is DamageZone or c is Projectile or c is OrbitGlyphs or c is SummonCritter:
			remove_child(c)
			c.free()
	EnemyAttack.active_windups = 0


func _enemy_at(pos: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = HEAVY
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = pos
	enemies.append(e)
	return e


## 박자 타격 (WaveRake: 성좌진 별빛·매화 꽃잎)을 다 끝날 때까지 돌린다.
func _rake_out(frames: int = 60) -> void:
	for i in frames:
		for n in get_children():
			if n is WaveRake and not n.is_queued_for_deletion():
				(n as WaveRake)._physics_process(DT)


func _of(t: Variant) -> Array:
	return get_children().filter(func(c: Node) -> bool: return is_instance_of(c, t))


# --- 공통 ---

func test_slow_reduces_enemy_speed_then_wears_off() -> void:
	var e := _enemy_at(Vector2(200, 0))
	e.target = player
	var v0 := e.compute_velocity([]).length()
	e.slow(0.3, 0.5)
	assert_float(e.compute_velocity([]).length()).is_equal_approx(v0 * 0.3, 0.01)
	for i in 40:
		e._physics_process(DT)
	assert_float(e.speed_scale()).is_equal(1.0)


func test_both_heroes_are_complete_and_playable() -> void:
	for h in [SJ, SA]:
		assert_bool(h.playable).is_true()
		assert_object(h.kit.tap).is_not_null()
		assert_object(h.kit.counter).is_not_null()
		assert_int(h.upgrade_pool.upgrades.size()).is_greater_equal(15 if h == SJ else 14)  # 세종: 번지는 글자 (2026-12-03)
		assert_int(h.major_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.weight > 0.0).size()).is_greater_equal(8 if h == SJ else 4)  # 패 v4: 기술마다 변형 둘 (없앤 두 겹 고리는 weight 0으로 남음)
	var b := RunBuild.new()
	for h in [SJ, SA]:
		player.hero = h
		b.begin(player, null, null)
		for pool in [h.upgrade_pool, h.major_pool]:
			for u in (pool as UpgradePool).upgrades:
				for m in u.mods:
					assert_bool(m.property in b.target_of(m.target)).override_failure_message("%s.%s" % [m.target, m.property]).is_true()


# --- 세종 ---

func test_jeongeum_orbit_hits_each_enemy_on_interval() -> void:
	var s: JeongeumSkill = SJ.kit.tap.duplicate()
	var e := _enemy_at(Vector2(s.radius, 0))
	s.cast(ctx, 0.0)
	var rings := _of(OrbitGlyphs).filter(func(o: OrbitGlyphs) -> bool: return not o.show_only)  # 띠 줄(보이기만)은 빼고 (12-18)
	assert_int(rings.size()).is_equal(1)
	var o: OrbitGlyphs = rings[0]
	for i in 90:
		o._physics_process(DT)
	assert_int(o.hits).is_between(1, 4)  # 0.5초 간격 제한
	assert_int(e.health.current).is_less(e.health.max)
	s.outer_radius = 190.0
	s.cast(ctx, 0.0)
	assert_int(_of(OrbitGlyphs).filter(func(o: OrbitGlyphs) -> bool: return not o.show_only).size()).is_equal(3)


func test_meteor_falls_after_delay_and_stuns() -> void:
	var s: MeteorSkill = SJ.kit.dash.duplicate()
	var e := _enemy_at(Vector2(60, 0))
	var run := s.cast(ctx, 0.0)
	assert_int(e.health.current).is_equal(e.health.max)
	for i in 20:
		run.tick(DT)
	_rake_out()  # 본 충격 + 여진 (BeatHits), 총 피해는 그대로
	assert_int(e.health.current).is_equal(e.health.max - s.damage)
	assert_bool(e.is_stunned()).is_true()


func test_constellation_star_count_and_lines() -> void:
	var s: ConstellationSkill = SJ.kit.charge.duplicate()
	assert_int(s.star_count(0.0)).is_equal(s.min_stars)
	assert_int(s.star_count(1.0)).is_equal(s.max_stars)
	player.facing = Vector2.RIGHT
	var pts := s.star_points(Vector2.ZERO, Vector2.RIGHT, 5)
	var e := _enemy_at(pts[0] * 0.5)  # 첫 선 위
	var run := s.cast(ctx, 0.5)
	assert_int(run.hits).is_greater_equal(1)
	_rake_out()
	assert_int(e.health.current).is_less(e.health.max)


func test_sundial_slows_and_major_freezes() -> void:
	var s: SundialSkill = SJ.kit.counter.duplicate()
	var e := _enemy_at(Vector2(200, 0))
	s.cast(ctx, 0.0)
	assert_float(e.speed_scale()).is_less(1.0)
	assert_bool(e.is_stunned()).is_false()
	s.freeze_time = 0.8
	s.cast(ctx, 0.0)
	assert_bool(e.is_stunned()).is_true()


# --- 사임당 ---

func test_critters_summon_and_bite() -> void:
	player.hero = SA
	var s: CritterSkill = SA.kit.tap.duplicate()
	var e := _enemy_at(Vector2(120, 0))
	s.cast(ctx, 0.0)
	var cs := _of(SummonCritter)
	assert_int(cs.size()).is_equal(s.count)
	for i in 120:
		for c in cs:
			(c as SummonCritter)._physics_process(DT)
	assert_int(e.health.current).is_less(e.health.max)
	var still := _of(SummonCritter).filter(func(c: Node) -> bool: return not c.is_queued_for_deletion()).size()  # 횟수를 다 문 것은 사라졌다
	s.extra_butterflies = 3
	s.cast(ctx, 0.0)  # 한꺼번에 max_alive마리까지만 (오래된 것부터 사라짐, 사용자 9e19cfb "나비 사기")
	var alive := _of(SummonCritter).filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())
	assert_int(alive.size()).is_equal(mini(s.count + 3, s.max_alive) if s.max_alive > 0 else still + s.count + 3)


func test_ink_bleed_lays_slowing_zones_on_dash_path() -> void:
	var s: InkBleedSkill = SA.kit.dash.duplicate()
	player.request_dash(Vector2.RIGHT)
	player.global_position = Vector2(300, 0)
	var e := _enemy_at(Vector2(150, 0))
	s.cast(ctx, 0.0)
	var zones := _of(DamageZone)
	assert_int(zones.size()).is_greater_equal(2)
	for z in zones:
		(z as DamageZone)._physics_process(DT)
	assert_float(e.speed_scale()).is_less(1.0)


func test_canvas_traps_then_damages() -> void:
	var s: CanvasSkill = SA.kit.charge.duplicate()
	var e := _enemy_at(Vector2(150, 0))
	var far := _enemy_at(Vector2(400, 0))
	var run := s.cast(ctx, 0.0)
	assert_bool(e.is_stunned()).is_true()
	assert_bool(far.is_stunned()).is_false()
	for i in ceili((s.delay + 0.15) / DT):  # 마지막 쾅까지 (delay, 2026-12-04 0.6→0.84)
		run.tick(DT)
		for n in get_children():  # 조이는 타 (WaveRake)
			if n is WaveRake:
				(n as WaveRake)._physics_process(DT)
	assert_int(e.health.current).is_equal(e.health.max - s.damage)
	assert_float(s.radius_for(1.0)).is_equal(s.max_radius)


func test_plum_blossom_heals_and_hits() -> void:
	var s: PlumBlossomSkill = SA.kit.counter.duplicate()
	s.heal_big_only = false  # 회복 경로만 본다 (조건은 test_plum_heals_only_after_a_big_dodge_every_4s)
	s.heal_cooldown = 0.0
	player.health.current = 40
	var e := _enemy_at(Vector2(100, 0))
	s.cast(ctx, 0.0)
	assert_int(player.health.current).is_equal(40 + s.heal)
	_rake_out()  # 꽃잎 여러 번 (BeatHits), 총 피해는 그대로
	assert_int(e.health.current).is_equal(e.health.max - s.damage)
	var healed: Array = []
	player.health.healed.connect(func(_en: Node, _t: int, _a: int, _i: int, _m: float, applied: int) -> void: healed.append(applied))
	s.cast(ctx, 0.0)
	assert_array(healed).is_equal([s.heal])  # Health.heal을 거친다 (회복 신호 — 셈·연출이 함께)


## 보통 난이도 6번 (사용자 2026-12-02): 매화는 큰 한 방 대상 공격을 막 피했을 때만, 4초에 한 번만 채운다 (회복량은 그대로).
func test_plum_heals_only_after_a_big_dodge_every_4s() -> void:
	var t := [100.0]
	EnemyAttack.clock = func() -> float: return t[0]
	var s: PlumBlossomSkill = SA.kit.counter
	assert_bool(s.heal_big_only).is_true()
	assert_float(s.heal_cooldown).is_equal_approx(4.0, 0.001)
	player.health.current = 40
	player.register_evade()  # 작은 공격 회피
	s.cast(ctx, 0.0)
	assert_int(player.health.current).is_equal(40)  # 안 채움
	player.register_evade(true)  # 큰 한 방 회피
	s.cast(ctx, 0.0)
	assert_int(player.health.current).is_equal(40 + s.heal)
	t[0] += 2.0
	player.register_evade(true)
	s.cast(ctx, 0.0)
	assert_int(player.health.current).is_equal(40 + s.heal)  # 4초 안: 안 채움
	t[0] += 2.5
	player.register_evade(true)
	s.cast(ctx, 0.0)
	assert_int(player.health.current).is_equal(40 + s.heal * 2)
	t[0] += 5.0
	player.register_evade()  # 마지막 회피가 작은 공격이면 쉬는 시간이 지나도 안 채움
	s.cast(ctx, 0.0)
	assert_int(player.health.current).is_equal(40 + s.heal * 2)
	EnemyAttack.clock = Callable()


## 같은 내닫기에서 큰 공격과 화살을 함께 피해도 큰 회피는 남는다 (독립 검토 8cd7cd3f). 매화가 한 번 채우면 꺼진다.
func test_small_dodge_in_the_same_dash_keeps_the_big_dodge() -> void:
	player.last_evade_big = false
	player.register_evade(true)
	player.register_evade()  # 같은 내닫기의 화살
	assert_bool(player.last_evade_big).is_true()
	var s: PlumBlossomSkill = SA.kit.counter.duplicate()
	s.heal_cooldown = 0.0
	player.health.current = 40
	s.cast(ctx, 0.0)
	assert_int(player.health.current).is_equal(40 + s.heal)
	assert_bool(player.last_evade_big).is_false()  # 큰 회피 한 번에 한 번만


## 큰 한 방 대상 공격을 피하면 Player가 기억한다 (EnemyAttack.is_big_hit → register_evade(true)). 사격·작은 공격은 아님.
func test_big_hit_attacks_are_marked_big() -> void:
	var big := EnemyAttackData.new()
	big.kind = EnemyAttackData.Kind.CHARGE
	big.damage = 25
	var small := big.duplicate() as EnemyAttackData
	small.damage = 12
	var shot := big.duplicate() as EnemyAttackData
	shot.kind = EnemyAttackData.Kind.SHOOT
	assert_bool(BigHit.is_big(big)).is_true()
	assert_bool(BigHit.is_big(small)).is_false()
	assert_bool(BigHit.is_big(shot)).is_false()
