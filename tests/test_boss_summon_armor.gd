extends GdUnitTestSuite
## 사임당 알에서 깬 벌레 (BranchRuleEgg, SkillContext.summon): 틀 우두머리 갑옷(×armor·check_armor) 없이 제 몫으로 문다 (26 그대로 — 12-24).
## 함께 싸우기로 불려 온 영웅은 이 길을 쓰지 않는다 (test_ally_same_hits). 영웅 자신의 기술은 갑옷 그대로. 그로기 동안은 groggy_mult, 한 대가 커도 그로기 상한(groggy_cap) 안에서 일찍 끝난다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")

var player: Player
var sp: EnemySpawner
var now := 100.0


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 150)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	now = 100.0
	EnemyAttack.clock = func() -> float: return now


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyAttack.clock = Callable()


func _boss() -> Enemy:
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	b.target = player
	b.poise.gauge_max = 1.0e6  # 맞음으로 무력화가 열리지 않게
	EnemyDamage.update_mult(b)  # 틀 갑옷 배율을 처음부터 (평소엔 틱이 건다)
	return b


func _ctx(summon: bool) -> SkillContext:
	var c := SkillContext.new()
	c.player = player
	c.hit_stop_enabled = false
	c.summon = summon
	return c


func _lost(b: Enemy, c: SkillContext, dmg: int) -> int:
	var hp0 := b.health.current
	c.hit(b, dmg, false)
	return hp0 - b.health.current


func test_summon_hit_ignores_armor_hero_hit_keeps_it() -> void:
	var b := _boss()
	var f := BossFrame.of(b)
	var hero := _lost(b, _ctx(false), 400)
	var summon := _lost(b, _ctx(true), 400)
	assert_float(float(hero) / summon).is_equal_approx(f.armor, 0.03)
	assert_bool(b.has_meta(BossFrame.SUMMON)).is_false()  # 표시는 그 피해 동안만
	assert_int(_lost(b, _ctx(false), 400)).is_equal(hero)  # 영웅 자신의 다음 타는 다시 갑옷


## 진짜 알 길: 고른 사임당의 알에서 깬 벌레가 대장을 무는 피해가 26과 같다 (갑옷 없는 몫). 부르기를 고치다 바뀌면 여기서 걸린다.
func test_hatched_critter_bites_bosses_without_armor_like_build_26() -> void:
	var b := _boss()
	var f := BossFrame.of(b)
	var c := BranchRuleEgg.hatch_ctx(_ctx(false), CritterSkill.new())
	c.skill = null  # 물기 피해만 (그림·짝 없이)
	assert_bool(c.summon).is_true()
	assert_int(_lost(b, c, 400)).is_equal(roundi(400 * BossFrame.guard(b, f)))


func test_summon_projectile_marks_only_during_hit() -> void:
	var b := _boss()
	var hb := b.get_node("HurtBox2D") as HurtBox2D
	var p := preload("res://scenes/projectile.tscn").instantiate() as Projectile
	p.damage = 400
	p.set_meta(BossFrame.SUMMON, true)
	add_child(p)
	var hp0 := b.health.current
	p._on_area_entered(hb)
	var hero_like := roundi(400 * BossFrame.of(b).armor)
	assert_int(hp0 - b.health.current).is_greater(hero_like * 2)
	assert_bool(b.has_meta(BossFrame.SUMMON)).is_false()
	if is_instance_valid(p):
		p.free()


func test_summon_in_groggy_stays_within_cap_and_ends_early() -> void:
	var b := _boss()
	var f := BossFrame.of(b)
	var bb := BossBigBeat.attach(b, b.data.boss_feel.big_beat)
	b.health.current = int(b.health.max * 0.69)
	bb.tick(0.05)
	assert_bool(BossBreakCheck.checking(b)).is_true()
	BossBreak.open(b)
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_true()
	var hp0 := b.health.current
	_ctx(true).hit(b, 100000, false)
	assert_float(float(hp0 - b.health.current)).is_less_equal(f.groggy_cap * b.health.max + 1.0)
	assert_float(float(hp0 - b.health.current)).is_greater(0.0)
	assert_bool(BossBreak.broken(b)).is_false()  # 상한에 닿아 그로기가 일찍 끝남


## 최대 체력이 groggy_mult로 나눠떨어지지 않아도 (와키 1246 × .3 = 373.8, ×3 → 372) 상한 안에서 일찍 끝난다 (12-22).
func test_summon_cap_ends_early_for_any_max_hp() -> void:
	for hp in [2300, 1246, 1000, 997]:
		var b := _boss()
		var f := BossFrame.of(b)
		b.health.max = hp
		b.health.current = int(hp * 0.69)
		BossBigBeat.attach(b, b.data.boss_feel.big_beat).tick(0.05)
		BossBreak.open(b)
		var hp0 := b.health.current
		_ctx(true).hit(b, 100000, false)
		assert_float(float(hp0 - b.health.current)).override_failure_message("체력 %d: 상한 넘음" % hp).is_less_equal(f.groggy_cap * hp + 1.0)
		assert_bool(BossBreak.broken(b)).override_failure_message("체력 %d: 그로기가 안 끝남" % hp).is_false()
		b.free()
