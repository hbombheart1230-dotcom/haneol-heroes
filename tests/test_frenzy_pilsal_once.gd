extends GdUnitTestSuite
## 광폭에서는 필살이 끝 무렵 절정 한 번 (12-22, BossPilsalClock.enter_frenzy): 광폭 전에 연 필살이 시작 전에 접혀도
## 되살아나지 않는다 (test/23 Codex 중간 1: _abort가 pending을 되돌려 외침 뒤 곧 한 번 + 15%에서 또 한 번).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")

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


func _beat() -> BigBeatData:
	var d := BigBeatData.new()
	var atk := EnemyAttackData.new()
	atk.kind = EnemyAttackData.Kind.SHOCKWAVE
	atk.trigger_range = 2000.0
	atk.windup = 1.0
	atk.radius = 120.0
	atk.recovery = 0.4
	atk.bypass_cap = true
	d.attack = atk
	d.every = 35.0
	d.first = 5.0
	d.cue = 0.5
	d.down_time = 2.5
	return d


## 필살 시계만 단 우두머리 (틀의 답·셈 없이 시계 흐름만): 줄 80%·39%, 되풀이 27초, 광폭 절정 15%.
func _clocked() -> Array:
	var b: Enemy = sp.spawn_at(UnframedBoss.of(BOSS), Vector2.ZERO)
	b.set_physics_process(false)
	b.attack.state = EnemyAttack.State.READY
	b.attack._cooldown = 0.0
	b.attack.hold(1000.0)  # 예고를 시작하지 않게 (열린 채 = 외침·기 모으기 중)
	var bb := BossBigBeat.attach(b, _beat())
	bb.clock = BossPilsalClock.new(PackedFloat32Array([0.8, 0.39]), 27.0, 0.15)
	bb.clock.min_gap = 15.0
	bb.clock.frenzy_repeat = 27.0
	bb.left = 0.0
	return [b, bb]


func _hp(b: Enemy, frac: float) -> void:
	b.health.current = int(b.health.max * frac)


func _wait(bb: BossBigBeat, secs: float) -> void:
	var t := 0.0
	while t < secs:
		bb.tick(0.25)
		t += 0.25


## 12-23 사용자 "필살 늘려": 광폭 전에 연 필살이 광폭으로 접혀도 사라지지 않고 다시 걸린다 (외침 뒤 조금 있다가).
func test_open_pilsal_cancelled_by_frenzy_comes_back() -> void:
	var r := _clocked()
	var b: Enemy = r[0]
	var bb: BossBigBeat = r[1]
	_hp(b, 0.79)
	bb.tick(0.05)
	assert_int(bb.state).is_equal(BossBigBeat.State.RUN)  # 첫 줄 필살이 열림 (아직 예고 전)
	assert_int(int(b.get_meta(BossBigBeat.COUNT, 0))).is_equal(1)
	_hp(b, 0.5)
	b.set_meta(BossFrenzy.META, true)
	b.attack.set_patterns(b.attack.patterns)  # 광폭이 공격 목록을 갈아 끼움 → 열린 필살이 접힘
	bb.tick(0.05)
	assert_int(bb.state).is_equal(BossBigBeat.State.WAIT)
	assert_bool(bb.clock.in_frenzy).is_true()
	assert_bool(bb.clock.pending).is_true()  # 걸린 채 남는다
	assert_bool(bb.clock.ready()).is_false()  # 외침 뒤 곧장은 아님
	_wait(bb, bb.clock.min_gap * BossPilsalClock.FRENZY_HOLD + bb.data.retry + 1.0)
	assert_int(bb.state).is_equal(BossBigBeat.State.RUN)  # 다시 열림


func test_climax_cancelled_before_start_is_kept() -> void:
	var r := _clocked()
	var b: Enemy = r[0]
	var bb: BossBigBeat = r[1]
	_hp(b, 0.5)
	b.set_meta(BossFrenzy.META, true)
	bb.tick(0.05)
	bb.clock.pending = false  # 광폭 전 줄 것·외침 뒤 미룸은 여기서 안 본다 (절정만)
	bb.clock.owed = 0
	bb.clock.gap_left = 0.0
	var n0 := int(b.get_meta(BossBigBeat.COUNT, 0))
	_hp(b, 0.14)
	bb.tick(0.05)
	assert_int(bb.state).is_equal(BossBigBeat.State.RUN)  # 절정이 열림
	b.attack.set_patterns(b.attack.patterns)  # 시작 전에 접힘 (단계 넘김 등)
	bb.tick(0.05)
	assert_int(bb.state).is_equal(BossBigBeat.State.WAIT)
	assert_bool(bb.clock.pending).is_true()  # 절정은 잃지 않는다
	_wait(bb, bb.data.retry + 1.0)
	assert_int(int(b.get_meta(BossBigBeat.COUNT, 0))).is_equal(n0 + 2)  # 절정 + 접힌 뒤 다시 연 것
	bb.clock.tick(0.05, bb.clock.frenzy_repeat - 12.0)
	assert_bool(bb.clock.pending).is_false()  # 되풀이 전에는 없음


## 시계만 (순수 로직): 접힌 필살은 언제든 돌려받는다.
func test_clock_give_back() -> void:
	var c := BossPilsalClock.new(PackedFloat32Array([0.8, 0.39]), 27.0, 0.15)
	c.tick(0.79, 0.1)
	c.take()
	c.give_back()
	assert_bool(c.pending).is_true()  # 광폭 전: 다시 건다
	c.take()
	c.enter_frenzy()
	c.give_back()
	assert_bool(c.pending).is_true()  # 광폭 전에 연 것도 다시 건다 (12-23: 사라지지 않음)
	c.take()
	c.tick(0.5, 0.1)
	c.tick(0.14, 0.1)
	c.take()
	c.give_back()
	assert_bool(c.pending).is_true()  # 절정: 다시 건다
	var old := BossPilsalClock.new(PackedFloat32Array([0.7]), 27.0)  # 절정 줄 없는 시계: 예전 그대로
	old.tick(0.6, 0.1)
	old.take()
	old.enter_frenzy()
	old.give_back()
	assert_bool(old.pending).is_true()


## 와키 실제 설정 (군기 답: 창 동안 싸우기 State.FIGHT): 창이 열린 채 광폭에 들면 창이 접히고, 광폭 동안 필살은 15%에서 한 번.
func test_waki_open_banner_window_closes_at_frenzy() -> void:
	var now := [100.0]
	EnemyAttack.clock = func() -> float: return now[0]
	var b: Enemy = sp.spawn_at(BossModePick.apply(BOSS), Vector2.ZERO)  # 게임 길: 와키 기본 = 아주 빠름 틀(군기 답)
	b.set_physics_process(false)
	b.attack.state = EnemyAttack.State.READY
	b.attack._cooldown = 0.0
	b.attack.hold(1000.0)
	var flag: Enemy = sp.spawn_at(BOSS, Vector2(200, 0))  # 와키 필살은 군기가 서 있어야 (flag_powers_pilsal)
	flag.set_physics_process(false)
	b.set_meta(BossFrame.PLANTS, [weakref(flag)])
	var bb := BossBigBeat.attach(b, b.data.boss_feel.big_beat)
	_hp(b, 0.69)
	bb.tick(0.05)
	assert_int(bb.state).is_equal(BossBigBeat.State.FIGHT)  # 군기 창이 열리고 싸우며 기다림
	assert_bool(BossPilsalAnswer.answering(b)).is_true()
	_hp(b, 0.5)
	b.set_meta(BossFrenzy.META, true)
	bb.tick(0.05)
	assert_int(bb.state).is_equal(BossBigBeat.State.WAIT)
	assert_bool(BossPilsalAnswer.answering(b)).is_false()
	assert_bool(bb.clock.pending).is_true()  # 12-23 '필살 늘려': 접힌 군기 필살은 사라지지 않는다
	assert_int(int(b.get_meta(BossBigBeat.COUNT, 0))).is_equal(0)  # 답을 못 본 채 접힘: 센 것을 되돌림
	_hp(b, 0.3)
	for i in 80:  # 외침 뒤 조금 있다가 다시 열림 (군기 답이 있는 큰 것으로)
		now[0] += 0.25
		bb.tick(0.25)
		if int(b.get_meta(BossBigBeat.COUNT, 0)) > 0:
			break
	assert_int(int(b.get_meta(BossBigBeat.COUNT, 0))).is_equal(1)
	assert_bool(b.has_meta(BossPilsalAnswer.SMALL)).is_false()


## 12-23 메인 "군기가 없어서 막히면 군기부터 꽂고 바로 필살로": 필살 차례인데 군기가 없으면 다음 공격이 군기 꽂기 (제 예고 그대로).
func test_waki_plants_first_when_the_pilsal_is_blocked() -> void:
	var b: Enemy = sp.spawn_at(BossModePick.apply(BOSS), Vector2.ZERO)
	b.set_physics_process(false)
	b.attack.state = EnemyAttack.State.READY
	b.attack._cooldown = 0.0
	b.attack.hold(1000.0)
	var bb := BossBigBeat.attach(b, b.data.boss_feel.big_beat)
	var plant := BossFlag.plant_attack(b)
	assert_object(plant).is_not_null()
	assert_float(plant.windup).is_greater_equal(0.5)  # 꽂기도 예고가 있어 피할 수 있다
	assert_bool(BossFlag.pilsal_blocked(b)).is_true()
	for other: EnemyAttackData in b.attack.patterns:
		if other != plant and other.kind != plant.kind:
			b.attack.data = other
			b.attack.last_kind = other.kind
			break
	_hp(b, 0.79)
	bb.tick(0.05)
	assert_int(bb.state).is_equal(BossBigBeat.State.WAIT)  # 필살은 아직
	assert_bool(bb.clock.pending).is_true()  # 걸린 채
	assert_object(b.attack.data).is_same(plant)  # 다음 공격 = 군기 꽂기
	assert_int(int(b.get_meta(BossFlag.PLANTS_FOR, 0))).is_equal(1)
	assert_bool(BossFlag.planting_for_pilsal(b)).is_true()  # 광폭 새 기술이 이 꽂기를 덮지 않는다
	bb.tick(0.05)
	assert_int(int(b.get_meta(BossFlag.PLANTS_FOR, 0))).is_equal(1)  # 한 번만 센다
	var flag: Enemy = sp.spawn_at(BOSS, Vector2(200, 0))
	flag.set_physics_process(false)
	b.set_meta(BossFrame.PLANTS, [weakref(flag)])
	BossFlag.on_plant(b, flag)
	assert_bool(BossFlag.planting_for_pilsal(b)).is_false()
	assert_bool(BossFlag.pilsal_blocked(b)).is_false()
