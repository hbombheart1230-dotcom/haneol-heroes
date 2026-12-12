extends GdUnitTestSuite
## 기술 무력화 (BossSkillBreak, SkillBreakData — 메인 12-13): 틀에 skill_break가 걸린 우두머리(와키자카)만 기술 타격이
## 게이지를 평타 몫의 mult배(3번 반격·4번 다 모음은 따로) 깎는다. 끄면·다른 우두머리는 지금 규칙. 깎인 자리 그림은 잠깐만.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")
const SB_FILE := preload("res://data/combat/skill_break.tres")
const BB := preload("res://data/combat/boss_break.tres")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")

var player: Player
var sp: EnemySpawner
var now := 100.0
## 시험마다 새 사본 (공유 자원 skill_break.tres는 건드리지 않는다 — 검토 12-13).
var SB: SkillBreakData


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
	SB = SB_FILE.duplicate() as SkillBreakData


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyAttack.clock = Callable()


## 와키자카 사본: 틀 사본에 이 시험의 SB 사본을 건다.
func _waki() -> EnemyData:
	var c := BOSS.duplicate() as EnemyData
	c.boss_feel = BOSS.boss_feel.duplicate() as BossFeelData
	c.boss_feel.frame = BOSS.boss_feel.frame.duplicate() as BossFrameData
	c.boss_feel.frame.skill_break = SB
	return c


func _boss(d: EnemyData = null) -> Enemy:
	var b: Enemy = sp.spawn_at(d if d else _waki(), Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	b.poise.gauge_max = 1.0e6  # 깨지지 않게 크게 (몫만 잰다)
	return b


## 기술 종류 kind로 맞은 피해 dmg가 깎은 게이지 양.
func _chip(b: Enemy, dmg: int, heavy: bool, kind: int) -> float:
	var g0 := b.poise.gauge
	BossSkillBreak.mark(b, kind)
	BossBreak.on_damage(b, dmg, heavy)
	BossSkillBreak.clear(b)
	return b.poise.gauge - g0


func test_kind_of_slots() -> void:
	assert_int(BossSkillBreak.kind_of(SkillCaster.Slot.TAP, false)).is_equal(BossSkillBreak.Kind.SKILL)
	assert_int(BossSkillBreak.kind_of(SkillCaster.Slot.DASH, false)).is_equal(BossSkillBreak.Kind.SKILL)
	assert_int(BossSkillBreak.kind_of(SkillCaster.Slot.CHARGE, false)).is_equal(BossSkillBreak.Kind.SKILL)
	assert_int(BossSkillBreak.kind_of(SkillCaster.Slot.CHARGE, true)).is_equal(BossSkillBreak.Kind.FULL)
	assert_int(BossSkillBreak.kind_of(SkillCaster.Slot.COUNTER, false)).is_equal(BossSkillBreak.Kind.COUNTER)
	assert_int(BossSkillBreak.kind_of(SkillCaster.Slot.NONE, false)).is_equal(BossSkillBreak.Kind.NONE)


func test_data_values_and_all_waki_frames_carry_it() -> void:
	assert_bool(SB_FILE.enabled).is_true()
	assert_float(SB_FILE.mult).is_equal(3.5)
	assert_float(SB_FILE.counter_mult).is_greater_equal(SB_FILE.mult)
	assert_float(SB_FILE.full_charge_mult).is_greater_equal(SB_FILE.mult)
	for p in ["boss_frame", "boss_frame_fast", "boss_frame_vfast"]:
		assert_object((load("res://data/combat/%s.tres" % p) as BossFrameData).skill_break).override_failure_message(p).is_same(SB_FILE)


func test_skill_hit_chips_mult_times_basic_on_framed_boss() -> void:
	var b := _boss()
	var basic := _chip(b, 40, false, BossSkillBreak.Kind.NONE)
	var heavy := _chip(b, 40, true, BossSkillBreak.Kind.NONE)
	var skill := _chip(b, 40, true, BossSkillBreak.Kind.SKILL)
	var counter := _chip(b, 40, true, BossSkillBreak.Kind.COUNTER)
	var full := _chip(b, 40, true, BossSkillBreak.Kind.FULL)
	assert_float(heavy / basic).is_equal_approx(BB.heavy_mult, 0.05)  # 평타 3타 강타는 그대로
	assert_float(skill / basic).is_equal_approx(SB.mult, 0.05)
	assert_float(counter / basic).is_equal_approx(SB.counter_mult, 0.05)
	assert_float(full / basic).is_equal_approx(SB.full_charge_mult, 0.05)


func test_toggle_off_is_old_rule() -> void:
	var b := _boss()
	var heavy := _chip(b, 40, true, BossSkillBreak.Kind.NONE)
	SB.enabled = false
	assert_float(_chip(b, 40, true, BossSkillBreak.Kind.SKILL)).is_equal_approx(heavy, 0.01)
	assert_object(BossSkillBreak.data_of(b)).is_null()


func test_unframed_boss_unchanged() -> void:
	var u := _boss(UnframedBoss.of(BOSS))
	assert_object(BossSkillBreak.data_of(u)).is_null()
	var heavy := _chip(u, 40, true, BossSkillBreak.Kind.NONE)
	assert_float(_chip(u, 40, true, BossSkillBreak.Kind.SKILL)).is_equal_approx(heavy, 0.01)


func test_skill_context_hit_marks_and_clears() -> void:
	var b := _boss()
	var ctx := SkillContext.new()
	ctx.player = player
	ctx.hit_stop_enabled = false
	ctx.hit(b, 40, false)  # 기술 밖 (break_kind 0): 평타 몫으로 셈
	var s: Array = b.get_meta(BossSkillBreak.STATS)
	assert_int(int(s[0])).is_equal(0)
	ctx.break_kind = BossSkillBreak.Kind.SKILL
	ctx.hit(b, 40, false)
	s = b.get_meta(BossSkillBreak.STATS)
	assert_int(int(s[0])).is_equal(1)  # 피해 동안 기술 종류가 붙어 있었다
	assert_bool(b.has_meta(BossSkillBreak.KIND)).is_false()


func test_cut_shows_briefly_then_clears() -> void:
	var b := _boss()
	b.poise.gauge_max = 1000.0
	var key0 := BossBreakBar.redraw_key(b)
	_chip(b, 200, true, BossSkillBreak.Kind.SKILL)
	var c := BossSkillBreak.cut(b)
	assert_int(c.size()).is_equal(2)
	assert_float(float(c[0])).is_equal(1.0)  # 깎기 전 가득
	assert_array(BossBreakBar.redraw_key(b)).is_not_equal(key0)
	now += SB.flash_time + 0.01
	assert_array(BossSkillBreak.cut(b)).is_empty()


func test_basic_hit_draws_no_cut_and_stats_count() -> void:
	var b := _boss()
	b.poise.gauge_max = 1000.0
	_chip(b, 200, false, BossSkillBreak.Kind.NONE)
	assert_array(BossSkillBreak.cut(b)).is_empty()
	_chip(b, 50, true, BossSkillBreak.Kind.SKILL)
	var s: Array = b.get_meta(BossSkillBreak.STATS)
	assert_int(int(s[0])).is_equal(1)
	assert_int(int(s[2])).is_equal(1)
	assert_float(float(s[1])).is_greater(0.0)


## 기술 탄 (Projectile): 탄에 붙은 종류를 맞는 피해 동안만 적에 붙이고, 끝나면 뗀다.
func test_skill_projectile_marks_and_clears() -> void:
	var b := _boss()
	b.poise.gauge_max = 1000.0
	var hb := b.get_node("HurtBox2D") as HurtBox2D
	var plain := PROJECTILE_SCENE.instantiate() as Projectile
	plain.damage = 40
	add_child(plain)
	plain._on_area_entered(hb)
	var s: Array = b.get_meta(BossSkillBreak.STATS)
	assert_int(int(s[0])).is_equal(0)  # 표시 없는 탄 = 평타 몫
	assert_int(int(s[2])).is_equal(1)
	var p := PROJECTILE_SCENE.instantiate() as Projectile
	p.damage = 40
	p.set_meta(BossSkillBreak.KIND, BossSkillBreak.Kind.SKILL)
	add_child(p)
	p._on_area_entered(hb)
	s = b.get_meta(BossSkillBreak.STATS)
	assert_int(int(s[0])).is_equal(1)
	assert_bool(b.has_meta(BossSkillBreak.KIND)).is_false()
	for n in [plain, p]:
		if is_instance_valid(n):
			n.free()


## 풀릴 적에는 종류를 붙이지 않는다.
func test_mark_skips_queued_free_enemy() -> void:
	var b := _boss()
	b.queue_free()
	BossSkillBreak.mark(b, BossSkillBreak.Kind.SKILL)
	assert_bool(b.has_meta(BossSkillBreak.KIND)).is_false()


## SkillFlow.cast_def가 넣는 종류: 4번 다 모음 = FULL, 덜 모음 = SKILL, 반격 = COUNTER, 1번 = SKILL.
func test_skill_flow_sets_break_kind_by_slot_and_charge() -> void:
	player.hero = load("res://data/heroes/yi_sun_sin.tres") as HeroData
	var c: SkillCaster = auto_free(SkillCaster.new())
	c.player = player
	c.kit = player.hero.kit
	c.projectile_scene = PROJECTILE_SCENE
	c.world = self
	c.hit_stop_enabled = false
	c.enemy_source = func() -> Array: return []
	add_child(c)
	c.set_physics_process(false)
	var cases := [[SkillCaster.Slot.CHARGE, 1.0, BossSkillBreak.Kind.FULL], [SkillCaster.Slot.CHARGE, 0.5, BossSkillBreak.Kind.SKILL],
		[SkillCaster.Slot.COUNTER, 0.0, BossSkillBreak.Kind.COUNTER], [SkillCaster.Slot.TAP, 0.0, BossSkillBreak.Kind.SKILL]]
	for k in cases:
		KindProbe.seen = -1
		SkillFlow.cast_def(c, k[0], KindProbe.new(), k[1], 1.0, 0.0)
		assert_int(KindProbe.seen).override_failure_message(str(k)).is_equal(k[2])


## 시험용 기술: 받은 SkillContext의 break_kind만 적고 바로 끝난다.
class KindProbe extends SkillDef:
	static var seen := -1

	func cast(ctx: SkillContext, _charge: float) -> SkillRun:
		seen = ctx.break_kind
		var r := SkillRun.new()
		r.finished = true
		return r
