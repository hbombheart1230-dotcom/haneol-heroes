extends GdUnitTestSuite
## 우두머리 무력화 (BossBreak, 사용자 12-08): 우두머리는 평소 기절·붙잡기·느려짐 면역 — 그 몫과 피해가 게이지를 깎고,
## 다 깎이면 3초 무력화 (쓰러짐·큰 피해 창·그동안만 묶임이 먹음), 시간이 지나면 게이지가 다시 찬다. 졸병에게는 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")
const TRASH := preload("res://data/enemies/chaser.tres")

var player: Player
var sp: EnemySpawner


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


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyAttack.clock = Callable()


func _boss() -> Enemy:
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	return b


func test_boss_is_immune_and_cc_chips_the_gauge() -> void:
	var b := _boss()
	assert_bool(BossBreak.applies(b)).is_true()
	assert_float(BossBreak.ratio(b)).is_equal(1.0)
	b.stun(1.0)
	assert_bool(b.is_stunned()).is_false()  # 면역
	assert_float(BossBreak.ratio(b)).is_less(1.0)  # 게이지가 깎임
	var before := BossBreak.ratio(b)
	b.slow(0.5, 2.0)
	assert_float(b.speed_scale()).is_equal(1.0)
	assert_float(BossBreak.ratio(b)).is_less(before)


func test_trash_still_gets_cc() -> void:
	var t: Enemy = sp.spawn_at(TRASH, Vector2(200, 0))
	t.set_physics_process(false)
	assert_bool(BossBreak.applies(t)).is_false()
	t.stun(1.0)
	assert_bool(t.is_stunned()).is_true()
	t.slow(0.5, 2.0)
	assert_float(t.speed_scale()).is_less(1.0)


func test_break_opens_window_then_cc_works_then_regen() -> void:
	var b := _boss()
	var size := b.poise.gauge_max
	BossBreak.chip(b, size + 1.0)
	assert_bool(BossBreak.broken(b)).is_true()
	assert_bool(b.is_stunned()).is_true()  # 쓰러짐
	assert_float(b._stun_left).is_greater_equal(BossBreak.DATA.break_time - 0.01)
	assert_float(BossBreak.mult(b)).is_equal(BossBreak.DATA.break_damage_mult)
	assert_float(b.poise.gauge_max).is_equal_approx(size * BossBreak.DATA.growth, 0.01)
	assert_int(int(b.get_meta(BossBreak.COUNT, 0))).is_equal(1)
	b.slow(0.5, 2.0)  # 무력화 동안은 그대로 먹는다
	assert_float(b.speed_scale()).is_less(1.0)
	var cap := BossBreak.DATA.break_time + BossBreak.DATA.cc_tail + 0.01
	b.stun(20.0)  # 긴 묶임은 무력화 끝 + cc_tail까지만
	assert_float(b._stun_left).is_less_equal(cap)
	b.slow(0.5, 20.0)
	assert_float(b._slow_left).is_less_equal(cap)
	b.set_meta(BossBreak.UNTIL, EnemyAttack.now_sec() - 0.1)  # 끝남
	BossBreak.tick(b, 0.016)
	assert_bool(BossBreak.broken(b)).is_false()
	assert_float(BossBreak.mult(b)).is_equal(1.0)
	b.remove_meta(BossBreak.LOCK_UNTIL)  # 무력화 뒤 잠금(lock_after)은 따로 시험 — 여기선 다시 차기만
	BossBreak.chip(b, b.poise.gauge_max * 0.5)
	var low := BossBreak.ratio(b)
	b.set_meta(BossBreak.LAST, EnemyAttack.now_sec() - 10.0)  # 오래전에 깎임
	BossBreak.tick(b, 1.0)
	assert_float(BossBreak.ratio(b)).is_greater(low)  # 다시 참


func test_heavy_hits_chip_more_and_invuln_blocks() -> void:
	var b := _boss()
	BossBreak.on_damage(b, 20, false)
	var light := b.poise.gauge
	b.poise.gauge = 0.0
	BossBreak.on_damage(b, 20, true)
	assert_float(b.poise.gauge).is_equal_approx(light * BossBreak.DATA.heavy_mult, 0.01)
	b.poise.gauge = 0.0
	b.phase_invuln = 1.0
	BossBreak.on_damage(b, 20, true)
	assert_float(b.poise.gauge).is_equal(0.0)


func test_bar_draws_only_for_bosses() -> void:
	var t: Enemy = sp.spawn_at(TRASH, Vector2(200, 0))
	assert_float(BossBreak.ratio(t)).is_equal(-1.0)
	assert_array(BossBreakBar.redraw_key(_boss())).is_not_empty()


## 체력 줄 (BossHpLines): 남은 줄 수는 올림 — 가득 12, 반 6, 조금 남으면 1, 0이면 0.
func test_hp_lines_left() -> void:
	assert_int(BossHpLines.left(1.0, 12)).is_equal(12)
	assert_int(BossHpLines.left(0.5, 12)).is_equal(6)
	assert_int(BossHpLines.left(0.49, 12)).is_equal(6)
	assert_int(BossHpLines.left(0.01, 12)).is_equal(1)
	assert_int(BossHpLines.left(0.0, 12)).is_equal(0)
	assert_int(BossHpLines.left(0.7, 1)).is_equal(1)
	assert_int(BOSS.boss_feel.hp_lines).is_equal(12)


## 무력화가 끝난 뒤 lock_after초는 게이지가 깎이지 않는다.
func test_lock_after_break() -> void:
	var b := _boss()
	var d := BossBreak.DATA.duplicate() as BossBreakData
	d.lock_after = 5.0
	BossBreak.chip(b, b.poise.gauge_max + 1.0, d)
	b.set_meta(BossBreak.UNTIL, EnemyAttack.now_sec() - 0.01)
	BossBreak.tick(b, 0.016, d)
	BossBreak.chip(b, 10.0, d)
	assert_float(b.poise.gauge).is_equal(0.0)
	b.set_meta(BossBreak.LOCK_UNTIL, EnemyAttack.now_sec() - 0.01)
	BossBreak.chip(b, 10.0, d)
	assert_float(b.poise.gauge).is_equal_approx(10.0 / BOSS.boss_feel.break_gauge_mult, 0.001)  # 우두머리별 게이지 크기로 나눔


## 우두머리별 게이지 크기 (BossFeelData.break_gauge_mult, 기본 1): 깎는 몫을 이 값으로 나눈다 (2면 두 배 버팀).
func test_per_boss_gauge_mult() -> void:
	var d := BOSS.duplicate() as EnemyData
	d.boss_feel = BOSS.boss_feel.duplicate() as BossFeelData
	assert_float(BOSS.boss_feel.break_gauge_mult).is_greater(0.0)
	d.boss_feel.break_gauge_mult = 2.0
	var e: Enemy = sp.spawn_at(d, Vector2.ZERO)
	e.set_physics_process(false)
	e.phase_invuln = 0.0
	BossBreak.chip(e, e.poise.gauge_max * 0.5)
	assert_float(BossBreak.ratio(e)).is_equal_approx(0.75, 0.01)


## 영웅별 묶음 몫 (HeroData.break_cc_mult): 묶음 기술이 많은 영웅은 같은 기절로 게이지를 덜 깎는다.
func test_hero_cc_mult_scales_stun_chip() -> void:
	var b := _boss()
	b.stun(1.0)
	var full := b.poise.gauge
	b.poise.gauge = 0.0
	var hd := HeroData.new()
	hd.break_cc_mult = 0.5
	player.hero = hd
	b.stun(1.0)
	assert_float(b.poise.gauge).is_equal_approx(full * 0.5, 0.001)
	assert_float((load("res://data/heroes/sejong.tres") as HeroData).break_cc_mult).is_less(1.0)



## 영웅별 피해·받아치기 몫 (HeroData.break_hit_mult): 묶음 기술이 없는 영웅은 같은 피해로 게이지를 더 깎는다.
func test_hero_hit_mult_scales_damage_chip() -> void:
	var b := _boss()
	BossBreak.on_damage(b, 20, false)
	var base := b.poise.gauge
	b.poise.gauge = 0.0
	var hd := HeroData.new()
	hd.break_hit_mult = 1.5
	player.hero = hd
	BossBreak.on_damage(b, 20, false)
	assert_float(b.poise.gauge).is_equal_approx(base * 1.5, 0.001)
