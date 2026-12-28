extends GdUnitTestSuite
## 보스 틀 광폭 (BossFrameData.frenzy_*): 체력 50%에서 한 번, 7초 무적 + 그동안만 부르기, 채우기 없음,
## 돌아오면 쿨타임 ×0.85·이동 ×1.15·밀고 당기기 + 정예·중간 우두머리 (12-11 되돌림). 체력 문턱 대형 부르기(BossCalls)도 다시 (12-11). 틀 없는 우두머리는 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")
const FRAME := preload("res://data/combat/boss_frame.tres")

var sp: EnemySpawner
var player: Player


func before_test() -> void:
	FrenzyRoll.override = FrenzyRoll.legacy()  # 고정 문턱 전제 (광폭 뽑기 12-22는 test_frenzy_roll)
	BossSpeed.set_override = BossSpeedAfter.legacy_set()  # 틀·광폭 자료 빠르기 곱 길 (12-22 광폭 뒤 빠르기는 test_boss_speed_after)
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	FrenzyRoll.override = null
	BossSpeed.set_override = null
	BossSim.reset_globals()


func _boss(d: EnemyData = BOSS) -> Enemy:
	sp.boss_data = d
	var e := sp.spawn_boss()
	e.set_physics_process(false)
	e.global_position = Vector2.ZERO
	e.phase_invuln = 0.0
	e.attack.state = EnemyAttack.State.READY
	e.attack.hold_left = 0.0
	player.global_position = Vector2(0, 60)  # 붙어 있음 → 밀기
	return e


## 첫 광폭 새 기술(12-23)이 끝난 셈: 밀고 당기기·정예 부르기가 그 뒤로 미뤄진다.
func _skill_done(e: Enemy) -> void:
	BossFrenzySkill.tick(e, 0.016)
	var r := BossFrenzySkill.of(e)
	r._drop(e.attack)
	assert_bool(BossFrenzySkill.holds_first(e)).is_false()


func _roar_through(e: Enemy, secs: float) -> void:
	var t := 0.0
	while t < secs:
		BossFrenzyRoar.tick(e, 0.1)
		t += 0.1


func test_frenzy_at_half_invuln_no_heal_then_faster() -> void:
	var e := _boss()
	var cds: Array = e.attack.patterns.map(func(p: EnemyAttackData) -> float: return p.cooldown)
	var speed := e.move_speed
	e.health.current = int(e.health.max * 0.5)
	var hp := e.health.current
	assert_bool(BossFrenzy.check(e, 0.5)).is_true()  # 50%에서 (틀 없는 광폭은 25% 아래)
	assert_bool(BossFrenzyRoar.roaring(e)).is_true()
	assert_float(e.phase_invuln).is_greater_equal(FRAME.frenzy_invuln - 0.01)
	EnemyDamage.update_mult(e)
	assert_float(e._damage_mult).is_equal(0.0)  # 무적
	for i in cds.size():
		assert_float((e.attack.patterns[i] as EnemyAttackData).cooldown).is_equal_approx(float(cds[i]) * FRAME.frenzy_cooldown_mult, 0.001)
	_roar_through(e, FRAME.frenzy_invuln - 0.5)
	assert_bool(BossFrenzyRoar.roaring(e)).is_true()  # 아직 7초 안
	_roar_through(e, 0.7)
	assert_bool(BossFrenzyRoar.roaring(e)).is_false()
	assert_int(e.health.current).is_equal(hp)  # 채우기 없음
	assert_float(e.move_speed).is_equal_approx(speed * FRAME.frenzy_speed_mult, 0.01)
	var fd := BossFrenzy.data_of(e)
	assert_int(int(e.get_meta(BossFrenzyRoar.WANT, 0))).is_equal(fd.elite_by_level[clampi(sp.boss_level, 0, fd.elite_by_level.size() - 1)])  # 정예 다시 (12-11)
	assert_int(int(e.get_meta(BossFrenzyRoar.CALLED, 0))).is_equal(1)  # 외침 끝에 첫 정예


func test_shove_once_on_return() -> void:
	var e := _boss()
	e.health.current = int(e.health.max * 0.5)
	BossFrenzy.check(e, 0.5)
	e.attack.last_kind = -1
	BossFrenzyShove.tick(e, player)
	assert_bool(e.has_meta(BossFrenzyShove.META)).is_false()  # 무적 동안은 밀지 않음
	_roar_through(e, FRAME.frenzy_invuln + 0.2)
	e.attack.hold_left = 0.0
	player.global_position = Vector2(0, 600)
	BossFrenzyShove.tick(e, player)
	assert_bool(e.has_meta(BossFrenzyShove.META)).is_false()  # 첫 자리는 광폭 새 기술 (12-23)
	player.global_position = Vector2(0, 60)
	_skill_done(e)
	BossFrenzyShove.tick(e, player)
	assert_bool(e.has_meta(BossFrenzyShove.META)).is_false()  # 붙어 있으면 없음: 4기술 와키자카는 광폭 밀기가 없다 (방패 밀치기는 뽑기, 12-13)
	player.global_position = Vector2(0, 600)  # 멀리 → 갈고리 당기기 (② = 광폭 끌기)
	BossFrenzyShove.tick(e, player)
	assert_bool(e.has_meta(BossFrenzyShove.META)).is_true()  # 돌아와서 한 번
	var swapped := e.attack.data
	var at := float(e.get_meta(BossFrenzyShove.META))
	EnemyAttack.clock = func() -> float: return at + 60.0  # 5초마다가 아니라 한 번뿐
	e.attack.last_kind = -1
	e.attack.data = BOSS.patterns[0]
	BossFrenzyShove.tick(e, player)
	assert_float(float(e.get_meta(BossFrenzyShove.META))).is_equal(at)
	assert_object(e.attack.data).is_same(BOSS.patterns[0])
	assert_object(swapped).is_not_same(BOSS.patterns[0])
	EnemyAttack.clock = Callable()


func test_summons_only_during_window() -> void:
	var e := _boss()
	e.health.current = int(e.health.max * 0.5)
	BossFrenzy.check(e, 0.5)
	FrenzySummons.tick(e, sp, 0.1)
	assert_float(float(e.get_meta(FrenzySummons.TIMER, 0.0))).is_greater(0.0)  # 무적 동안 부르기 시계가 돈다
	_roar_through(e, FRAME.frenzy_invuln + 0.2)
	e.set_meta(FrenzySummons.TIMER, 0.0)
	FrenzySummons.tick(e, sp, 0.1)
	assert_float(float(e.get_meta(FrenzySummons.TIMER, 0.0))).is_equal(0.0)  # 끝나면 더 부르지 않는다


## 12-11 사용자 "사이드 몹이 쏟아졌는데 왜 없냐": 틀 우두머리도 체력 문턱 대형 (40·25·10% → 1·1·2줄, 상한 밖).
func test_boss_calls_back_for_framed() -> void:
	var st := load("res://data/stages/hansan_1592.tres") as StageTheme
	sp.set_waves((st.waves as WaveSetData).duplicate() as WaveSetData)
	var e: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	e.set_physics_process(false)
	e.health.current = roundi(e.health.max * 0.09)
	BossCalls.on_damaged(e)
	assert_int(int(e.get_meta(&"boss_calls", 0))).is_equal(3)
	var ws := sp.waves.data
	assert_array(Array(ws.boss_call_count)).is_equal([1, 1, 2])
	assert_int(ws.call_formation.count).is_equal(10)
	var u: Enemy = sp.spawn_at(UnframedBoss.of(BOSS), Vector2(300, 0))
	u.set_physics_process(false)
	u.health.current = roundi(u.health.max * 0.09)
	BossCalls.on_damaged(u)
	assert_int(int(u.get_meta(&"boss_calls", 0))).is_greater(0)


## 틀 없는 우두머리 하나 (boss_general): 큰 박자는 every초 시계, 무력화는 3초·배율, 광폭은 채우기, 단계 휘청 면역 그대로.
func test_unframed_boss_unchanged() -> void:
	var d := load("res://tests/data/galohan_19_2e.tres") as EnemyData  # 옛 갈로한 (틀 없음) — 4기술 갈로한은 틀이 붙음
	var e := _boss(d)
	var bb := BossBigBeat.of(e)
	if bb:
		assert_object(bb.clock).is_null()
	assert_float(BossBreak.mult(e)).is_equal(1.0)
	BossBreak.chip(e, e.poise.gauge_max * 10.0)
	assert_float(e._stun_left).is_greater_equal(BossBreak.DATA.break_time - 0.01)
	assert_float(BossBreak.mult(e)).is_equal(BossBreak.DATA.break_damage_mult)
	var f := BossFrenzy.data_of(e)
	if f:
		assert_bool(BossFrenzy.check(e, 0.5)).is_false()
		e.remove_meta(BossBreak.UNTIL)
		e._stun_left = 0.0
		e.attack.state = EnemyAttack.State.READY
		assert_bool(BossFrenzy.check(e, f.hp_frac - 0.01)).is_true()
		if f.heal_frac > 0.0:
			assert_bool(e.has_meta(BossFrenzyRoar.REFILL)).is_true()


## 빠름·아주 빠름 (메인 12-11): 외침 2초 (그동안만 무적·멈춤), 돌아온 뒤 shove_every초마다 밀고 당기기.
func test_fast_frames_short_roar_then_repeat_shove() -> void:
	for mode in ["fast", "vfast"]:
		var d := BossModePick.with_mode(BOSS, load("res://data/enemies/waki/mode_%s.tres" % mode))
		var f := d.boss_feel.frame
		assert_float(f.frenzy_invuln).is_equal(2.0)
		sp.boss_spawned_once = false
		var e := _boss(d)
		e.health.current = int(e.health.max * 0.5)
		BossFrenzy.check(e, 0.5)
		assert_float(e.attack.hold_left).is_equal_approx(2.0, 0.01)  # 외침 2초만 멈춤 (enter_hold 없음)
		_roar_through(e, 2.2)
		assert_bool(BossFrenzyRoar.roaring(e)).is_false()
		e.attack.hold_left = 0.0
		_skill_done(e)
		player.global_position = Vector2(0, 600)  # 멀리 → 갈고리 (기술 4개 12-13: 광폭 밀기 없음)
		e.attack.last_kind = -1
		BossFrenzyShove.tick(e, player)
		var at := float(e.get_meta(BossFrenzyShove.META))
		var every := BossFrenzy.data_of(e).shove_every
		e.attack.state = EnemyAttack.State.READY
		e.attack.last_kind = -1
		e.attack.data = d.patterns[0]
		EnemyAttack.clock = func() -> float: return at + every + 0.1
		BossFrenzyShove.tick(e, player)
		assert_float(float(e.get_meta(BossFrenzyShove.META))).is_greater(at)  # 다시 밀거나 당김
		assert_object(e.attack.data).is_not_same(d.patterns[0])
		EnemyAttack.clock = Callable()
		e.free()


## 광폭 당기기 차례를 필살이 쥐고 있던 자리에 써 버리지 않는다 (33, 갈로한 올가미가 여덟 판 중 네 판만 나옴).
func _ready_to_pull() -> Enemy:
	var e := _boss()
	e.health.current = int(e.health.max * 0.5)
	BossFrenzy.check(e, 0.5)
	_roar_through(e, FRAME.frenzy_invuln + 0.2)
	e.attack.hold_left = 0.0
	_skill_done(e)
	player.global_position = Vector2(0, 600)
	e.attack.last_kind = -1
	return e


func _big_first() -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SLAM
	return d


func test_pull_waits_out_a_finisher_that_came_first() -> void:
	var e := _ready_to_pull()
	var big := _big_first()
	e.attack.data = big
	e.attack.set_meta(BossBigBeat.LOCK, big)
	for i in 3:
		BossFrenzyShove.tick(e, player)
	assert_object(e.attack.data).is_same(big)
	assert_bool(e.has_meta(BossFrenzyShove.META)).is_false()  # 차례를 안 썼다
	e.attack.remove_meta(BossBigBeat.LOCK)
	e.attack.data = BOSS.patterns[0]
	BossFrenzyShove.tick(e, player)
	assert_bool(e.has_meta(BossFrenzyShove.META)).is_true()
	assert_int(int(e.attack.data.kind)).is_equal(int(EnemyAttackData.Kind.PULL))


func test_pull_comes_back_when_a_finisher_takes_its_slot() -> void:
	var e := _ready_to_pull()
	BossFrenzyShove.tick(e, player)
	assert_int(int(e.attack.data.kind)).is_equal(int(EnemyAttackData.Kind.PULL))
	var big := _big_first()  # 예고도 못 했는데 필살이 끼어듦
	e.attack.data = big
	e.attack.set_meta(BossBigBeat.LOCK, big)
	e.attack.state = EnemyAttack.State.WINDUP
	BossFrenzyShove.tick(e, player)
	assert_bool(e.has_meta(BossFrenzyShove.META)).is_false()
	e.attack.remove_meta(BossBigBeat.LOCK)
	e.attack.state = EnemyAttack.State.READY
	e.attack.data = BOSS.patterns[0]
	BossFrenzyShove.tick(e, player)
	assert_int(int(e.attack.data.kind)).is_equal(int(EnemyAttackData.Kind.PULL))


## 한 번 나간 당기기는 그 뒤 필살이 와도 다시 오지 않는다 (광폭에 한 번뿐인 틀).
func test_a_pull_that_went_out_is_not_given_back() -> void:
	var e := _ready_to_pull()
	BossFrenzyShove.tick(e, player)
	e.attack.state = EnemyAttack.State.WINDUP
	BossFrenzyShove.tick(e, player)
	var big := _big_first()
	e.attack.state = EnemyAttack.State.READY
	e.attack.data = big
	e.attack.set_meta(BossBigBeat.LOCK, big)
	BossFrenzyShove.tick(e, player)
	assert_bool(e.has_meta(BossFrenzyShove.META)).is_true()
	e.attack.remove_meta(BossBigBeat.LOCK)
	e.attack.last_kind = -1
	e.attack.data = BOSS.patterns[0]
	BossFrenzyShove.tick(e, player)
	assert_object(e.attack.data).is_same(BOSS.patterns[0])


## 적장 사냥: 제어 바로 뒤에는 기다리고, 제어 미루기가 다른 기술로 바꾸면 차례를 돌려받아 정확히 한 번 나간다.
func test_hunt_pull_goes_out_exactly_once() -> void:
	var e := _ready_to_pull()
	FoeHunt._active = true
	e.attack.set_meta(FoeHuntControl.WAS, true)
	BossFrenzyShove.tick(e, player)
	assert_bool(e.has_meta(BossFrenzyShove.META)).is_false()  # 제어 바로 뒤: 차례를 안 썼다
	e.attack.set_meta(FoeHuntControl.WAS, false)
	var out := 0
	for i in 6:
		BossFrenzyShove.tick(e, player)
		var pulls: bool = e.attack.data.kind == EnemyAttackData.Kind.PULL
		if i == 0:  # 예고 전에 다른 대장의 제어가 시작돼 미뤄졌다
			assert_bool(pulls).is_true()
			e.attack.data = BOSS.patterns[0]
			continue
		if pulls:
			out += 1
			e.attack.state = EnemyAttack.State.WINDUP
			BossFrenzyShove.tick(e, player)
			e.attack.state = EnemyAttack.State.READY
			e.attack.last_kind = -1
			e.attack.data = BOSS.patterns[0]
	FoeHunt._active = false
	assert_int(out).is_equal(1)
