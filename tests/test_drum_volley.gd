extends GdUnitTestSuite
## 북 박자 맞춰 일제히 치기 (B3 북잡이 성질, 사용자 결정 2026-11-30): 둥·둥·둥 박자, 마지막 박자에 둘레 잡몹이 함께 겨눔,
## 닿지 않는 몹은 뛰어듦, 정예·먼 몹은 빠짐, 끊기면 처음부터, 수치(속도·체력·피해)는 그대로, 북잡이와 함께 지워짐.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const DRUMMER := "res://data/enemies/waegun_drummer.tres"
const TRAIT := "res://data/enemies/traits/drum_volley.tres"

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	BossSim.reset_globals()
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
	BossSim.reset_globals()


func _drummer() -> Array:
	var t := load(TRAIT) as MidBossTraitData
	var traits: Array[MidBossTraitData] = [t]
	var e := sp.spawn_at(load(DRUMMER) as EnemyData, Vector2(0, -200))
	e.set_physics_process(false)
	MidBossTraits.after_spawn(e, traits)
	var v := e.get_node("DrumVolley") as DrumVolley
	v.set_physics_process(false)
	return [e, v, t.drum_volley]


func _beat_until_strike(v: DrumVolley, d: DrumVolleyData) -> Array[int]:
	var beats: Array[int] = []
	var t := 0.0
	while t < d.first_delay + d.beat_gap * d.beats + 0.5:
		var b := v.tick(0.05)
		if b > 0:
			beats.append(b)
		if b >= d.beats:
			break
		t += 0.05
	return beats


func test_three_beats_then_nearby_soldiers_wind_up_together() -> void:
	var r := _drummer()
	var v: DrumVolley = r[1]
	var d: DrumVolleyData = r[2]
	var near := sp.spawn_at(SOLDIER, Vector2(30, 0))  # 영웅 곁: 공격이 닿는다
	var near2 := sp.spawn_at(SOLDIER, Vector2(-30, 0))
	var far := sp.spawn_at(SOLDIER, Vector2(0, -420))  # 북잡이 둘레(320) 안, 영웅에게는 안 닿음 → 뛰어듦
	var out := sp.spawn_at(SOLDIER, Vector2(0, 900))  # 둘레 밖: 그대로
	for o in [near, near2, far, out]:
		o.set_physics_process(false)
	var speed := near.data.move_speed
	assert_array(_beat_until_strike(v, d)).is_equal([1, 2, 3])
	assert_int(near.attack.state).is_equal(EnemyAttack.State.WINDUP)
	assert_int(near2.attack.state).is_equal(EnemyAttack.State.WINDUP)
	assert_float(far.knockback.y).is_greater(0.0)  # 영웅(아래) 쪽으로
	assert_int(out.attack.state).is_equal(EnemyAttack.State.READY)
	assert_vector(out.knockback).is_equal(Vector2.ZERO)
	assert_float(near.data.move_speed).is_equal(speed)  # 수치는 그대로
	assert_float(near.speed_scale()).is_equal(1.0)


func test_elites_skip_and_joiners_are_capped() -> void:
	var r := _drummer()
	var v: DrumVolley = r[1]
	var d: DrumVolleyData = r[2]
	var elite_data := SOLDIER.duplicate() as EnemyData
	elite_data.is_elite = true
	var elite := sp.spawn_at(elite_data, Vector2(0, 30))
	elite.set_physics_process(false)
	var ranked := sp.spawn_at(SOLDIER, Vector2(40, 30))  # 대형 몹: 대형 박자를 따른다
	ranked.set_physics_process(false)
	ranked.formation = FormationBrain.new(FormationData.new(), sp, Vector2.ZERO, Vector2.RIGHT)
	for i in d.max_joiners + 3:
		sp.spawn_at(SOLDIER, Vector2(-120 + i * 20, 20)).set_physics_process(false)
	_beat_until_strike(v, d)
	assert_int(elite.attack.state).is_equal(EnemyAttack.State.READY)
	assert_int(ranked.attack.state).is_equal(EnemyAttack.State.READY)
	var winding := 0
	for n in get_tree().get_nodes_in_group(Enemy.GROUP):
		var o := n as Enemy
		if o and o.attack and o.attack.state == EnemyAttack.State.WINDUP:
			winding += 1
	assert_int(winding).is_less_equal(d.max_joiners)
	assert_int(winding).is_greater(0)


func test_stunned_drummer_restarts_the_count() -> void:
	var r := _drummer()
	var e: Enemy = r[0]
	var v: DrumVolley = r[1]
	var d: DrumVolleyData = r[2]
	var got := 0
	while got == 0:
		got = v.tick(0.05)
	assert_int(got).is_equal(1)
	e.stun(1.0)
	assert_int(v.tick(0.05)).is_equal(0)
	e._stun_left = 0.0
	var next := 0
	while next == 0:
		next = v.tick(0.05)
	assert_int(next).is_equal(1)  # 반쯤 친 박자로 덤비지 않고 처음부터
	assert_int(d.beats).is_equal(3)


func test_drum_leaves_with_drummer_and_normal_beats_without_joiners() -> void:
	var r := _drummer()
	var e: Enemy = r[0]
	var v: DrumVolley = r[1]
	assert_object(v.get_parent()).is_same(e)
	MidBossTraits.after_spawn(e, [load(TRAIT)] as Array[MidBossTraitData])  # 두 번 입혀도 하나
	assert_int(e.find_children("DrumVolley", "", false, false).size()).is_equal(1)
	var plain := sp.spawn_at(load(DRUMMER) as EnemyData, Vector2(300, 0))
	var pv := plain.get_node_or_null("DrumVolley") as DrumVolley  # 보통도 북을 친다 (철포 대장 박자, 2026-12-01 안 한1)
	assert_object(pv).is_not_null()
	assert_int(pv.data.max_joiners).is_equal(0)  # 보통: 잡몹은 덤비지 않는다 (성질 박자만 잡몹을 부름)


## 박자 한 번에 철포 대장 3연발 전체 (메인 결정 2026-12-01): 북잡이가 곁에 있어도 이어치기 2·3발은 붙잡지 않는다.
## 예전엔 beat_hold가 이어치기 다음 타도 막아 박자마다 첫 발만 나갔다 (독립 검토 7fbfd4b7).
func test_one_beat_releases_the_whole_captain_burst() -> void:
	var cap := sp.spawn_at(load("res://data/enemies/waegun_gunner_captain.tres") as EnemyData, Vector2(0, -300))
	cap.set_physics_process(false)
	var drum := sp.spawn_at(load(DRUMMER) as EnemyData, Vector2(200, -300))
	drum.set_physics_process(false)
	var dv := drum.get_node("DrumVolley") as DrumVolley
	assert_bool(bool(cap.attack.beat_hold.call())).is_true()  # 북잡이 곁: 스스로는 안 쏨
	cap.attack.state = EnemyAttack.State.READY
	dv.strike()
	assert_int(cap.attack.state).is_equal(EnemyAttack.State.WINDUP)  # 박자에 첫 발
	var windups := 1
	var prev := cap.attack.state
	var t := 0.0
	while t < 7.0:  # 3발째 회복 1.2 + 쿨타임 2.2 → 6.2초에 READY: 그 뒤 박자를 기다리는지까지
		t += 1.0 / 60.0
		cap.attack.tick(1.0 / 60.0, cap.global_position, player)
		if cap.attack.state == EnemyAttack.State.WINDUP and prev != EnemyAttack.State.WINDUP:
			windups += 1
		prev = cap.attack.state
	assert_bool(bool(cap.attack.beat_hold.call())).is_true()  # 북잡이는 그대로 곁에
	assert_int(windups).is_equal(3)  # 2·3발도 이어서, 그 뒤는 다음 박자까지 기다림


## 북이 끊기면 (북잡이 휘청) 철포 대장은 북을 기다리지 않고 혼자 쏜다 — 다음 마지막 박자 뒤엔 다시 박자 (2026-12-03: 끊긴 북을
## 기다리느라 solo_after 8초까지 서 있었다, 한산 셋 세종 막힘 9.55초).
func test_broken_drum_lets_captain_fire_alone() -> void:
	var cap := sp.spawn_at(load("res://data/enemies/waegun_gunner_captain.tres") as EnemyData, Vector2(0, -300))
	cap.set_physics_process(false)
	var drum := sp.spawn_at(load(DRUMMER) as EnemyData, Vector2(200, -300))
	drum.set_physics_process(false)
	var dv := drum.get_node("DrumVolley") as DrumVolley
	assert_bool(bool(cap.attack.beat_hold.call())).is_true()
	drum._stun_left = 1.0  # 휘청 (stun()은 저항·연출 노드까지 — 여기선 상태만)
	assert_bool(bool(cap.attack.beat_hold.call())).override_failure_message("휘청인 북잡이는 안 붙잡음").is_false()
	dv.tick(0.05)
	drum._stun_left = 0.0
	assert_bool(dv.broken).is_true()
	assert_bool(bool(cap.attack.beat_hold.call())).override_failure_message("끊긴 북: 다음 마지막 박자까지 혼자").is_false()
	dv.strike()
	assert_bool(dv.broken).is_false()
	assert_bool(bool(cap.attack.beat_hold.call())).override_failure_message("다시 끝까지 쳤으면 박자를 기다림").is_true()
	cap.attack.cancel()  # strike()가 건 겨눔을 거둔다 (예고 노드가 남지 않게)


## 뛰어들 잡몹은 마지막 박자 앞 박에 몸을 낮춘다 (그림만, 메인 12-22). 닿는 몹은 제 예고가 있으니 그대로.
func test_pouncers_crouch_one_beat_before() -> void:
	var r := _drummer()
	var v: DrumVolley = r[1]
	var d: DrumVolleyData = r[2]
	var near := sp.spawn_at(SOLDIER, Vector2(30, 0))
	var far := sp.spawn_at(SOLDIER, Vector2(0, -420))
	for o in [near, far]:
		o.set_physics_process(false)
	for i in 200:
		if v.tick(0.05) == d.beats - 1:
			break
	assert_bool(far.has_meta(CommanderMoves.TELL_UNTIL)).is_true()
	assert_bool(near.has_meta(CommanderMoves.TELL_UNTIL)).is_false()
	assert_float(far.knockback.length()).is_equal(0.0)  # 아직 뛰지 않음
