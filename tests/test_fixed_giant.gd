extends GdUnitTestSuite
## 고정 거대형 (FixedGiant, 명량 구루시마): 조류가 영웅을 밀고, 물때(큰 박자 시작)마다 뒤집히며,
## 정해진 포격을 친 뒤 open_time초 동안만 제대로 맞고 (그 밖엔 × closed_mult), 쓰러지면 조류를 거둔다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/myeongnyang_kurushima.tres")

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 300)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyAttack.clock = Callable()


func _giant() -> Array:
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	var d := FixedGiantData.new()
	d.current_speed = 70.0
	d.current_dir = Vector2.RIGHT
	d.open_after = PackedStringArray(["cannon"])
	d.open_time = 3.0
	d.closed_mult = 0.0
	return [b, FixedGiant.attach(b, sp, d)]


func test_current_pushes_hero_and_flips_on_beat() -> void:
	var r := _giant()
	var b: Enemy = r[0]
	var g: FixedGiant = r[1]
	g.tick(0.05)
	assert_vector(FixedGiant.drift(player)).is_equal(Vector2(70, 0))
	var bb := BossBigBeat.attach(b, BOSS.boss_feel.big_beat)
	bb.state = BossBigBeat.State.DOWN  # 물때가 실제로 시작됨 (started)
	g.tick(0.05)
	assert_vector(FixedGiant.drift(player)).is_equal(Vector2(-70, 0))
	g.tick(0.05)
	assert_vector(FixedGiant.drift(player)).is_equal(Vector2(-70, 0))  # 큰 박자 동안 한 번만
	bb.state = BossBigBeat.State.WAIT
	g.tick(0.05)
	bb.state = BossBigBeat.State.RUN  # 외침만 (예고 시작 전): 뒤집지 않음
	g.tick(0.05)
	assert_vector(FixedGiant.drift(player)).is_equal(Vector2(-70, 0))
	bb.state = BossBigBeat.State.DOWN
	g.tick(0.05)
	assert_vector(FixedGiant.drift(player)).is_equal(Vector2(70, 0))


func test_deck_opens_only_after_cannon_strike() -> void:
	var r := _giant()
	var b: Enemy = r[0]
	var g: FixedGiant = r[1]
	g.tick(0.05)
	assert_float(FixedGiant.mult(b)).is_equal(0.0)  # 뱃전이 높을 땐 안 맞음
	var cannon: EnemyAttackData = null
	for a: EnemyAttackData in BOSS.patterns:
		if a.resource_name == "cannon":
			cannon = a
	assert_object(cannon).is_not_null()
	b.attack.data = cannon
	b.attack._since_strike = 5.0
	g.tick(0.05)  # 아직 안 침
	assert_bool(g.is_open()).is_false()
	b.attack._since_strike = 0.0  # 막 쳤다
	g.tick(0.05)
	assert_bool(g.is_open()).is_true()
	assert_float(FixedGiant.mult(b)).is_equal(1.0)
	assert_int(int(b.get_meta(FixedGiant.OPENS, 0))).is_equal(1)
	for i in 30:
		b.attack._since_strike += 0.05
		g.tick(0.05)
	assert_float(g.sink_k).is_equal(1.0)  # 내려앉음 (그림)
	assert_float(FixedGiant.sink(b)).is_greater(0.0)
	for i in 40:
		b.attack._since_strike += 0.05
		g.tick(0.05)
	assert_bool(g.is_open()).is_false()  # 3초 뒤 다시 닫힘
	assert_float(FixedGiant.mult(b)).is_equal(0.0)


func test_other_attack_does_not_open_and_death_clears_current() -> void:
	var r := _giant()
	var b: Enemy = r[0]
	var g: FixedGiant = r[1]
	g.tick(0.05)
	b.attack.data = BOSS.patterns[0]  # 팔 휘두르기
	b.attack._since_strike = 0.0
	g.tick(0.05)
	assert_bool(g.is_open()).is_false()
	b.health.kill()
	g.tick(0.05)
	assert_bool(player.has_meta(FixedGiant.CURRENT)).is_false()
	assert_float(FixedGiant.mult(null)).is_equal(1.0)  # 고정 거대형이 아니면 1


## 부위 파괴 (GiantPart): 갈고리 팔은 팔 공격 중 맞은 피해가 쌓여 부서지고, 그 뒤 갈고리 공격이 목록에서 빠진다.
func test_hook_arm_breaks_and_hook_attack_is_gone() -> void:
	var r := _giant()
	var b: Enemy = r[0]
	var g: FixedGiant = r[1]
	g.data.part_attack = "hook"
	g.data.part_hp_frac = 0.1
	var hook: EnemyAttackData = null
	for a: EnemyAttackData in b.attack.patterns:
		if a.resource_name == "hook":
			hook = a
	assert_object(hook).is_not_null()
	GiantPart.on_damage(b, 9999)  # 팔이 안 나와 있으면 안 쌓임
	assert_float(g.part_dmg).is_equal(0.0)
	b.attack.data = hook
	b.attack.state = EnemyAttack.State.READY
	b.phase_invuln = 0.0
	assert_bool(b.attack.begin_windup(b.global_position, player)).is_true()
	assert_bool(GiantPart.exposed(g)).is_true()
	GiantPart.on_damage(b, int(b.health.max * 0.05))
	assert_bool(g.part_broken).is_false()
	GiantPart.on_damage(b, int(b.health.max * 0.06))
	assert_bool(g.part_broken).is_true()
	assert_int(int(b.get_meta(GiantPart.BROKEN, 0))).is_equal(1)
	b.attack.cancel()
	b.attack._chained = false
	GiantPart.tick(g)
	for a: EnemyAttackData in b.attack.patterns:
		assert_str(String(a.resource_name)).is_not_equal("hook")
	assert_int(b.attack.patterns.size()).is_greater(0)


## 움직이지 못하는 거인: 끼운 공격(부채 휘두르기)이 멀리 선 영웅에게 닿지 않으면 repick_after초 뒤 지금 거리로 다시 고른다.
func test_far_hero_makes_giant_repick() -> void:
	var r := _giant()
	var b: Enemy = r[0]
	var g: FixedGiant = r[1]
	var cone: EnemyAttackData = null
	for x: EnemyAttackData in b.attack.patterns:
		if x.kind == EnemyAttackData.Kind.CONE:
			cone = x
	assert_object(cone).is_not_null()
	b.attack.pick_by_range = true  # 게임에서는 BossStaging이 켠다 (BossFeelData.pick_by_range)
	b.attack.data = cone
	b.attack.state = EnemyAttack.State.READY
	player.global_position = Vector2(0, 700)  # 부채 닿는 거리(220) 밖
	for i in 70:
		g.tick(1.0 / 60.0)
	assert_object(b.attack.data).is_not_same(cone)
	assert_float(b.attack.data.trigger_range).is_greater_equal(700.0)


## 뱃칼 바로 밖(280px)에 선 영웅: 화포는 방금 친 종류, 갈고리는 다시 쓰기 기다림이라 뱃칼만 다시 골라 5~6초 서 있던 것 (진짜 판, 12-25).
func test_hero_just_beyond_the_blade_does_not_stall_the_giant() -> void:
	var r := _giant()
	var b: Enemy = r[0]
	var g: FixedGiant = r[1]
	var a := b.attack
	a.pick_by_range = true
	var by := {}
	for x: EnemyAttackData in a.patterns:
		by[x.kind] = x
	var cone: EnemyAttackData = by[EnemyAttackData.Kind.CONE]
	var cannon: EnemyAttackData = by[EnemyAttackData.Kind.SLAM]
	var hook: EnemyAttackData = by[EnemyAttackData.Kind.PULL]
	hook.reuse_after = 7.0
	a.last_kind = BossPatternPicker.shape_of(cannon)
	a.used_at[BossPatternPicker.key_of(hook)] = a.age
	a.data = cone
	a.state = EnemyAttack.State.READY
	player.global_position = b.global_position + Vector2(0, 280)
	for i in 70:
		g.tick(1.0 / 60.0)
	assert_object(a.data).override_failure_message("아직 닿지 않는 수를 끼고 있다").is_same(hook)


## 모든 패턴 밖이면 다시 고르지 않고 (되풀이 없음), repick_after 0 이하면 끔 (19.0 Codex).
func test_no_repick_when_nothing_reaches_or_off() -> void:
	var r := _giant()
	var b: Enemy = r[0]
	var g: FixedGiant = r[1]
	b.attack.pick_by_range = true
	var cur := b.attack.data
	b.attack.state = EnemyAttack.State.READY
	player.global_position = Vector2(0, FixedGiant._reach(b.attack) + 500.0)
	for i in 70:
		g.tick(1.0 / 60.0)
	assert_object(b.attack.data).is_same(cur)
	assert_float(g._far_left).is_equal(0.0)
	g.data.repick_after = 0.0
	player.global_position = Vector2(0, 700)
	g.tick(1.0 / 60.0)
	assert_float(g._far_left).is_equal(0.0)
