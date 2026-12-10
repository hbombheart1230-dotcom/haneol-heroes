extends GdUnitTestSuite
## 광폭 중 부르기 (FrenzySummons, 시험판 9 "몹 막 불러, 대형도 막 불러, 정하지 말고"): 켜지는 순간과 summon_every초마다
## 무대 물결에서 잡몹 무리·원거리 대형을 무작위로. 부르기 한 번 = 공용 부르기 줄(CallQueue) 묶음 하나, 먹 번짐 예고(warn_spawn) 뒤.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSSES := ["res://data/enemies/waegun_commander.tres", "res://data/enemies/boss_general.tres",
	"res://data/enemies/jurchen_chieftain.tres", "res://data/enemies/cc_frog.tres"]

var sp: EnemySpawner
var player: Player


func before_test() -> void:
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
	sp.rng.seed = 5
	add_child(sp)
	sp.set_physics_process(false)


var _cap_restore: Dictionary = {}  # 이 시험이 잠깐 끈 공유 데이터 alive_cap (데이터 → 원래 값)


func after_test() -> void:
	BossSim.reset_globals()
	for f: BossFrenzyData in _cap_restore:
		f.alive_cap = _cap_restore[f]
	_cap_restore.clear()


func _boss(path: String) -> Enemy:
	var d := UnframedBoss.of(load(path) as EnemyData)  # 공용 광폭 부르기 (보스 틀은 무적 동안만, test_boss_frame_frenzy)
	sp.boss_data = d
	var st := SimBuild.stage_of(d)
	sp.set_meta(FrenzySummons.POOL, st.waves)
	var e := sp.spawn_boss()
	e.set_physics_process(false)
	return e


func test_every_boss_calls_from_its_stage() -> void:
	for path: String in BOSSES:
		var d := load(path) as EnemyData
		var f := d.boss_feel.frenzy
		assert_float(f.summon_every).override_failure_message(path).is_greater(0.0)
		var st := SimBuild.stage_of(d)
		assert_object(st).override_failure_message(path).is_not_null()
		assert_int(st.waves.waves.size()).is_greater(0)


func test_nothing_before_frenzy_then_at_once_and_every_n_seconds() -> void:
	var e := _boss(BOSSES[0])
	var f := BossFrenzy.data_of(e)
	_cap_restore[f] = f.alive_cap
	f.alive_cap = 0  # 박자만 본다 (상한은 test_alive_cap_stops_runaway_calls)
	FrenzySummons.tick(e, sp, 0.1)
	assert_int(FrenzySummons.extra_alive(e, sp)).is_equal(0)  # 광폭 전엔 없음
	BossFrenzy.check(e, 0.2)
	e.phase_invuln = 0.0  # 광폭 채우기 외침의 무적이 끝난 셈 (부르기는 무적 동안 줄에서 기다린다)
	FrenzySummons.tick(e, sp, 0.016)
	var first := FrenzySummons.extra_alive(e, sp)
	assert_int(first).is_greater(0)  # 켜지는 순간 바로
	assert_float(float(e.get_meta(FrenzySummons.TIMER))).is_equal_approx(f.summon_every, 0.02)
	FrenzySummons.tick(e, sp, f.summon_every * 0.5)
	assert_int(FrenzySummons.extra_alive(e, sp)).is_equal(first)  # 아직
	sp.call_queue.tick(CallQueueData.get_default().burst_gap + 0.01)  # 첫 부르기가 대형이면 줄이 쉰다 (생성기 tick이 굴린다)
	FrenzySummons.tick(e, sp, f.summon_every * 0.6)
	assert_int(FrenzySummons.extra_alive(e, sp)).is_greater(first)  # 다음 부르기


## 공용 부르기 줄 (메인 결정): 한 순간 burst_max(2) 묶음까지 바로, 나머지는 줄 — burst_gap 뒤 차례. 화면 전체 상한은 없다.
func test_shares_the_call_queue_burst() -> void:
	var e := _boss(BOSSES[0])
	var f := BossFrenzy.data_of(e).duplicate() as BossFrenzyData
	f.formation_chance = 0.0  # 무리만: 대형은 한 순간에 하나라 따로 (test_call_queue)
	var q := CallQueueData.get_default()
	BossFrenzy.check(e, 0.2)
	e.phase_invuln = 0.0  # 광폭 채우기 외침의 무적이 끝난 셈 (부르기는 무적 동안 줄에서 기다린다)
	for i in q.burst_max + 1:
		FrenzySummons.queue(e, sp, f)
	assert_int(sp.call_queue.pending()).is_equal(1)  # 한 묶음은 줄에
	var before := FrenzySummons.extra_alive(e, sp)
	sp.call_queue.tick(q.burst_gap + 0.01)
	assert_int(sp.call_queue.pending()).is_equal(0)
	assert_int(FrenzySummons.extra_alive(e, sp)).is_greater(before)


## 줄 차례에 다시 본다: 우두머리가 죽었거나 구역을 넘겼으면 버리고, 단계 전환 무적 중이면 미룬다 (BossCalls와 같은 규칙).
func test_queued_turn_rechecks() -> void:
	var e := _boss(BOSSES[0])
	var f := BossFrenzy.data_of(e)
	BossFrenzy.check(e, 0.2)
	e.phase_invuln = 0.0  # 광폭 채우기 외침의 무적이 끝난 셈 (부르기는 무적 동안 줄에서 기다린다)
	e.phase_invuln = 1.0
	FrenzySummons.queue(e, sp, f)
	assert_int(sp.call_queue.pending()).is_equal(1)  # 미룸 (줄 앞에 그대로)
	assert_int(FrenzySummons.extra_alive(e, sp)).is_equal(0)
	sp.zone_gen += 1  # 구역 넘김
	e.phase_invuln = 0.0
	sp.call_queue.tick(0.01)
	assert_int(sp.call_queue.pending()).is_equal(0)  # 버림
	assert_int(FrenzySummons.extra_alive(e, sp)).is_equal(0)
	e.health.kill()  # 죽은 뒤 (빈 줄이면 넣는 즉시 차례): 버린다
	FrenzySummons.queue(e, sp, f)
	sp.call_queue.tick(0.01)
	assert_int(sp.call_queue.pending()).is_equal(0)
	assert_int(FrenzySummons.extra_alive(e, sp)).is_equal(0)


func test_picks_vary_with_the_seed() -> void:
	var seen := {}
	for s in 8:
		before_test()
		sp.rng.seed = 100 + s
		var e := _boss(BOSSES[0])
		var f := BossFrenzy.data_of(e)
		BossFrenzy.check(e, 0.2)
		e.phase_invuln = 0.0  # 광폭 채우기 외침의 무적이 끝난 셈 (부르기는 무적 동안 줄에서 기다린다)
		var n := FrenzySummons.call_once(e, sp, f)
		var first := Vector2.INF
		for c in sp.get_children():
			if c is SpawnWarning:
				first = (c as SpawnWarning).position.snapped(Vector2(40, 40))
				break
		seen["%d:%d:%s" % [n, sp.formations.size(), str(first)]] = true  # 몇 마리·대형 여부·자리
	assert_int(seen.size()).override_failure_message(str(seen.keys())).is_greater(1)  # 고정된 무리가 아니다


func test_formation_only_when_none_alive() -> void:
	var e := _boss(BOSSES[0])
	var f := BossFrenzy.data_of(e).duplicate() as BossFrenzyData
	f.formation_chance = 1.0
	BossFrenzy.check(e, 0.2)
	e.phase_invuln = 0.0  # 광폭 채우기 외침의 무적이 끝난 셈 (부르기는 무적 동안 줄에서 기다린다)
	FrenzySummons.call_once(e, sp, f)
	assert_int(sp.formations.size()).is_equal(1)
	FrenzySummons.call_once(e, sp, f)  # 살아 있는 대형이 있으면 무리로
	assert_int(sp.formations.size()).is_equal(1)


func _warn_spots() -> PackedVector2Array:
	var out := PackedVector2Array()
	for c in sp.get_children():
		if c is SpawnWarning:
			out.append((c as SpawnWarning).position)
	return out


## 같은 씨앗 두 번 → 같은 무리·같은 자리 (결정성).
func test_same_seed_same_summons() -> void:
	var runs: Array = []
	for k in 2:
		before_test()
		sp.rng.seed = 777
		var e := _boss(BOSSES[1])
		BossFrenzy.check(e, 0.2)
		e.phase_invuln = 0.0  # 광폭 채우기 외침의 무적이 끝난 셈 (부르기는 무적 동안 줄에서 기다린다)
		var n := FrenzySummons.call_once(e, sp, BossFrenzy.data_of(e))
		runs.append([n, sp.formations.size(), _warn_spots()])
	assert_array(runs[0]).is_equal(runs[1])


## 우두머리가 죽었거나 생성기가 꺼졌으면 (구역 넘기 중·결과 화면) 부르지 않는다.
func test_no_summons_after_boss_death_or_spawner_off() -> void:
	var e := _boss(BOSSES[0])
	BossFrenzy.check(e, 0.2)
	e.phase_invuln = 0.0  # 광폭 채우기 외침의 무적이 끝난 셈 (부르기는 무적 동안 줄에서 기다린다)
	sp.active = false
	FrenzySummons.tick(e, sp, 0.1)
	assert_int(FrenzySummons.extra_alive(e, sp)).is_equal(0)
	sp.active = true
	e.health.kill()
	FrenzySummons.tick(e, sp, 0.1)
	assert_int(FrenzySummons.extra_alive(e, sp)).is_equal(0)


## 벽에 눌려도 영웅 바로 옆에 내리지 않는다: 좁은 전장에서도 모든 예고가 영웅에게서 swarm_dist.x × 0.8 이상 (안 되면 건너뜀).
func test_wall_pressed_spots_keep_distance() -> void:
	var e := _boss(BOSSES[0])
	var f := BossFrenzy.data_of(e).duplicate() as BossFrenzyData
	f.formation_chance = 0.0
	sp.arena_rect = Rect2(-150, -150, 300, 300)  # 영웅 둘레 150px뿐: 300~440 후보는 모두 벽으로 끌려 온다
	player.global_position = Vector2.ZERO
	BossFrenzy.check(e, 0.2)
	e.phase_invuln = 0.0  # 광폭 채우기 외침의 무적이 끝난 셈 (부르기는 무적 동안 줄에서 기다린다)
	assert_int(FrenzySummons.call_once(e, sp, f)).is_equal(0)  # 둘 곳이 없으면 건너뛴다 (영웅 곁에 내리지 않음)
	assert_int(_warn_spots().size()).is_equal(0)
	sp.arena_rect = Rect2(-330, -330, 660, 660)  # 띠의 안쪽만 남는 전장: 일부는 끌려 와 걸러지고 일부는 선다
	var n := FrenzySummons.call_once(e, sp, f)
	assert_int(n).is_greater(0)
	for p in _warn_spots():
		assert_float((p + sp.global_position).distance_to(player.global_position)).is_greater_equal(f.swarm_dist.x * 0.8)


class DangerAll extends Node:
	func step_danger_at(_p: Vector2, _r: float) -> bool:
		return true


## 무대 장치(포격선 예고·타는 칸) 안에는 내리지 않는다.
func test_no_spots_in_stage_hazards() -> void:
	var dz: DangerAll = auto_free(DangerAll.new())
	add_child(dz)
	dz.add_to_group(StepGuard.GROUP)
	var e := _boss(BOSSES[0])
	var f := BossFrenzy.data_of(e).duplicate() as BossFrenzyData
	f.formation_chance = 0.0
	BossFrenzy.check(e, 0.2)
	e.phase_invuln = 0.0  # 광폭 채우기 외침의 무적이 끝난 셈 (부르기는 무적 동안 줄에서 기다린다)
	assert_int(FrenzySummons.call_once(e, sp, f)).is_equal(0)
	dz.remove_from_group(StepGuard.GROUP)


## 폭주만 막는 상한 (BossFrenzyData.alive_cap, 12-04 우두머리 판 부하 16 넘침 17~23): 차 있으면 쉬고, 무리는 남은 자리만큼만,
## 대형은 다 들어갈 때만. 네 우두머리가 같은 광폭 데이터를 쓴다.
func test_alive_cap_stops_runaway_calls() -> void:
	for path: String in BOSSES:
		assert_int(((load(path) as EnemyData).boss_feel.frenzy as BossFrenzyData).alive_cap).override_failure_message(path).is_greater(0)
	var e := _boss(BOSSES[0])
	var f := BossFrenzy.data_of(e).duplicate() as BossFrenzyData
	f.formation_chance = 0.0
	f.swarm_min = 5
	f.swarm_max = 5
	f.alive_cap = 7
	assert_int(FrenzySummons.call_once(e, sp, f)).is_equal(5)
	assert_int(FrenzySummons.call_once(e, sp, f)).is_equal(2)  # 남은 자리만큼
	assert_int(FrenzySummons.call_once(e, sp, f)).is_equal(0)  # 찼으면 쉼
	assert_int(FrenzySummons.extra_alive(e, sp)).is_less_equal(7)
	f.formation_chance = 1.0
	assert_int(FrenzySummons.call_once(e, sp, f)).is_equal(0)  # 찼으면 대형 뽑기도 없이 쉼
	f.alive_cap = 0
	assert_int(FrenzySummons.call_once(e, sp, f)).is_greater(0)  # 0 = 상한 없음


## 대형은 구성원이 다 들어갈 때만 (반쪽 대형 없음): 자리가 하나뿐이면 대형을 세우지 않는다 (검토 12-04).
func test_formation_needs_room_for_all_members() -> void:
	var e := _boss(BOSSES[0])
	var f := BossFrenzy.data_of(e).duplicate() as BossFrenzyData
	f.formation_chance = 1.0
	f.alive_cap = 1
	assert_int(FrenzySummons.call_once(e, sp, f)).is_equal(0)
	assert_int(sp.formations.size()).is_equal(0)
	f.alive_cap = 0
	assert_int(FrenzySummons.call_once(e, sp, f)).is_greater(1)  # 상한이 없으면 같은 뽑기에 대형이 선다
	assert_int(sp.formations.size()).is_equal(1)
