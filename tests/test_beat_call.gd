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


func before_test() -> void:
	BossSim.reset_globals()
	AttackTokens.clear()
	now = 100.0
	EnemyAttack.clock = func() -> float: return now
	d = TroopFlinch.data()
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


func _spawn(e_data: EnemyData, at: Vector2) -> Enemy:
	var e := sp.spawn_at(e_data, at)
	e.set_physics_process(false)
	return e


## 한 무리 (넷)를 줄에 세운다. 모두 칠 준비가 됐다.
func _squad(from: Vector2, mode: int) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for i in 4:
		var e := _spawn(SOLDIER, from.rotated((i - 1.5) * 0.25))
		e.attack._cooldown = 0.0
		out.append(e)
		_sense(e)
	sd.mode = mode
	return out


func _sense(e: Enemy) -> void:
	e._melee_context()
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
	_beat(d.cue_time + 0.01)
	assert_bool(_of(s).inside).is_true()
	assert_bool(_of(o).inside).is_false()
	assert_float(s[0].speed_scale()).is_equal_approx(d.rush_mult, 0.001)
	assert_float(o[0].speed_scale()).is_equal(1.0)
	assert_float(BeatCall.relay(now)).is_equal(1.0)


## 부른 무리가 제 차례로 먼저 들어와도 북소리에서 call_lead초 전에는 예고를 시작하지 않는다.
func test_no_tell_before_there_was_time_to_hear_it() -> void:
	var s := _squad(Vector2(0, -260), 0)
	_beat(0.0)
	GruntTurns.enter(_of(s), true, sd, now)
	var id := s[0].brain.id
	assert_bool(GruntTurns.holds(id, sd, now + d.call_lead - 0.01)).is_true()
	assert_bool(GruntTurns.holds(id, sd, now + d.call_lead + 0.01)).is_false()
	assert_float(d.call_lead).is_greater_equal(0.5)


## 어려움: 하나가 들어오고, 몰려오는 동안만 이어받는 사이가 짧다. 북잡이가 쓰러지면 바로 끝.
func test_hard_shortens_the_relay_only_while_it_lasts() -> void:
	var s := _squad(Vector2(0, -260), 1)
	_beat(0.0)
	assert_float(BeatCall.relay(now)).is_equal(1.0)
	_beat(d.cue_time + 0.01)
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
	_beat(d.cue_time + 0.01)
	assert_bool(_of(s).inside and _of(o).inside and not _of(near_it).inside).is_true()


## 이미 가득 찼으면 부르지 않는다: 아무도 몸을 낮추지 않고, 들어온 졸병의 걸음만 빨라진다.
func test_a_full_house_only_walks_faster() -> void:
	var a := _squad(Vector2(0, -110), 0)
	GruntTurns.enter(_of(a), true, sd, now)
	var b := _squad(Vector2(0, 110), 0)
	GruntTurns.enter(_of(b), true, sd, now)
	var w := _squad(Vector2(-260, 0), 0)
	assert_int(int(sd.at(sd.most))).is_equal(2)
	var age := a[0].reaction._age
	_beat(0.0)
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
	_beat(d.cue_time + 0.01)
	var came := _of(s).inside
	sd.most = PackedFloat32Array([2.0, 3.0, 4.0])
	assert_bool(came).is_false()
	for e in s:
		e.attack.hold(1.0)
		_sense(e)
	assert_array(BeatCall.pick(s, now, d)).is_empty()
