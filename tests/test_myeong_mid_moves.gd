extends GdUnitTestSuite
## 명량 중간 우두머리 셋 '한 수' (myeongnyang_mid_moves.md): 화염 무사 손 밖에서 드나들기 (범위 성장) · 쌍칼 무사 꽂힌 칼 터뜨리기
## (피한 뒤 제자리 반격) · 삿갓 낭인 되밀려 오기 (밀침). 체력·피해·속도는 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const INFERNO := "res://data/enemies/myeong_inferno.tres"
const SHADOW := "res://data/enemies/myeong_shadow.tres"
const RONIN := "res://data/enemies/myeong_ronin.tres"
const SOLDIER := "res://data/enemies/waegun_soldier.tres"
const DT := 1.0 / 60.0

var sp: EnemySpawner
var player: Player


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = load("res://data/heroes/yi_sun_sin.tres")
	add_child(player)
	player.set_physics_process(false)
	player.health.max = 100
	player.health.current = 100
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	sp.difficulty_mode = 2  # 지옥: 영웅 읽기·아군과 합 모두 켜짐 (보통 압박 판은 test_move_tier)
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	BossSim.reset_globals()
	EnemyAttack.active_windups = 0


func _spawn(path: String, at: Vector2) -> Enemy:
	var e := sp.spawn_at(load(path) as EnemyData, at)
	e.set_physics_process(false)
	return e


static func _chain(first: EnemyAttackData) -> Array:
	var out := []
	var a := first
	while a:
		out.append(a)
		a = a.follow_up
	return out


## 데이터: 셋이 제 한 수를 갖고, 중간 예고 규칙(0.8초 이상, 이어치기 빼고)을 지킨다.
func test_data_moves_wired() -> void:
	var inf := load(INFERNO) as EnemyData
	var sh := load(SHADOW) as EnemyData
	var ro := load(RONIN) as EnemyData
	assert_float(inf.behaviour.keep_outside_reach).is_greater(0.0)
	var shots := _chain(sh.patterns[1])  # ① 쌍칼 일섬 · ② 칼 던지기 3연 (중장 설계 12-13)
	assert_int(shots.size()).is_equal(4)  # 칼 셋 + 터뜨리기
	for i in 3:
		assert_bool((shots[i] as EnemyAttackData).stick_on_miss).is_true()
	var burst := shots[3] as EnemyAttackData
	assert_int(burst.marks.place).is_equal(BossMarkData.Place.STUCK)
	assert_float(burst.windup).is_greater_equal(0.8)
	assert_int(burst.damage).is_between(18, 22)  # 여러 자리 원 범위 (boss_skills §0)
	assert_float(burst.marks.radius).is_between(75.0, 85.0)
	assert_bool(ro.aura.push_return).is_true()
	assert_float(ro.aura.push_return_windup).is_greater_equal(0.8)
	# 체력·속도는 한산 본 그대로
	assert_int(inf.max_hp).is_equal((load("res://data/enemies/waegun_elite.tres") as EnemyData).max_hp)
	assert_float(sh.move_speed).is_equal((load("res://data/enemies/waegun_gunner_captain.tres") as EnemyData).move_speed)


## 영웅 손 닿는 거리: 4타 반경이 성장 단계로 커지면 따라 커진다.
func test_player_reach_grows_with_tap_level() -> void:
	var tap := (player.hero.kit.tap as SkillDef).duplicate() as SkillDef
	tap.vfx_level = 1
	var low := PlayerReach.tap_radius(tap)
	tap.vfx_level = 4
	var high := PlayerReach.tap_radius(tap)
	assert_float(low).is_greater(100.0)
	assert_float(high).is_greater(low)
	assert_float(PlayerReach.now(null)).is_equal(0.0)


## 화염 무사: 쉬는 동안엔 손 닿는 거리 + 여유 밖에 머물고, 공격이 곧이면 머무는 거리가 없다 (보통처럼 다가와 친다).
func test_inferno_keeps_outside_reach_while_resting() -> void:
	var e := _spawn(INFERNO, Vector2(0, 300))
	e.brain.ready_in = 2.0
	var keep := EnemySteer.outside_reach(e)
	assert_float(keep).is_greater_equal(e.data.behaviour.keep_outside_reach + e.body_radius)
	e.brain.ready_in = 0.1
	assert_float(EnemySteer.outside_reach(e)).is_equal(0.0)
	var soldier := _spawn(SOLDIER, Vector2(0, -300))  # 칸 없는 적은 영향 0
	soldier.brain.ready_in = 2.0
	assert_float(EnemySteer.outside_reach(soldier)).is_equal(0.0)


## 쌍칼 무사: 빗나간 칼은 쏠 때 영웅 자리에 꽂히고, 터뜨리기 예고가 그 자리마다 원을 깐다 (꽂힌 칼은 넘겨지면 다시 안 쓴다).
func test_stuck_blades_become_marks() -> void:
	var e := _spawn(SHADOW, Vector2(0, -400))
	var d := (e.data.patterns[0] if not e.data.patterns.is_empty() else e.data.attack) as EnemyAttackData
	var a := EnemyArrow.new()
	a.direction = Vector2.DOWN
	a.setup(player, e.global_position, d)
	a.shooter = e
	a.stick_at = 400.0  # 쏠 때 영웅까지
	sp.add_child(a)
	player.global_position = Vector2(200, 0)  # 영웅이 옆으로 피함
	var t := 0.0
	var done := false
	while t < 2.0 and not done:
		done = a.step(DT)
		t += DT
	a.free()
	assert_int(StuckBlade.count_of(e)).is_equal(1)
	var spots := StuckBlade.arm(e, 0.9)
	assert_int(spots.size()).is_equal(1)
	assert_float(spots[0].distance_to(Vector2(0, 0))).is_less(20.0)  # 쏠 때 영웅이 있던 자리
	assert_int(StuckBlade.count_of(e)).is_equal(0)  # 한 번 넘긴 칼은 다시 안 씀
	assert_int(StuckBlade.arm(e, 0.9).size()).is_equal(0)


## 맞은 칼은 꽂히지 않는다.
func test_hit_blade_does_not_stick() -> void:
	var e := _spawn(SHADOW, Vector2(0, -400))
	var d := (e.data.patterns[0] if not e.data.patterns.is_empty() else e.data.attack) as EnemyAttackData
	var a := EnemyArrow.new()
	a.direction = Vector2.DOWN
	a.setup(player, e.global_position, d)
	a.shooter = e
	a.stick_at = 400.0
	sp.add_child(a)
	player.global_position = Vector2.ZERO
	var t := 0.0
	while t < 2.0 and not a.step(DT):
		t += DT
	a.free()
	assert_int(StuckBlade.count_of(e)).is_equal(0)


## 삿갓 낭인 판단: 둘레 안 졸병이 크게 밀렸다 막 멈췄고 상한 안이면 되돌아온다. 작은 밀림·둘레 밖·쿨다운·상한·정예는 안 한다.
func test_push_return_want() -> void:
	var ro := _spawn(RONIN, Vector2.ZERO)
	var s := _spawn(SOLDIER, Vector2(100, 0))
	var a := ro.data.aura
	assert_bool(PushReturn.want(s, ro, a, 420.0, 0.3, true, 0)).is_true()
	assert_bool(PushReturn.want(s, ro, a, 150.0, 0.3, true, 0)).is_false()  # 평타 작은 밀림
	assert_bool(PushReturn.want(s, ro, a, 420.0, 3.0, true, 0)).is_false()  # 오래된 밀림
	assert_bool(PushReturn.want(s, ro, a, 420.0, 0.3, false, 0)).is_false()  # 쿨다운
	assert_bool(PushReturn.want(s, ro, a, 420.0, 0.3, true, a.push_return_cap)).is_false()  # 상한
	s.global_position = Vector2(a.radius + 50.0, 0)
	assert_bool(PushReturn.want(s, ro, a, 420.0, 0.3, true, 0)).is_false()  # 둘레 밖
	var elite := _spawn(INFERNO, Vector2(80, 0))
	assert_bool(PushReturn.want(elite, ro, a, 420.0, 0.3, true, 0)).is_false()


## 삿갓 낭인 한 틱: 해룡참 밀침(420)에 밀린 졸병이 멈추면 영웅 자리로 예고를 건다 (예고 0.8초 이상), 낭인이 기절이면 안 한다.
func test_push_return_tick_starts_windup() -> void:
	var ro := _spawn(RONIN, Vector2.ZERO)
	var s := _spawn(SOLDIER, Vector2(120, 0))
	player.global_position = Vector2(-20, 0)
	var haeryong: float = (player.hero.kit.tap as SkillDef).get("knockback")
	s.apply_knockback(Vector2(haeryong, 0))  # 진짜 기술 밀침 (적 넉백 배율이 곱해진 빠르기로 적힌다)
	assert_float(float(s.get_meta(PushReturn.PUSHED, 0.0))).is_greater_equal(ro.data.aura.push_return_min_speed)
	PushReturn.tick(ro, ro.data.aura)
	assert_int(s.attack.state).is_equal(EnemyAttack.State.READY)  # 아직 날아가는 중
	s.knockback = Vector2.ZERO
	ro.stun(1.0)
	PushReturn.tick(ro, ro.data.aura)
	assert_int(s.attack.state).is_equal(EnemyAttack.State.READY)  # 낭인 기절: 멎음
	ro._stun_left = 0.0
	s.apply_knockback(Vector2(haeryong, 0))
	s.knockback = Vector2.ZERO
	PushReturn.tick(ro, ro.data.aura)
	assert_int(s.attack.state).is_equal(EnemyAttack.State.WINDUP)
	assert_float(s.attack.target_point.distance_to(player.global_position)).is_less(1.0)
	assert_float(s.attack._windup_total).is_greater_equal(ro.data.aura.push_return_windup - 0.001)
	s.attack.cancel()
	PushReturn.tick(ro, ro.data.aura)  # 공격이 끝나 준비로 돌아오면 되돌아오는 중 표시가 지워져 상한을 먹지 않는다
	assert_bool(s.has_meta(PushReturn.RETURNING)).is_false()


## 너무 멀리 밀려 제 찌르기가 닿지 않으면 되돌아오지 않는다.
func test_push_return_skips_out_of_reach() -> void:
	var ro := _spawn(RONIN, Vector2.ZERO)
	var s := _spawn(SOLDIER, Vector2(200, 0))
	player.global_position = Vector2(-200, 0)  # 400px: 졸병 찌르기 170 + 여유 60 밖
	s.apply_knockback(Vector2(600, 0))
	s.knockback = Vector2.ZERO
	PushReturn.tick(ro, ro.data.aura)
	assert_int(s.attack.state).is_equal(EnemyAttack.State.READY)


## 셋째 칼도 터뜨리기에 든다: 터뜨리기 예고 시작(셋째 뒤 follow_gap)이 칼이 쏠 거리까지 날아가는 시간보다 늦다.
func test_third_blade_lands_before_burst_arms() -> void:
	var sh := load(SHADOW) as EnemyData
	var shots := _chain(sh.patterns[1])
	var third := shots[2] as EnemyAttackData
	assert_float(third.follow_gap).is_greater_equal(third.trigger_range / third.projectile_speed)


## 어려움+ 뽑기 묶음: 보통(단계 0·1)은 그대로, 단계 2(어려움 1칸)에서 하나·3부터 둘. 제어는 낭인 묶음에만 (무리 셋 합쳐 1).
## 값은 boss_skills §0 범위 안, 제어 예고 0.8초 이상.
func test_mid_draw_pools() -> void:
	var controls := 0
	for path in [INFERNO, SHADOW, RONIN]:
		var d := load(path) as EnemyData
		var pool := d.boss_feel.draw_pool
		assert_object(pool).is_not_null()
		assert_int(BossDraw.draws_for(pool, 0)).is_equal(0)
		assert_int(BossDraw.draws_for(pool, 1)).is_equal(0)
		assert_int(BossDraw.draws_for(pool, 2)).is_equal(1)
		assert_int(BossDraw.draws_for(pool, 3)).is_equal(2)
		assert_object(BossDraw.apply(d, 7, -1, 0, 0)).is_same(d)  # 보통: 원본 그대로
		var hard := BossDraw.apply(d, 7, -1, 2, 1)
		var own := d.patterns.size() if not d.patterns.is_empty() else 1
		assert_int(hard.patterns.size()).is_equal(own + 1)
		for s: EnemyAttackData in pool.skills:
			assert_str(s.draw_name).is_not_empty()
			assert_float(s.windup).is_greater_equal(0.8)
			if s.damage > 0:
				assert_int(s.damage).is_between(10, 25)
			if "control" in s.draw_tags:
				controls += 1
				assert_float(s.root_time).is_less_equal(1.0)
	assert_int(controls).is_equal(1)


## 쌍칼 무사 사슬: 칼 셋 → 터뜨리기 → 다시 칼 셋 (패턴 하나인 사슬이 끝 고리에 머물러 빈 터뜨리기만 되풀이하던 것, chain_restart).
func test_shadow_volley_restarts_after_burst() -> void:
	player.global_position = Vector2(0, 0)
	var e := _spawn(SHADOW, Vector2(0, -350))
	e.set_physics_process(true)
	var kinds: Array = []
	var st := -1
	for i in 60 * 18:  # ① 일섬이 끼어 사슬 사이가 길다
		await get_tree().physics_frame
		if e.attack.state != st:
			st = e.attack.state
			if st == EnemyAttack.State.WINDUP and e.attack.data.kind != EnemyAttackData.Kind.THRUST:  # ① 쌍칼 일섬은 빼고 사슬만
				kinds.append(int(e.attack.data.kind))
	var burst := kinds.find(int(EnemyAttackData.Kind.SLAM))
	assert_int(burst).is_equal(3)  # 칼 셋 뒤 터뜨리기
	# 그다음 다시 칼 (지옥 뽑기 수가 사이에 낄 수 있다)
	assert_bool(kinds.slice(burst + 1).has(int(EnemyAttackData.Kind.SHOOT))).is_true()
