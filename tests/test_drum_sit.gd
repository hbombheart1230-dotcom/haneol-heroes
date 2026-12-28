extends GdUnitTestSuite
## 부르는 북 (BeatBuff, 33): 두 번 치고, 부르는 동안 북잡이를 치거나 쓰러뜨리면 불린 무리가 주저앉는다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const DRUMMER := preload("res://data/enemies/waegun_drummer.tres")

var player: Player
var sp: EnemySpawner
var now := 0.0
var d: TroopMoraleData
var sd: GruntSquadData
var drum: Enemy
var aura: EnemyAuraData
var rest: PackedFloat32Array  ## 난이도별 부른 뒤 쉼 (시험 동안은 0, 따로 보는 시험만 되돌림)


func before_test() -> void:
	BossSim.reset_globals()
	AttackTokens.clear()
	now = 100.0
	EnemyAttack.clock = func() -> float: return now
	d = TroopFlinch.data()
	rest = d.call_rest
	d.call_rest = PackedFloat32Array([0.0, 0.0, 0.0])
	sd = GruntSquadData.get_default()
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
	drum = _spawn(DRUMMER, Vector2(300, 0))
	aura = drum.data.aura.duplicate()
	aura.radius = 2000.0
	drum.set_meta(BeatBuff.META, [BeatBuff.Phase.REST, now, [], 0, false, []])


func after_test() -> void:
	await get_tree().process_frame
	for c in sp.get_children():
		c.free()
	AttackTokens.clear()
	BossSim.reset_globals()
	sd.mode = 0
	d.only_calls = true
	d.call_rest = rest


func _spawn(e_data: EnemyData, at: Vector2) -> Enemy:
	var e := sp.spawn_at(e_data, at)
	e.set_physics_process(false)
	return e


## 한 무리 (넷)를 줄에 세운다. 모두 칠 준비가 됐다.
func _squad(from: Vector2, mode: int) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for i in 4:
		var e := _spawn(SOLDIER, from.rotated((i - 1.5) * 0.25))
		e.difficulty_mode = mode
		e.attack._cooldown = 0.0
		out.append(e)
		_sense(e)
	sd.mode = mode
	return out


func _sense(e: Enemy) -> void:
	EnemyMeleeContext.apply(e)
	var to := player.global_position - e.global_position
	e.brain.steer(to.normalized(), to.length())


func _of(s: Array[Enemy]) -> GruntSquads.Squad:
	return GruntSquads.squad_of(s[0].brain.id)


func _beat(secs: float) -> void:
	now += secs
	BeatBuff.tick(drum, aura)


func _sitting(s: Array[Enemy]) -> int:
	return s.filter(func(e: Enemy) -> bool: return e.reaction.is_down()).size()


## 첫 번에 몸을 낮추고, 다시 치켜들고, 둘째 번에 들어온다.
func test_the_calling_drum_beats_twice() -> void:
	var s := _squad(Vector2(0, -260), 0)
	var age := s[0].reaction._age
	_beat(0.0)
	var state: Array = drum.get_meta(BeatBuff.META)
	assert_int(int(state[4])).is_equal(0)
	assert_float(s[0].reaction._age).is_equal(age)  # 북이 울리기 전에는 그대로
	drum.remove_meta(&"pose")
	_beat(TroopLink.data().pose_lead + 0.01)
	assert_int(int(state[4])).is_equal(1)
	assert_float(s[0].reaction._age).is_equal(0.0)  # 첫 번에 몸을 낮춤
	assert_float(BufferMark.of(drum)._pulse).is_greater(0.0)
	assert_bool(s[0].has_meta(CommanderMoves.TELL_UNTIL)).is_true()  # 들어올 때까지 낮춘 채
	assert_bool(GruntTurns._can_go(_of(s), sd, now, true)).is_false()  # 제 차례로 먼저 들어오지 않는다
	BufferMark.of(drum)._pulse = 0.0
	_beat(d.call_time - 2.0 * TroopLink.data().pose_lead)
	assert_int(int(state[4])).is_equal(2)
	assert_bool(drum.has_meta(&"pose")).is_true()  # 다시 치켜듦
	assert_bool(_of(s).inside).is_false()
	_beat(TroopLink.data().pose_lead + 0.01)
	assert_bool(_of(s).inside).is_true()
	assert_float(BufferMark.of(drum)._pulse).is_greater(0.0)


## 몸짓 중에 치면: 불린 무리만 주저앉고, 부르지 않은 무리는 그대로.
func test_hitting_the_drummer_drops_only_the_called() -> void:
	var s := _squad(Vector2(0, -260), 0)
	var o := _squad(Vector2(0, 260), 0)
	_of(s).since = 50.0
	_of(o).since = 60.0
	_beat(0.0)
	_beat(0.3)
	drum.health.damage(1)
	_beat(0.01)
	assert_int(_sitting(s)).is_equal(4)
	assert_int(_sitting(o)).is_equal(0)
	assert_bool(BufferMark.of(drum).is_broken()).is_true()
	assert_bool(TroopFlinch.flinching(s[0])).is_true()
	assert_bool(s[0].attack.begin_windup(s[0].global_position, player)).is_false()
	assert_float(s[0].knockback.length()).is_equal(0.0)


## 몰려오는 중에 쳐도 주저앉고 빨라짐이 끝난다. 몰려옴이 끝난 뒤에 치면 아무 일도 없다.
func test_hitting_during_the_rush_also_works_but_not_after() -> void:
	var s := _squad(Vector2(0, -260), 0)
	_beat(0.0)
	_beat(d.call_time + 0.01)
	assert_float(s[0].speed_scale()).is_equal_approx(d.rush_mult, 0.001)
	drum.health.damage(1)
	_beat(0.1)
	assert_int(_sitting(s)).is_equal(4)
	assert_float(s[0].speed_scale()).is_equal(1.0)
	for e in s:
		e.reaction.down_left = 0.0
	drum.health.damage(1)
	_beat(0.1)
	assert_int(_sitting(s)).is_equal(0)


func test_a_finished_rush_can_not_be_broken() -> void:
	var s := _squad(Vector2(0, -260), 0)
	_beat(0.0)
	_beat(d.call_time + 0.01)
	_beat(d.rush_time + 0.01)
	drum.health.damage(1)
	_beat(0.1)
	assert_int(_sitting(s)).is_equal(0)
	assert_bool(BufferMark.of(drum).is_broken()).is_false()


func test_killing_the_drummer_drops_the_called_too() -> void:
	var s := _squad(Vector2(0, -260), 0)
	_beat(0.0)
	drum.health.kill()
	assert_int(_sitting(s)).is_equal(4)


## 눕지 않고 무너졌다가 되짚어 일어선다. 졸병마다 일어서는 때가 조금씩 다르다.
func test_a_sitting_man_sinks_and_rises_without_lying_down() -> void:
	var s := _squad(Vector2(0, -260), 0)
	assert_bool(TroopFlinch.sit(s[0], now, d)).is_true()
	assert_bool(TroopFlinch.sit(s[0], now, d)).is_false()  # 겹쳐 길어지지 않는다
	var r := s[0].reaction
	assert_float(r.down_total).is_between(d.sit_time * (1.0 - d.lock_jitter) - 0.01, d.sit_time * (1.0 + d.lock_jitter) + 0.01)
	assert_float(r.down_progress()).is_equal(0.0)
	r.down_left = r.down_total * 0.5
	assert_float(r.down_progress()).is_equal_approx(d.sit_depth, 0.001)
	r.down_left = 0.001
	assert_float(r.down_progress()).is_less(0.05)
	assert_float(r.down_lift()).is_equal(0.0)


## 부서졌던 표시는 북잡이가 다시 살피기 시작하면 돌아온다.
func test_the_mark_comes_back_after_the_rest() -> void:
	_squad(Vector2(0, -260), 0)
	_beat(0.0)
	drum.health.damage(1)
	_beat(0.01)
	assert_bool(BufferMark.of(drum).is_broken()).is_true()
	drum._freeze_left = 0.0
	if drum.reaction:
		drum.reaction.stagger_left = 0.0
	_beat(d.rest_time + 0.1)
	assert_bool(BufferMark.of(drum).is_broken()).is_false()


## 앉은 무리에게는 차례가 가지 않고, 칠 수 있는 다른 무리가 먼저 들어온다.
func test_a_seated_group_does_not_get_the_next_turn() -> void:
	var s := _squad(Vector2(0, -260), 0)
	var o := _squad(Vector2(0, 260), 0)
	_of(s).since = 50.0
	_of(o).since = 60.0
	for e in s:
		TroopFlinch.sit(e, now, d)
	assert_bool(GruntTurns._can_go(_of(s), sd, now, true)).is_false()
	assert_bool(GruntTurns._can_go(_of(o), sd, now, true)).is_true()


## 앉은 몸도 큰 한 방에는 넘어진다. 넘어진 뒤에는 앉은 깊이가 남지 않는다.
func test_a_seated_man_can_be_knocked_flat() -> void:
	var s := _squad(Vector2(0, -260), 0)
	TroopFlinch.sit(s[0], now, d)
	var r := s[0].reaction
	assert_bool(EnemyHits.knock_down(s[0])).is_true()
	r.down_left = r.down_total * 0.1
	assert_float(r.down_progress()).is_equal_approx(0.9, 0.001)


## 북 박자 (DrumVolley)도 앉은 몸을 끌어오지 않는다.
func test_the_volley_leaves_seated_men_alone() -> void:
	var s := _squad(Vector2(0, -260), 0)
	var v := drum.get_node("DrumVolley") as DrumVolley
	assert_bool(v._may_join(s[0], false)).is_true()
	TroopFlinch.sit(s[0], now, d)
	assert_bool(v._may_join(s[0], false)).is_false()


## 맞아 멈춘 사이 몰려옴이 끝나도 끊긴 것이고, 몰려옴이 끝난 뒤 쓰러지면 아무도 안 앉는다.
func test_a_freeze_neither_hides_a_break_nor_makes_one() -> void:
	var s := _squad(Vector2(0, -260), 0)
	_beat(0.0)
	_beat(d.call_time + 0.01)
	drum.health.damage(1)
	_beat(d.rush_time + 0.01)
	assert_int(_sitting(s)).is_equal(4)


func test_a_late_death_drops_nobody() -> void:
	var s := _squad(Vector2(0, -260), 0)
	_beat(0.0)
	_beat(d.call_time + 0.01)
	now += d.rush_time + 0.1  # 멈춰 있어 틱이 안 돌았다
	drum.health.kill()
	assert_int(_sitting(s)).is_equal(0)


## 표시 없는 꽂힌 군기는 32 그대로: 짧은 몸짓, 끊어도 안 주저앉음.
func test_a_planted_flag_keeps_its_old_beat() -> void:
	var s := _squad(Vector2(0, -260), 0)
	var m := BufferMark.of(drum)
	drum.remove_child(m)
	m.free()
	_beat(0.0)
	assert_float(float(drum.get_meta(BeatBuff.META)[1]) - now).is_equal_approx(d.cue_time, 0.001)
	_beat(0.1)
	drum.health.damage(1)
	_beat(0.01)
	assert_int(_sitting(s)).is_equal(0)
	assert_bool(BeatBuff.busy(drum)).is_false()


## 한 번 부른 북은 보통 20초, 어려움 40초 안에 다시 부르지 않는다. 지옥은 쉼만 끝나면 또 부른다 (옛 북보다 훨씬 아프지 않게, 12-28).
func test_the_normal_drum_rests_long_between_calls() -> void:
	assert_array(Array(rest)).is_equal([20.0, 40.0, 0.0])
	for mode: int in [0, 1, 2]:
		d.call_rest = rest
		drum.difficulty_mode = mode
		drum.remove_meta(BeatBuff.CALL_FROM)
		drum.set_meta(BeatBuff.META, [BeatBuff.Phase.REST, now, [], 0, false, []])
		var s := _squad(Vector2(0, -260), mode)
		_beat(0.0)
		assert_int(int(drum.get_meta(BeatBuff.META)[0])).is_equal(BeatBuff.Phase.CUE)
		_beat(d.call_time + 0.01)
		assert_bool(_of(s).inside).is_true()
		GruntTurns.enter(_of(s), false, sd, now)
		drum.set_meta(BeatBuff.META, [BeatBuff.Phase.REST, now, [], 0, false, []])  # 쉼이 끝난 때로
		now += 5.0
		for e in s:
			_sense(e)
		_beat(0.0)
		assert_int(int(drum.get_meta(BeatBuff.META)[0])).override_failure_message("난이도 %d, 5초 뒤" % mode).is_equal(BeatBuff.Phase.REST if mode < 2 else BeatBuff.Phase.CUE)
		drum.set_meta(BeatBuff.META, [BeatBuff.Phase.REST, now, [], 0, false, []])
		now += maxf(rest[mode], 20.0) - 4.0
		for e in s:
			_sense(e)
		_of(s).coming_at = -INF
		_beat(0.0)
		assert_int(int(drum.get_meta(BeatBuff.META)[0])).override_failure_message("난이도 %d, 쉼이 끝난 뒤" % mode).is_equal(BeatBuff.Phase.CUE)
		for e in s:
			e.free()


## 부르는 동안 다른 무리가 제 차례로 끼어들어 자리를 채우지 않는다: 두 번 친 북에는 늘 불린 무리가 들어온다. 끊기면 자리는 바로 풀린다.
func test_the_called_squads_place_is_kept() -> void:
	for cut_it: bool in [false, true]:
		GruntSquads.clear()
		drum.set_meta(BeatBuff.META, [BeatBuff.Phase.REST, now, [], 0, false, []])
		var front := _squad(Vector2(-260, 0), 0)
		var called := _squad(Vector2(0, -260), 0)
		var other := _squad(Vector2(0, 260), 0)
		GruntTurns.enter(_of(front), true, sd, now - 0.5)
		_of(called).since = 50.0
		_of(other).since = 60.0
		_beat(0.0)
		assert_int(GruntTurns.coming(now)).is_equal(1)
		now += 0.6  # 앞 무리가 들어온 지 next_after를 넘겼다
		GruntTurns.run(sd, now)
		assert_bool(_of(other).inside).is_false()
		if cut_it:
			drum.health.damage(1)
			_beat(0.01)
			assert_int(GruntTurns.coming(now)).is_equal(0)
			assert_float(float(drum.get_meta(BeatBuff.CALL_FROM))).is_greater_equal(now)
		else:
			_beat(0.05)
			_beat(d.call_time - 0.64)  # 부르기 시작한 뒤 call_time + 0.01
			assert_bool(_of(called).inside).is_true()
			assert_int(GruntTurns.coming(now)).is_equal(0)
		for e in front + called + other:
			e.free()
