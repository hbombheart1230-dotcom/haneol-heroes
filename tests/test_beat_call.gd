extends GdUnitTestSuite
## 북이 울리면 줄에서 기다리던 무리가 들어온다 (BeatCall, 메인 12-26). 보통 하나 · 어려움 하나 + 이어받는 사이 짧게 · 지옥 다른 쪽의 둘. 무리 최대는 안 넘는다.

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


## 0.5초 듣고, 그다음 들어온다. 부르지 않은 무리는 몸짓도 걸음도 없다.
func test_normal_calls_the_group_that_waited_longest() -> void:
	var s := _squad(Vector2(0, -260), 0)
	var o := _squad(Vector2(0, 260), 0)
	_of(s).since = 50.0
	_of(o).since = 60.0
	_beat(0.0)
	assert_array(drum.get_meta(BeatBuff.META)[5]).contains_exactly([_of(s)])
	assert_bool(_of(s).inside).is_false()
	_beat(d.call_time + 0.01)
	assert_bool(_of(s).inside).is_true()
	assert_bool(_of(o).inside).is_false()
	assert_float(s[0].speed_scale()).is_equal_approx(d.rush_mult, 0.001)
	assert_float(o[0].speed_scale()).is_equal(1.0)
	assert_float(BeatCall.relay(now)).is_equal(1.0)


## 부른 무리가 제 차례로 먼저 들어와도 둘째 번 북 전에는 예고를 시작하지 않는다.
func test_no_tell_before_there_was_time_to_hear_it() -> void:
	var s := _squad(Vector2(0, -260), 0)
	_beat(0.0)
	GruntTurns.enter(_of(s), true, sd, now)
	var id := s[0].brain.id
	assert_bool(GruntTurns.holds(id, sd, now + d.call_time - 0.01)).is_true()
	assert_bool(GruntTurns.holds(id, sd, now + d.call_time + 0.01)).is_false()
	assert_float(d.call_lead).is_greater_equal(0.5)


## 어려움: 하나가 들어오고, 몰려오는 동안만 이어받는 사이가 짧다. 북잡이가 쓰러지면 바로 끝.
func test_hard_shortens_the_relay_only_while_it_lasts() -> void:
	var s := _squad(Vector2(0, -260), 1)
	_beat(0.0)
	assert_float(BeatCall.relay(now)).is_equal(1.0)
	_beat(d.call_time + 0.01)
	assert_bool(_of(s).inside).is_true()
	assert_float(BeatCall.relay(now)).is_less(1.0)
	assert_float(BeatCall.relay(now + d.rush_time + 0.01)).is_equal(1.0)
	drum.health.kill()
	assert_float(BeatCall.relay(now)).is_equal(1.0)


## 지옥: 서로 다른 쪽의 둘. 자리가 하나뿐이면 하나.
func test_hell_calls_two_from_different_sides() -> void:
	var s := _squad(Vector2(0, -260), 2)
	var near_it := _squad(Vector2(0, -260).rotated(1.1), 2)
	var o := _squad(Vector2(0, 260), 2)
	_of(s).since = 50.0
	_of(near_it).since = 55.0
	_of(o).since = 60.0
	_beat(0.0)
	assert_array(drum.get_meta(BeatBuff.META)[5]).contains_exactly([_of(s), _of(o)])
	_beat(d.call_time + 0.01)
	assert_bool(_of(s).inside and _of(o).inside and not _of(near_it).inside).is_true()


## 이미 가득 찼으면 치지 않는다. (끄면 예전처럼 아무도 몸을 낮추지 않고, 들어온 졸병의 걸음만 빨라진다.)
func test_a_full_house_is_not_drummed_for() -> void:
	var a := _squad(Vector2(0, -110), 0)
	GruntTurns.enter(_of(a), true, sd, now)
	var b := _squad(Vector2(0, 110), 0)
	GruntTurns.enter(_of(b), true, sd, now)
	var w := _squad(Vector2(-260, 0), 0)
	assert_int(int(sd.at(sd.most))).is_equal(2)
	var age := a[0].reaction._age
	_beat(0.0)
	assert_bool(BeatBuff.busy(drum)).is_false()
	assert_float(a[0].speed_scale()).is_equal(1.0)
	d.only_calls = false
	_beat(d.look_gap + 0.01)
	assert_bool(BeatBuff.busy(drum)).is_true()  # 부를 수 없으니 기다리지 않고 제 주기대로
	assert_array(drum.get_meta(BeatBuff.META)[5]).is_empty()
	assert_float(a[0].reaction._age).is_equal(age)  # 몸짓 없음
	_beat(d.cue_time + 0.01)
	assert_bool(_of(w).inside).is_false()
	assert_float(a[0].speed_scale()).is_equal_approx(d.rush_mult, 0.001)
	assert_float(w[0].speed_scale()).is_equal(1.0)


## 듣는 사이 자리가 차면 들어오지 않는다. 모두 움찔한 무리는 부르지 않는다.
func test_the_limit_holds_when_the_place_filled_meanwhile() -> void:
	var s := _squad(Vector2(0, -260), 0)
	_beat(0.0)
	sd.most = PackedFloat32Array([0.0, 0.0, 0.0])
	_beat(d.call_time + 0.01)
	var came := _of(s).inside
	sd.most = PackedFloat32Array([2.0, 3.0, 4.0])
	assert_bool(came).is_false()
	for e in s:
		e.attack.hold(1.0)
		_sense(e)
	assert_array(BeatCall.pick(s, now, d)).is_empty()


## 몸짓 중에 맞거나 북잡이가 쓰러지면 아무도 들어오지 않고, 이어받는 사이도 그대로다.
func test_a_broken_drum_calls_nobody() -> void:
	var s := _squad(Vector2(0, -260), 1)
	_beat(0.0)
	drum.health.damage(1)
	_beat(d.call_time + 0.01)
	assert_bool(_of(s).inside).is_false()
	assert_float(BeatCall.relay(now)).is_equal(1.0)
	now += d.sit_time * 2.0  # 주저앉은 무리가 다 일어선 뒤
	for e in s:
		e.reaction.down_left = 0.0
	_cool(s, 0.0)
	drum.set_meta(BeatBuff.META, [BeatBuff.Phase.REST, now, [], 0, false, []])
	drum._freeze_left = 0.0  # 맞은 멈춤은 물리 틱이 풀어 준다 (여기서는 꺼 둠)
	if drum.reaction:
		drum.reaction.stagger_left = 0.0
	_beat(0.0)
	assert_array(drum.get_meta(BeatBuff.META)[5]).is_not_empty()
	drum.health.kill()
	now += d.call_time + 0.01
	assert_array(drum.get_meta(BeatBuff.META)[5]).is_empty()
	assert_bool(_of(s).inside).is_false()
	assert_float(BeatCall.relay(now)).is_equal(1.0)


## 어려움의 짧아진 사이는 정말 다음 무리를 앞당긴다 (GruntTurns.run).
func test_the_short_relay_brings_the_next_group_sooner() -> void:
	var a := _squad(Vector2(0, -110), 1)
	var b := _squad(Vector2(0, 260), 1)
	GruntTurns.enter(_of(a), true, sd, now)
	for e in b:
		_sense(e)
	_of(b).since = now - 10.0  # 줄에 다 섰다
	var t := now + sd.at(sd.next_after) * 0.75
	GruntTurns.run(sd, t)
	assert_bool(_of(b).inside).is_false()
	BeatCall.go([], t, d)
	GruntTurns.run(sd, t)
	assert_bool(_of(b).inside).is_true()


## 지옥이라도 자리가 하나면 하나만. 하나라도 움찔한 무리는 부르지 않는다.
func test_one_free_place_and_a_shaken_group() -> void:
	var s := _squad(Vector2(0, -260), 2)
	var o := _squad(Vector2(0, 260), 2)
	sd.most = PackedFloat32Array([1.0, 1.0, 1.0])
	var one := BeatCall.pick(s + o, now, d).size()
	sd.most = PackedFloat32Array([2.0, 3.0, 4.0])
	assert_int(one).is_equal(1)
	TroopFlinch.flinch(s[0], player.global_position, now, d)
	assert_array(BeatCall.pick(s + o, now, d)).contains_exactly([_of(o)])


## 무리 밖의 졸병 (먼 데서 맞고 내닫거나 휩쓰는 중)도 차례를 물을 수 있다.
func test_a_grunt_outside_any_group_may_ask() -> void:
	var s := _squad(Vector2(0, -260), 0)
	assert_bool(GruntTurns.holds(-12345, sd, now + 10.0)).is_false()
	(GruntSquads._men[s[0].brain.id] as GruntSquads.Man).struck_at = now + 10.0
	assert_bool(GruntTurns.holds(-12345, sd, now + 10.0)).is_true()  # 다른 졸병이 막 쳤으면 기다린다


## 듣던 졸병이 그사이 쓰러져 사라져도 오류 없이 이어진다.
func test_a_listener_may_vanish_before_the_rush() -> void:
	var s := _squad(Vector2(0, -260), 0)
	_beat(0.0)
	s[3].free()
	_beat(d.call_time + 0.01)
	assert_float(s[0].speed_scale()).is_equal_approx(d.rush_mult, 0.001)
	s[2].free()
	_beat(d.rush_time + 0.01)
	assert_float(s[0].speed_scale()).is_equal(1.0)


## 무리의 졸병이 모두 cool초 뒤에 칠 수 있다.
func _cool(s: Array[Enemy], cool: float) -> void:
	for e in s:
		e.attack._cooldown = cool
		_sense(e)


## 부를 무리가 없으면 치지 않고 조용히 살피다가, 생기면 곧 친다.
func test_the_drum_keeps_silent_until_there_is_someone_to_call() -> void:
	for i in 40:
		_beat(0.25)
		assert_bool(BeatBuff.busy(drum)).is_false()
	var s := _squad(Vector2(0, -260), 0)
	_cool(s, d.call_wait + sd.lead + 1.0)  # 2.5초 안에는 준비되지 않는다
	_beat(0.25)
	assert_bool(BeatBuff.busy(drum)).is_false()
	_cool(s, 0.0)
	_beat(d.look_gap + 0.01)
	assert_array(drum.get_meta(BeatBuff.META)[5]).contains_exactly([_of(s)])


## 지옥: 한 무리가 준비됐어도 곧 준비될 다른 쪽을 기다려 둘을 부른다.
func test_hell_waits_for_the_other_side() -> void:
	var s := _squad(Vector2(0, -260), 2)
	var o := _squad(Vector2(0, 260), 2)
	_cool(o, 1.5)
	_beat(0.0)
	assert_bool(BeatBuff.busy(drum)).is_false()
	_cool(o, 0.0)
	_beat(1.0)
	assert_array(drum.get_meta(BeatBuff.META)[5]).contains_exactly_in_any_order([_of(s), _of(o)])


## 기다려도 다른 쪽이 끝내 안 되면 하나로 울린다.
func test_hell_beats_with_one_after_the_wait() -> void:
	var s := _squad(Vector2(0, -260), 2)
	_cool(_squad(Vector2(0, 260), 2), sd.lead + 0.05)  # 끝까지 곧 준비될 듯한 무리
	_beat(d.call_wait - 0.1)
	assert_bool(BeatBuff.busy(drum)).is_false()
	_beat(0.2)
	assert_array(drum.get_meta(BeatBuff.META)[5]).contains_exactly([_of(s)])


## 움찔이 번져 오는 무리는 (몸짓 전이라도) 아직 부르지 않고, 풀리기를 기다린다.
func test_the_drum_waits_for_a_shaken_group() -> void:
	var s := _squad(Vector2(0, -260), 0)
	TroopFlinch._lock(s[0], now + 1.0)
	_beat(0.0)
	assert_bool(BeatBuff.busy(drum)).is_false()
	_beat(1.1)
	assert_array(drum.get_meta(BeatBuff.META)[5]).contains_exactly([_of(s)])


## 지옥이라도 짝이 될 무리가 없으면 바로 하나로 울린다.
func test_hell_does_not_wait_for_a_pair_that_cannot_come() -> void:
	var s := _squad(Vector2(0, -260), 2)
	_cool(_squad(Vector2(0, 260), 2), 9.0)
	_beat(0.0)
	assert_array(drum.get_meta(BeatBuff.META)[5]).contains_exactly([_of(s)])


## 북은 곧 준비될 무리를 기다렸다 친다. 걸음 둘레보다 먼 무리도 듣고 들어온다.
func test_the_drum_waits_for_someone_to_call() -> void:
	aura.radius = 100.0
	var s := _squad(Vector2(0, -260), 0)
	_cool(s, 1.5)
	_beat(0.5)
	assert_bool(BeatBuff.busy(drum)).is_false()
	_cool(s, 0.0)
	_beat(0.1)
	assert_bool(BeatBuff.busy(drum)).is_true()
	assert_array(drum.get_meta(BeatBuff.META)[5]).contains_exactly([_of(s)])
	_beat(d.call_time + 0.01)
	assert_bool(_of(s).inside).is_true()
	assert_float(s[0].speed_scale()).is_equal_approx(d.rush_mult, 0.001)


## 협공이 먼저: 적장 둘이 협공하는 동안은 기다렸다가 끝나면 부른다. pair_wait초가 지나도 안 끝나면 그냥 울린다.
func test_the_drum_waits_for_a_pair_to_finish() -> void:
	var s := _squad(Vector2(0, -260), 0)
	var foes := FoePairs.attach(sp)
	foes.set_physics_process(false)
	foes.step = FoePairs.Step.HERD
	_beat(d.call_wait + 0.1)
	assert_bool(BeatBuff.busy(drum)).is_false()
	foes.step = FoePairs.Step.REST
	_beat(0.1)
	assert_array(drum.get_meta(BeatBuff.META)[5]).contains_exactly([_of(s)])


func test_the_drum_does_not_wait_for_a_pair_forever() -> void:
	var s := _squad(Vector2(0, -260), 0)
	var foes := FoePairs.attach(sp)
	foes.set_physics_process(false)
	foes.step = FoePairs.Step.HERD
	_beat(d.pair_wait - 0.1)
	assert_bool(BeatBuff.busy(drum)).is_false()
	_beat(0.2)
	assert_array(drum.get_meta(BeatBuff.META)[5]).contains_exactly([_of(s)])
