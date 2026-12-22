extends GdUnitTestSuite
## 맞서는 장수 와키자카 (BossDuelData, 사용자 12-10 승인): 영웅만 한 몸 (1.25, 다른 우두머리 1.6 그대로), 넓고 진한 발밑 고리,
## 내닫아 들어와 3연타 (붉은 줄 0.3~0.35초 → 0.45·0.45·0.6초, 셋째가 가장 무거움 25%), 연타 뒤 뒤로 내닫아 빠짐, 간판 큰 쓸기 하나 (1.0초·40%).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")
const FRAME := preload("res://data/combat/boss_frame.tres")
const DUEL := preload("res://data/combat/boss_duel.tres")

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
	player.global_position = Vector2(0, 100)
	player.health.max = 200
	player.health.current = 200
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


func _boss(d: EnemyData = BOSS) -> Enemy:
	var b: Enemy = sp.spawn_at(d, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	b.attack.state = EnemyAttack.State.READY
	b.attack.hold_left = 0.0
	return b


## 맞서는 장수 설정을 뗀 사본 (거대 우두머리).
func _giant(d: EnemyData) -> EnemyData:
	var c := d.duplicate() as EnemyData
	c.boss_feel = d.boss_feel.duplicate() as BossFeelData
	c.boss_feel.duel = null
	return c


func _combo() -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	var x: EnemyAttackData = null
	for p: EnemyAttackData in BOSS.patterns:
		if p.resource_name == "duel_combo1":  # 4기술 (12-13): 다가서기 예고 없이 부채바람 세 자락부터
			x = p
	while x:
		out.append(x)
		x = x.follow_up
	return out


func test_size_only_duel() -> void:
	assert_float(DUEL.size_mult).is_between(1.2, 1.3)
	assert_float(_boss().size_mult).is_equal_approx(DUEL.size_mult, 0.001)
	assert_float(_boss(_giant(BOSS)).size_mult).is_equal_approx(Enemy.ai_data().boss_size_mult, 0.001)
	var other := load("res://data/enemies/boss_general.tres") as EnemyData
	assert_object(BossDuelData.of_data(other)).is_null()
	assert_float(_boss(other).size_mult).is_equal_approx(Enemy.ai_data().boss_size_mult, 0.001)  # 다른 우두머리는 거대 그대로


func test_ring_wider_and_stronger() -> void:
	assert_float(DUEL.ring_scale).is_greater(1.0)
	assert_float(DUEL.ring_alpha_mult).is_greater(1.0)
	assert_float(DUEL.ring_width_mult).is_greater(1.0)
	var b := _boss()
	var g := _boss(_giant(BOSS))
	var bi := BossInk.data().ring(2)
	# 작아진 몸 × 넓힌 고리가 거대 몸 고리의 70% 이상 (존재감)
	assert_float(b.body_radius * b.size_mult * bi.x * DUEL.ring_scale).is_greater(g.body_radius * g.size_mult * bi.x * 0.7)


func test_three_hit_combo_without_dash_in() -> void:
	var c := _combo()
	assert_int(c.size()).is_equal(3)  # 부채바람 세 자락 (다가서기 직선 예고 뺌, 메인 12-13 결정 1)
	for p: EnemyAttackData in BOSS.patterns:
		assert_bool(p.resource_name == "duel_dash").is_false()
	var b := _boss()
	var fracs: Array[float] = []
	for i in range(0, 3):
		var h := c[i]
		assert_int(h.kind).is_equal(EnemyAttackData.Kind.CONE)
		assert_str(h.move_name).is_equal("부채바람 세 자락")
		assert_float(h.windup).is_greater_equal(0.4)
		assert_bool(h.chain_repeat).is_true()
		assert_int(BossFrame.hit_damage(b, h, player)).is_equal(roundi(200 * h.frame_hp_frac))
		fracs.append(h.frame_hp_frac)
	assert_float(fracs[2]).is_between(0.16, 0.2)  # 셋째가 가장 무거움 (1장 띠로 낮춤 12-10)
	assert_float(fracs[2]).is_greater(fracs[1])
	assert_float(fracs[2]).is_greater(fracs[0])
	assert_bool(c[2].resource_name in DUEL.backdash_after).is_true()
	var u := _boss(UnframedBoss.of(BOSS))
	assert_int(BossFrame.hit_damage(u, c[2], player)).is_equal(BigHit.damage(u, c[2], player))  # 틀 없으면 몫 없음


## 받아치기 신호는 부채바람 세 자락 셋째 (신호 쓸기를 ①에 합침, 메인 12-13).
func test_counter_cue_on_third_cut() -> void:
	var c := _combo()
	assert_bool(c[2].counter_cue).is_true()
	assert_bool(c[0].counter_cue or c[1].counter_cue).is_false()
	assert_float(c[2].windup).is_greater_equal(0.6)


func _finish(b: Enemy, name: String) -> void:
	var a := b.attack
	var d := EnemyAttackData.new()
	d.resource_name = name
	a.data = d
	a.state = EnemyAttack.State.RECOVER
	BossFrameStep.tick(b, FRAME)
	a.state = EnemyAttack.State.READY
	BossFrameStep.tick(b, FRAME)


func test_backdash_after_combo_only() -> void:
	var b := _boss()
	_finish(b, "duel_combo3")
	var s: Dictionary = b.get_meta(BossFrameStep.STEP)
	assert_vector(s["dir"]).is_equal_approx(Vector2.UP, Vector2(0.001, 0.001))  # 영웅(아래) 반대쪽으로 곧장
	assert_float(s["left"]).is_equal(DUEL.backdash_px)
	assert_float(BossFrameStep.velocity_of(b).length()).is_equal_approx(b.move_speed * DUEL.backdash_speed_mult * b.speed_scale(), 0.5)
	BossFrameStep.stop(b)
	_finish(b, "duel_signature_sweep")
	s = b.get_meta(BossFrameStep.STEP)
	assert_float(absf((s["dir"] as Vector2).dot(Vector2.DOWN))).is_less(0.5)  # 다른 수 뒤엔 옆걸음
	var g := _boss(_giant(BOSS))
	_finish(g, "duel_combo3")
	assert_float(float((g.get_meta(BossFrameStep.STEP) as Dictionary)["left"])).is_equal(FRAME.step_px)  # 맞서는 장수가 아니면 옆걸음


func test_hero_reach_still_connects() -> void:
	var b := _boss()
	var edge := SkillContext.edge_of(b)
	assert_float(edge).is_greater_equal(50.0)  # 기술 판정에 더해지는 몸 폭 (거대 74 → 58)
	var stop := b.body_radius * b.size_mult + 22.0 + Enemy.AI.stand_off_margin + BOSS.reach_px
	for id in ["yi_sun_sin", "gwanggaeto", "shin_saimdang"]:  # 칼 영웅: 서로 선 거리에서 평타가 닿음 (판정은 몸 중심 거리)
		var hero := load("res://data/heroes/%s.tres" % id) as HeroData
		assert_float(hero.attack.melee_range).override_failure_message(id).is_greater(stop)


## 존재감 (Codex 12-10): 간판 큰 쓸기 예고·무력화 체크 동안 그림만 1.55로, 몸 판정은 1.25 그대로. 다른 우두머리·시뮬은 그대로.
func test_presence_bump_picture_only() -> void:
	var b := _boss()
	var a := b.attack
	var big := DUEL.presence_scale / DUEL.size_mult
	assert_float(BossDuelPresence.scale_for(1.0, DUEL.size_mult, DUEL)).is_equal_approx(big, 0.001)
	assert_float(BossDuelPresence.step(b, 0.05)).is_equal(1.0)  # 쉬는 중
	a.data = _combo()[2]  # 받아치기 신호 (부채바람 세 자락 셋째, 12-13)
	a.state = EnemyAttack.State.WINDUP
	assert_float(BossDuelPresence.step(b, 0.075)).is_between(1.01, big - 0.01)  # 커지는 중
	assert_float(BossDuelPresence.step(b, 0.1)).is_equal_approx(big, 0.001)  # 0.15초에 다 큼
	assert_float(b.size_mult).is_equal_approx(DUEL.size_mult, 0.001)  # 몸 판정 그대로
	assert_float(SkillContext.edge_of(b)).is_equal_approx(b.body_radius * DUEL.size_mult, 0.001)
	a.state = EnemyAttack.State.READY
	assert_float(BossDuelPresence.step(b, 0.1)).is_between(1.01, big - 0.01)
	assert_float(BossDuelPresence.step(b, 0.1)).is_equal(1.0)  # 0.2초에 돌아옴
	a.data = _combo()[1]  # 연타 예고는 그대로
	a.state = EnemyAttack.State.WINDUP
	assert_float(BossDuelPresence.step(b, 0.3)).is_equal(1.0)
	a.state = EnemyAttack.State.READY
	b.set_meta(BossBreakCheck.UNTIL, now + 2.0)  # 무력화 체크
	assert_float(BossDuelPresence.step(b, 0.3)).is_equal_approx(big, 0.001)
	b.remove_meta(BossBreakCheck.UNTIL)
	BossDuelPresence.step(b, 0.3)
	for d: EnemyData in [_giant(BOSS), UnframedBoss.of(_giant(BOSS))]:  # 거대 우두머리·틀 없는 우두머리는 그대로
		var g := _boss(d)
		g.attack.data = BOSS.patterns[0]
		g.attack.state = EnemyAttack.State.WINDUP
		assert_float(BossDuelPresence.step(g, 0.3)).is_equal(1.0)
	GameTime.clock = func() -> int: return 0  # 시뮬: 아무것도 안 함
	a.data = BOSS.patterns[0]
	a.state = EnemyAttack.State.WINDUP
	assert_float(BossDuelPresence.step(b, 0.3)).is_equal(1.0)
	GameTime.clock = Callable()
