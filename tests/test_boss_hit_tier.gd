extends GdUnitTestSuite
## 대장을 칠 때 네 단계 손맛 (BossHitTier, 12-23): 무적 튕김 < 평소(갑옷) 덜 박힘 < 휘청 박힘 < 기꺾 가장 깊게.
## 대장만 (잡몹·정예·중장·틀 없는 우두머리는 NONE = 예전 그대로), 값은 data/feel/boss_hit_tiers.tres 한 곳.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")
const TRASH := preload("res://data/enemies/chaser.tres")
const T := BossHitTier.Tier

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 100)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func _spawn(d: EnemyData) -> Enemy:
	var b: Enemy = sp.spawn_at(d, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	return b


func test_tier_follows_boss_state() -> void:
	var b := _spawn(BOSS)
	assert_int(BossHitTier.of(b)).is_equal(T.ARMOR)
	BossBreak.open(b)  # 셈 밖: 휘청
	assert_int(BossHitTier.of(b)).is_equal(T.STAGGER)
	var c := _spawn(BOSS)
	BossPilsalAnswer.break_now(c)  # 답: 기꺾
	assert_int(BossHitTier.of(c)).is_equal(T.GROGGY)
	c.phase_invuln = 2.0  # 무적이 먼저
	assert_int(BossHitTier.of(c)).is_equal(T.BOUNCE)
	BigBeatCueView.dismiss(b)
	BigBeatCueView.dismiss(c)


func test_only_framed_bosses() -> void:
	assert_int(BossHitTier.of(_spawn(TRASH))).is_equal(T.NONE)
	assert_int(BossHitTier.of(_spawn(UnframedBoss.of(BOSS)))).is_equal(T.NONE)
	assert_int(BossHitTier.of(null)).is_equal(T.NONE)
	assert_float(BossHitTier.shake_mult(_spawn(TRASH))).is_equal(1.0)


## 값의 차례: 평소를 죽이지 않고 (0보다 큼, 4타·기술은 평소 소리 그대로) 휘청·기꺾으로 갈수록 세게.
func test_rows_climb() -> void:
	var d := BossHitTier.DATA
	for r: BossHitTierRow in [d.bounce, d.armor, d.stagger, d.groggy]:
		assert_object(r).is_not_null()
	for pair: Array in [[d.armor, d.stagger], [d.stagger, d.groggy]]:
		var lo: BossHitTierRow = pair[0]
		var hi: BossHitTierRow = pair[1]
		assert_float(hi.shake_mult).is_greater(lo.shake_mult)
		assert_float(hi.flinch_mult).is_greater(lo.flinch_mult)
		assert_float(hi.number_scale).is_greater(lo.number_scale)
		assert_float(hi.heavy_trauma).is_greater_equal(lo.heavy_trauma)
	assert_float(d.armor.shake_mult).is_greater(0.0)
	assert_float(d.armor.flinch_mult).is_greater(0.0)
	assert_float(d.armor.number_scale).is_greater(0.0)
	assert_float(d.armor.number_alpha).is_greater_equal(0.6)
	assert_bool(d.armor.heavy_body).is_true()  # 결정타 소리는 그대로
	# 12-23 메인 "다 덩어리들·시커멓다": 세게 만든 먹 튐은 뺌 — 틀 대장 먹 튐은 단계와 상관없이 23의 원래 양·굵기·방향 (차이는 번쩍·숫자·멈칫·소리로)
	for r: BossHitTierRow in [d.armor, d.stagger, d.groggy]:
		assert_float(r.drops_mult).is_equal(1.0)
		assert_float(r.drops_size).is_equal(1.0)
		assert_float(r.drops_speed).is_equal(1.0)
		assert_float(r.drops_glance_deg).is_equal(0.0)
		assert_float(r.drops_origin).is_equal(0.0)
	assert_vector(BossHitTier.drops_from(Vector2(0, 0), Vector2.UP, 40.0, 0.5)).is_equal_approx(Vector2(0, -10), Vector2(0.01, 0.01))
	assert_bool(d.stagger.body and d.groggy.body).is_true()
	assert_float(d.bounce.number_scale).is_equal(0.0)  # 무적: 숫자 없음
	assert_float(d.bounce.flinch_mult).is_equal(0.0)
	for r: BossHitTierRow in [d.stagger, d.groggy]:  # 연타에 귀가 피곤하지 않게 2~3가지 번갈아
		assert_int(r.extra.size()).is_between(2, 3)
	var bank := load("res://data/audio/sfx_bank.tres")
	for r: BossHitTierRow in [d.bounce, d.armor, d.stagger, d.groggy]:
		for k: StringName in r.extra:
			assert_bool(bank.has(k)).override_failure_message("없는 소리 %s" % k).is_true()  # 있는 소리만


func test_pure_drops_and_direction() -> void:
	assert_int(BossHitTier.drops(5, 0.0)).is_equal(0)
	assert_int(BossHitTier.drops(5, 0.1)).is_equal(1)  # 적어도 하나
	assert_int(BossHitTier.drops(5, 0.6)).is_equal(3)
	assert_int(BossHitTier.drops(8, 2.2)).is_equal(18)
	assert_vector(BossHitTier.drop_dir(Vector2.RIGHT, 0.0, 3)).is_equal(Vector2.RIGHT)
	var a := BossHitTier.drop_dir(Vector2.RIGHT, 70.0, 0)
	var b := BossHitTier.drop_dir(Vector2.RIGHT, 70.0, 1)
	assert_float(a.y * b.y).is_less(0.0)  # 좌우 번갈아
	assert_float(a.dot(Vector2.RIGHT)).is_equal_approx(cos(deg_to_rad(70.0)), 0.001)


## 맞는 순간: 숫자 크기가 단계를 따르고, 무적엔 숫자가 없다. 잡몹은 예전 길 (Feedback.enemy_hit).
func test_hit_number_size_by_tier() -> void:
	var fb := Feedback.instance
	if fb == null or fb.fx == null:
		return  # 화면 없는 시험판: 로직만 (위 시험)
	var b := _spawn(BOSS)
	var n0 := fb.fx.number_count()
	BossHitTier.hit(b, T.BOUNCE, 0, Vector2.RIGHT, 0, 0, Vector2.INF, false)
	assert_int(fb.fx.number_count()).is_equal(n0)
	BossHitTier.hit(b, T.ARMOR, 10, Vector2.RIGHT, 0, 0, Vector2.INF, false)
	assert_int(fb.fx.number_count()).is_equal(n0 + 1)


## 움찔 배율은 타마다 기준 값에서 새로 (검토 12-23): 여러 번 맞아도 쌓이지 않고, 무적 때 열 번 튕긴 뒤 풀려 한 번 맞으면 그대로 움찔한다.
func test_flinch_does_not_pile_up_or_die_after_invuln() -> void:
	var b := _spawn(BOSS)
	var re := b.reaction
	var base := re.data.heavy_flinch_scale * (re.weight.flinch_mult * re.weight.power_mult(HitReaction.Power.LIGHT) if re.weight else 1.0)
	var want := base * BossHitTier.DATA.armor.flinch_mult * re.data.lean_px
	assert_float(want).is_greater(0.0)
	for i in 6:
		BossHitTier.flinch(b, 5)
		re.on_hit(5, b.health.max, Vector2.RIGHT)
		assert_float(re.lean_offset().length()).override_failure_message("타 %d" % i).is_equal_approx(want, 0.001)
	b.phase_invuln = 2.0
	for i in 10:  # 무적: 피해 0인 타는 움찔을 새로 시작하지도, 하던 움찔을 지우지도 않는다
		BossHitTier.flinch(b, 0)
		assert_bool(re.on_hit(0, b.health.max, Vector2.RIGHT)).is_false()
	assert_float(re.lean_offset().length()).is_equal_approx(want, 0.001)
	b.phase_invuln = 0.0
	BossHitTier.flinch(b, 5)
	re.on_hit(5, b.health.max, Vector2.RIGHT)
	assert_float(re.lean_offset().length()).is_equal_approx(want, 0.001)
	BossBreak.open(b)  # 휘청: 더 크게, 그 뒤 갑옷으로 돌아오면 다시 작게
	BossHitTier.flinch(b, 5)
	re.on_hit(5, b.health.max, Vector2.RIGHT)
	assert_float(re.lean_offset().length()).is_greater(want)
	var t := _spawn(TRASH)  # 잡몹: 배율 1 그대로
	BossHitTier.flinch(t, 5)
	assert_float(t.reaction.flinch_mult).is_equal(1.0)


## 무적 타는 맞은 것으로 세지 않는다 (연타 수 = Feedback.hit_serial, 몸 번쩍 없음). 무적 단계인데 피해가 들어간 타는 갑옷으로 친다.
func test_bounce_is_not_counted_as_a_hit() -> void:
	var b := _spawn(BOSS)
	b.phase_invuln = 2.0
	assert_int(BossHitTier.for_hit(b, 0)).is_equal(T.BOUNCE)
	var n := Feedback.hit_serial
	for i in 5:
		BossHitTier.hit(b, BossHitTier.for_hit(b, 0), 0, Vector2.RIGHT, -1, 0, Vector2.INF, true)
	assert_int(Feedback.hit_serial).is_equal(n)
	assert_bool(BossHitTier.body_flash(b, 0, true)).is_false()
	assert_float(BossHitTier.shake_mult(b, 0)).is_equal(BossHitTier.DATA.bounce.shake_mult)
	assert_int(BossHitTier.for_hit(b, 7)).is_equal(T.ARMOR)  # 무적이 먼저 풀린 틈에 들어간 피해
	assert_float(BossHitTier.shake_mult(b, 7)).is_equal(BossHitTier.DATA.armor.shake_mult)
	BossHitTier.hit(b, BossHitTier.for_hit(b, 7), 7, Vector2.RIGHT, -1, 0, Vector2.INF, false)
	assert_int(Feedback.hit_serial).is_equal(n + 1)
