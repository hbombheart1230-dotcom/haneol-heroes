extends GdUnitTestSuite
## 우두머리 큰 한 방 동안 다른 적은 새 공격을 시작하지 않는다 (BossHush, 사용자 2026-12-02 안 '나').
## 이미 시작한 예고·이어치기는 그대로. 큰 한 방이 아닌 공격이면 멈추지 않는다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")
const ELITE := preload("res://data/enemies/elite_warrior.tres")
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


func _boss_with(big: bool) -> Enemy:
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	var list: Array = b.attack.patterns.duplicate()
	list.append_array(BOSS.boss_feel.draw_pool.skills)  # 와키자카 기술 4개 (12-13): 보통 넷엔 큰 수가 필살뿐 — 뽑기 돌진으로
	for p: EnemyAttackData in list:
		if BigHit.is_big(p) == big and p.kind != EnemyAttackData.Kind.SHOOT:
			b.attack.data = p
			break
	assert_bool(BigHit.is_big(b.attack.data)).is_equal(big)
	b.attack.state = EnemyAttack.State.READY
	assert_bool(b.attack.begin_windup(b.global_position, player)).is_true()
	return b


func _other(d: EnemyData) -> Enemy:
	var e: Enemy = sp.spawn_at(d, Vector2(200, 100))
	e.set_physics_process(false)
	return e


func test_big_tell_holds_elite_and_trash() -> void:
	var b := _boss_with(true)
	assert_bool(BossHush.holds(_other(ELITE))).is_true()
	assert_bool(BossHush.holds(_other(TRASH))).is_true()
	assert_bool(BossHush.holds(b)).is_false()  # 우두머리 자신은 아님
	b.attack.cancel()
	assert_bool(BossHush.holds(_other(TRASH))).is_false()  # 예고가 끝나면 풀림


func test_small_attack_does_not_hold() -> void:
	var b := _boss_with(false)
	assert_bool(BossHush.holds(_other(TRASH))).is_false()
	b.attack.cancel()


func test_held_enemy_does_not_start_but_started_one_keeps_going() -> void:
	var sp := CommanderSpacing.data().duplicate() as CommanderSpacingData
	sp.stagger_on = false  # 우두머리 숨죽임만 본다 (정예 둘의 차례 엇갈림은 test_commander_spacing)
	CommanderSpacing.override = sp
	var t := _other(ELITE)
	t.attack.state = EnemyAttack.State.READY
	assert_bool(t.attack.begin_windup(t.global_position, player)).is_true()  # 먼저 시작한 예고
	var b := _boss_with(true)
	t.attack.tick(0.016, t.global_position, player)
	assert_int(t.attack.state).is_equal(EnemyAttack.State.WINDUP)  # 그대로 간다
	var u := _other(ELITE)
	u.global_position = player.global_position + Vector2(40, 0)
	u.attack.hold_left = 0.0
	u.attack._cooldown = 0.0
	u.attack.state = EnemyAttack.State.READY
	u.attack.tick(0.016, u.global_position, player)
	assert_int(u.attack.state).is_equal(EnemyAttack.State.READY)  # 새로 시작하지 않음
	b.attack.cancel()
	u.attack.tick(0.016, u.global_position, player)  # 풀리는 틱: 흩음만큼 더 쉼 (release_spread 0.6 안)
	assert_float(u.attack.hold_left).is_less_equal(BossHush.DATA.release_spread)
	u.attack.tick(BossHush.DATA.release_spread + 0.05, u.global_position, player)
	assert_int(u.attack.state).is_equal(EnemyAttack.State.WINDUP)  # 흩음이 지나면 시작
	CommanderSpacing.override = null


func test_radius_limits_and_off_switch() -> void:
	var b := _boss_with(true)
	var far := _other(TRASH)
	far.global_position = Vector2(2000, 0)
	var d := BossHushData.new()
	d.radius = 500.0
	assert_bool(BossHush.holds(far, d)).is_false()
	d.radius = 0.0
	assert_bool(BossHush.holds(far, d)).is_true()
	d.enabled = false
	assert_bool(BossHush.holds(far, d)).is_false()
	b.attack.cancel()


## 이미 시작한 묶음의 이어치기 다음 타는 붙잡지 않는다 (_chained).
func test_chained_follow_up_is_not_held() -> void:
	var u := _other(ELITE)
	u.global_position = player.global_position + Vector2(40, 0)
	var b := _boss_with(true)
	u.attack.state = EnemyAttack.State.READY
	u.attack._chained = true
	u.attack._cooldown = 0.0
	u.attack.hold_left = 0.0
	u.attack.tick(0.016, u.global_position, player)
	assert_int(u.attack.state).is_equal(EnemyAttack.State.WINDUP)
	b.attack.cancel()


## 잔챙이 빼기 (include_trash = false): 정예는 멈추고 잔챙이는 아님.
func test_trash_can_be_left_out() -> void:
	var b := _boss_with(true)
	var d := BossHushData.new()
	d.include_trash = false
	assert_bool(BossHush.holds(_other(ELITE), d)).is_true()
	assert_bool(BossHush.holds(_other(TRASH), d)).is_false()
	b.attack.cancel()


## 풀릴 때 한꺼번에 덤비지 않는다: 멈췄던 적 여럿의 쉬는 시간이 서로 다르다.
func test_release_is_spread() -> void:
	var b := _boss_with(true)
	var es: Array[Enemy] = []
	for i in 6:
		var u := _other(TRASH)
		u.ai_seed = 100 + i
		assert_bool(BossHush.gate(u)).is_true()
		es.append(u)
	b.attack.cancel()
	var holds := {}
	for u in es:
		BossHush.gate(u)
		assert_float(u.attack.hold_left).is_less_equal(BossHush.DATA.release_spread)
		holds[snappedf(u.attack.hold_left, 0.01)] = true
		assert_bool(BossHush.gate(u)).is_false()  # 한 번만 흩고 그다음은 그냥 지나감
	assert_int(holds.size()).is_greater(3)


var _t := 100.0


## 안 '가': 다른 적 예고가 떠 있으면 우두머리 큰 한 방 예고를 최대 defer_max초 미룬다, 넘으면 그냥 시작.
func test_boss_defers_big_tell_while_others_tell() -> void:
	EnemyAttack.clock = func() -> float: return _t
	var d := BossHushData.new()  # 안 '가'만 (pre_hush 0)
	var b: Enemy = sp.spawn_at(UnframedBoss.of(BOSS), Vector2.ZERO)  # 공용 규칙 (보스 틀은 hold_scale로 절반, test_boss_frame_levers)
	b.set_physics_process(false)
	var list: Array = b.attack.patterns.duplicate()
	list.append_array(BOSS.boss_feel.draw_pool.skills)  # 기술 4개 (12-13): 큰 돌진은 뽑기에
	for p: EnemyAttackData in list:
		if BigHit.is_big(p) and p.kind != EnemyAttackData.Kind.SHOOT:
			b.attack.data = p
			break
	assert_bool(BossHush.defer(b, d)).is_false()  # 아무도 예고 안 함
	var u := _other(ELITE)
	u.attack.state = EnemyAttack.State.READY
	assert_bool(u.attack.begin_windup(u.global_position, player)).is_true()
	assert_bool(BossHush.defer(b, d)).is_true()  # 미룸
	for i in 5:  # 매 틱 확인 (0.06초 간격)
		b.attack.age += 0.06
		assert_bool(BossHush.defer(b, d)).is_true()
	for i in 5:
		b.attack.age += 0.06
		BossHush.defer(b, d)
	assert_bool(BossHush.defer(b, d)).is_false()  # 0.5초 넘음 → 그냥 시작
	b.attack.age += 1.0  # 한동안 다른 문이 닫혀 확인이 끊김 → 다시 열리면 새로 0.5초까지 미룬다
	assert_bool(BossHush.defer(b, d)).is_true()
	u.attack.cancel()
	b.attack.age += 0.06
	assert_bool(BossHush.defer(b, d)).is_false()  # 다른 예고가 먼저 끝나면 바로 시작
	EnemyAttack.clock = Callable()


func test_small_boss_attack_is_not_deferred() -> void:
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	for p: EnemyAttackData in b.attack.patterns:
		if not BigHit.is_big(p):
			b.attack.data = p
			break
	var u := _other(ELITE)
	u.attack.state = EnemyAttack.State.READY
	u.attack.begin_windup(u.global_position, player)
	assert_bool(BossHush.defer(b)).is_false()
	u.attack.cancel()


## 화면 밖 예고는 미룰 까닭이 아니다 (카메라 화면 + defer_screen_margin 안의 예고만 센다).
func test_off_screen_tell_does_not_defer() -> void:
	var cam := Camera2D.new()
	player.add_child(cam)
	cam.make_current()
	var b: Enemy = sp.spawn_at(BOSS, player.global_position + Vector2(0, -200))
	b.set_physics_process(false)
	var list: Array = b.attack.patterns.duplicate()
	list.append_array(BOSS.boss_feel.draw_pool.skills)  # 기술 4개 (12-13): 큰 돌진은 뽑기에
	for p: EnemyAttackData in list:
		if BigHit.is_big(p) and p.kind != EnemyAttackData.Kind.SHOOT:
			b.attack.data = p
			break
	var far := _other(ELITE)
	far.global_position = player.global_position + Vector2(6000, 0)
	far.attack.state = EnemyAttack.State.READY
	far.attack.begin_windup(far.global_position, player)
	far.attack.target_point = far.global_position
	assert_bool(BossHush.others_telling(b)).is_false()  # 화면 밖
	var near := _other(ELITE)
	near.global_position = player.global_position + Vector2(100, 0)
	near.attack.state = EnemyAttack.State.READY
	near.attack.begin_windup(near.global_position, player)
	assert_bool(BossHush.others_telling(b)).is_true()  # 화면 안
	far.attack.cancel()
	near.attack.cancel()
	cam.queue_free()


## 새 안 pre_hush: 우두머리가 큰 한 방을 시작하려 하면 아무도 예고 안 해도 먼저 pre_hush초 쉬고, 그동안 주변 적은 새 공격을 시작하지 않는다.
func test_pre_hush_waits_and_holds_others() -> void:
	EnemyAttack.clock = func() -> float: return _t
	var d := BossHushData.new()
	d.pre_hush = 0.5
	var b: Enemy = sp.spawn_at(UnframedBoss.of(BOSS), Vector2.ZERO)  # 공용 규칙 (보스 틀은 hold_scale로 절반, test_boss_frame_levers)
	b.set_physics_process(false)
	var list: Array = b.attack.patterns.duplicate()
	list.append_array(BOSS.boss_feel.draw_pool.skills)  # 기술 4개 (12-13): 큰 돌진은 뽑기에
	for p: EnemyAttackData in list:
		if BigHit.is_big(p) and p.kind != EnemyAttackData.Kind.SHOOT:
			b.attack.data = p
			break
	b.attack.state = EnemyAttack.State.READY
	var u := _other(TRASH)
	assert_bool(BossHush.defer(b, d)).is_true()  # 먼저 쉼
	assert_bool(BossHush.holds(u, d)).is_true()  # 그동안 주변 새 공격 멈춤
	for i in 7:
		b.attack.age += 0.06
		assert_bool(BossHush.defer(b, d)).is_true()
	b.attack.age += 0.09
	assert_bool(BossHush.defer(b, d)).is_false()  # 0.5초 지나면 시작
	b.attack.age += 1.0  # 한참 뒤 (확인 끊김): 주변은 풀림
	assert_bool(BossHush.holds(u, d)).is_false()
	EnemyAttack.clock = Callable()


## 멈춘 근접 적은 닿지 않는 거리에서 기다리고 (keep_off), 큰 한 방이 끝나면 그 거리가 0으로 풀린다.
func test_hushed_melee_waits_outside_contact() -> void:
	var b := _boss_with(true)
	var t := _other(TRASH)
	t.global_position = player.global_position + Vector2(30, 0)  # 붙어 있음
	assert_bool(BossHush.gate(t)).is_true()
	var near := BossHushData.new()  # 비켜서기 끈 값: 예전 keep_off 거리
	near.keep_off = BossHush.DATA.keep_off
	var d0 := BossHush.keep_dist(t, near)
	assert_float(d0).is_greater(BossHush.SENSOR_R)
	assert_float(d0).is_less(t.attack.data.trigger_range)  # 풀리면 바로 칠 수 있는 거리
	var d := BossHush.keep_dist(t)
	assert_float(d).is_equal_approx(BossHush.DATA.aside_dist, 0.01)  # 12-23 비켜서기: 광폭 전 큰 한 방엔 영웅에게서 140px
	var dir := EnemySteer.chase(t, [])
	assert_float(dir.dot(player.global_position - t.global_position)).is_less(0.0)  # 물러선다
	b.attack.cancel()
	assert_float(BossHush.keep_dist(t)).is_equal(0.0)
	var off := BossHushData.new()
	off.keep_off = 0.0
	assert_float(BossHush.keep_dist(t, off)).is_equal(0.0)


## 타격 멈춤(time_scale)으로 벽시계만 훌쩍 가도 pre_hush 재기는 끊기지 않는다 (우두머리 틱 시간으로 잼, 독립 검토).
func test_pre_hush_survives_hitstop() -> void:
	EnemyAttack.clock = func() -> float: return _t
	var d := BossHushData.new()
	d.pre_hush = 0.5
	var b: Enemy = sp.spawn_at(UnframedBoss.of(BOSS), Vector2.ZERO)  # 공용 규칙 (보스 틀은 hold_scale로 절반, test_boss_frame_levers)
	b.set_physics_process(false)
	var list: Array = b.attack.patterns.duplicate()
	list.append_array(BOSS.boss_feel.draw_pool.skills)  # 기술 4개 (12-13): 큰 돌진은 뽑기에
	for p: EnemyAttackData in list:
		if BigHit.is_big(p) and p.kind != EnemyAttackData.Kind.SHOOT:
			b.attack.data = p
			break
	b.attack.state = EnemyAttack.State.READY
	assert_bool(BossHush.defer(b, d)).is_true()
	for i in 9:
		_t += 0.5  # 멈춤마다 벽시계는 크게
		b.attack.age += 0.06  # 틱 시간은 조금씩
		BossHush.defer(b, d)
	assert_bool(BossHush.defer(b, d)).is_false()  # 0.54초 틱 시간 → 시작 (멈춤 때문에 다시 재지 않음)
	EnemyAttack.clock = Callable()


## 연속기 사슬 뒤에 큰 한 방이 있으면 첫 단계 예고부터 주변을 멈춘다 (hush_whole_chain), 끄면 첫 단계엔 안 멈춘다.
func test_chain_with_big_hit_holds_from_first_part() -> void:
	var b: Enemy = sp.spawn_at(load("res://tests/data/waki_19_2e.tres"), Vector2.ZERO)  # 19.2 묶음 (기술 4개 12-13엔 큰 한 방으로 끝나는 사슬이 뽑기에만)
	b.set_physics_process(false)
	var all: Array = b.attack.patterns.duplicate()
	for ph in b.data.phases:
		all.append_array(ph.patterns)
	var first: EnemyAttackData = null
	for p: EnemyAttackData in all:
		if p and not BigHit.is_big(p) and BossHush.chain_has_big(p):
			first = p
			break
	assert_object(first).is_not_null()  # 왜군 대장에 큰 한 방으로 끝나는 연속기가 있다
	b.attack.data = first
	b.attack.state = EnemyAttack.State.READY
	assert_bool(b.attack.begin_windup(b.global_position, player)).is_true()
	var t := _other(TRASH)
	assert_bool(BossHush.holds(t)).is_true()
	var off := BossHushData.new()
	off.hush_whole_chain = false
	assert_bool(BossHush.holds(t, off)).is_false()
	b.attack.cancel()
	assert_bool(BossHush.holds(t)).is_false()


## 연속기 단계 사이 쉼(준비 + 이어치기 중)은 chain_gap_max초까지만 멈춘다 (화면 밖에서 다음 단계를 못 시작해도 풀림, 독립 검토).
func test_chain_gap_hold_is_capped() -> void:
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	var big: EnemyAttackData = BOSS.boss_feel.draw_pool.skills[1]  # 큰 돌진 (기술 4개 12-13: 뽑기)
	assert_bool(BigHit.is_big(big)).is_true()
	b.attack.data = big
	b.attack.state = EnemyAttack.State.READY
	b.attack._chained = true  # 앞 단계를 치고 다음(큰 한 방)을 기다리는 중
	b.attack._since_strike = 0.5
	var t := _other(TRASH)
	assert_bool(BossHush.holds(t)).is_true()
	b.attack._since_strike = 2.5  # 한참 못 시작함 (화면 밖 등)
	assert_bool(BossHush.holds(t)).is_false()
	b.attack._chained = false
