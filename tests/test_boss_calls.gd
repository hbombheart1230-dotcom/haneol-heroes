extends GdUnitTestSuite
## 우두머리·중간 우두머리가 그 전장의 원거리 대형을 부른다 (BossCalls, WaveSetData.call_formation).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")


func _spawner(stage: String) -> EnemySpawner:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	add_child(sp)
	var hero := Node2D.new()
	add_child(auto_free(hero))
	sp.target = hero
	sp.max_alive = 40
	var ws := ((load("res://data/stages/%s.tres" % stage) as StageTheme).waves).duplicate() as WaveSetData
	ws.call_retry = 0.05  # 시험은 빨리 다시 본다
	sp.set_waves(ws)
	return sp


func _enemy(sp: EnemySpawner, d: EnemyData) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = d
	sp.add_child(e)
	e.set_physics_process(false)
	return e


## 다시 시도 타이머가 돌 만큼 실제 시간 동안 프레임을 넘긴다 (await_millis는 SceneTree 타이머를 돌리지 않는다).
func _wait_ms(ms: int) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ms:
		await get_tree().process_frame


func test_boss_calls_formations_at_40_25_10() -> void:
	var st := load("res://data/stages/hansan_1592.tres") as StageTheme
	var sp := _spawner("hansan_1592")
	var boss := _enemy(sp, UnframedBoss.of(st.boss))  # 문턱 부르기 공용 규칙 (와키자카 보스 틀은 부르지 않는다, test_boss_frame_frenzy)
	boss.health.current = roundi(boss.health.max * 0.5)
	BossCalls.on_damaged(boss)
	assert_int(sp.formations.size()).is_equal(0)  # 50%: 아직
	boss.health.current = roundi(boss.health.max * 0.39)
	BossCalls.on_damaged(boss)
	assert_int(sp.formations.size()).is_equal(1)  # 40%: 한 묶음
	BossCalls.on_damaged(boss)
	assert_int(sp.formations.size()).is_equal(1)  # 같은 문턱은 한 번만
	boss.health.current = roundi(boss.health.max * 0.09)
	BossCalls.on_damaged(boss)
	assert_int(sp.formations.size()).is_equal(1)  # 25%·10%를 한꺼번에 넘어도 대형은 한 순간에 하나 (CallQueueData.formation_alone)
	assert_int(sp.call_queue.pending()).is_equal(3)
	for i in 3:
		sp.call_queue.tick(CallQueueData.get_default().burst_gap + 0.01)
		assert_int(sp.formations.size()).is_equal(2 + i)  # 간격마다 하나씩, 넘은 몫 (1 + 2) 모두 선다 ("대형은 다 나오게")
	assert_object(sp.formations[0].data).is_same(st.waves.call_formation)


func test_mid_boss_trio_calls_up_to_mid_calls_while_others_remain() -> void:
	var st := load("res://data/stages/hansan_1592.tres") as StageTheme
	var sp := _spawner("hansan_1592")
	var trio: Array = []
	for d: EnemyData in st.waves.waves[FoeHuntPlan.mid_wave(st.waves)].elite_group:
		trio.append(_enemy(sp, d))
	for i in trio.size():
		(trio[i] as Enemy).health.current = 0
		BossCalls.on_killed(trio[i], sp)
	assert_int(sp.formations.size()).is_equal(1)  # 대형은 한 순간에 하나
	sp.call_queue.tick(CallQueueData.get_default().burst_gap + 0.01)
	# 간격 때문에 밀린 둘째는 셋이 다 쓰러진 뒤에도 선다 (수는 그대로)
	assert_int(sp.formations.size()).is_equal(mini(sp.waves.data.mid_calls, 2))  # mid_calls까지 (마지막은 남은 셋이 없어 안 부름)


const ALL_STAGES := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo", "myeongnyang_1597", "yodong_402",
	"tsushima_1419", "chochungdo2_garden", "noryang_1598", "silla_relief_400", "four_garrisons_1443", "mukpodo_garden"]


## 사용자 12-06 (시험판 18 "사임당 1장 중간보스 죽으면 대형이 나와야 되는데 안 보여" → "전부 대형 다 부르게 해"):
## 1~3장 모든 전장에서 중간 우두머리 셋 가운데 하나가 쓰러질 때마다 (남은 셋이 있을 때) 대형 — 기본 2, 한산·경복궁과 같게.
## 만주·초충도·초충도2·묵포도의 0·1 (08735425·5190a114)을 없앰. 셋째는 남은 셋이 없어 안 부른다 (BossCalls.on_killed 실제로).
func test_every_stage_mid_trio_calls_on_each_death_but_last() -> void:
	for id: String in ALL_STAGES:
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		assert_int(st.waves.mid_calls).override_failure_message(id).is_equal(2)
		assert_object(st.waves.call_formation).override_failure_message(id).is_not_null()
		assert_int(st.waves.boss_call_hp.size()).is_greater(0)
		var sp := _spawner(id)
		var trio: Array = []
		for w: WaveData in st.waves.waves:
			if not w.elite_group.is_empty():
				for d: EnemyData in w.elite_group:
					trio.append(_enemy(sp, d))
				break
		assert_int(trio.size()).override_failure_message(id).is_greater(2)
		for i in trio.size():
			(trio[i] as Enemy).health.current = 0
			BossCalls.on_killed(trio[i], sp)
		assert_int(sp.formations.size()).override_failure_message(id).is_equal(1)  # 대형은 한 순간에 하나
		sp.call_queue.tick(CallQueueData.get_default().burst_gap + 0.01)
		assert_int(sp.formations.size()).override_failure_message(id).is_equal(2)



## Codex: 단계 전환 무적 중에는 부르지 않고, 무적이 끝난 뒤 다시 시도에서 부른다.
func test_boss_call_waits_out_phase_invuln() -> void:
	var st := load("res://data/stages/hansan_1592.tres") as StageTheme
	var sp := _spawner("hansan_1592")
	var boss := _enemy(sp, UnframedBoss.of(st.boss))  # 문턱 부르기 공용 규칙 (와키자카 보스 틀은 부르지 않는다, test_boss_frame_frenzy)
	boss.phase_invuln = 10.0
	boss.health.current = roundi(boss.health.max * 0.39)
	BossCalls.on_damaged(boss)
	assert_int(sp.formations.size()).is_equal(0)
	boss.phase_invuln = 0.0
	await _wait_ms(400)
	assert_int(sp.formations.size()).is_equal(1)


## Codex: 처치 연출 중에는 부르지 않는다 (다시 시도가 다 지나면 버림).
func test_no_call_during_finale() -> void:
	var st := load("res://data/stages/hansan_1592.tres") as StageTheme
	var sp := _spawner("hansan_1592")
	sp.waves.data.call_tries = 2
	var boss := _enemy(sp, UnframedBoss.of(st.boss))  # 문턱 부르기 공용 규칙 (와키자카 보스 틀은 부르지 않는다, test_boss_frame_frenzy)
	sp.finale_until_ms = GameTime.now_ms() + 100000
	boss.health.current = roundi(boss.health.max * 0.39)
	BossCalls.on_damaged(boss)
	await _wait_ms(400)
	assert_int(sp.formations.size()).is_equal(0)


## 중간 우두머리 부르기는 동시 상한에 막히지 않는다 (사용자 2026-12-01 "대형은 다 나오게"). 셋이 다 쓰러진 뒤의 처치는 부르지 않는다.
func test_mid_call_ignores_cap_and_needs_a_survivor() -> void:
	var st := load("res://data/stages/hansan_1592.tres") as StageTheme
	var sp := _spawner("hansan_1592")
	var trio: Array = []
	for d: EnemyData in st.waves.waves[FoeHuntPlan.mid_wave(st.waves)].elite_group:
		trio.append(_enemy(sp, d))
	sp.max_alive = 0  # 자리 없음
	sp.waves.data.alive_cap_add = 0
	(trio[0] as Enemy).health.current = 0
	BossCalls.on_killed(trio[0], sp)
	assert_int(sp.formations.size()).is_equal(1)  # 자리가 없어도 선다
	for i in range(1, trio.size()):
		(trio[i] as Enemy).health.current = 0
	BossCalls.on_killed(trio[trio.size() - 1], sp)
	assert_int(sp.formations.size()).is_equal(1)  # 남은 중간 우두머리가 없으면 안 부름


## 10%의 두 묶음은 동시 상한과 상관없이 둘 다 선다 (사용자 2026-12-01 "대형은 다 나오게": 전엔 자리를 기다리다 버려졌다).
func test_calls_ignore_the_alive_cap() -> void:
	var st := load("res://data/stages/hansan_1592.tres") as StageTheme
	var sp := _spawner("hansan_1592")
	sp.waves.data.call_tries = 1
	var boss := _enemy(sp, UnframedBoss.of(st.boss))  # 문턱 부르기 공용 규칙 (와키자카 보스 틀은 부르지 않는다, test_boss_frame_frenzy)
	var n := sp.waves.data.call_formation.count
	sp.max_alive = 1 + n * 2 - 1 - sp.waves.data.alive_cap_add  # 우두머리 + 한 묶음만 들어가는 상한
	boss.health.current = roundi(boss.health.max * 0.09)
	boss.set_meta(&"boss_calls", 2)  # 40·25%는 지났고 10%(두 묶음)만
	BossCalls.on_damaged(boss)
	sp.call_queue.tick(CallQueueData.get_default().burst_gap + 0.01)
	assert_int(sp.formations.size()).is_equal(2)
	assert_int(sp.formation_counts["boss"]).is_equal(2)
	assert_int(sp.formation_counts["dropped"]).is_equal(0)


## 다시 시도를 기다리는 사이 부른 우두머리가 쓰러지면 그 부르기는 버려진다 (기록 dropped).
func test_waiting_call_dropped_when_caller_dies() -> void:
	var st := load("res://data/stages/hansan_1592.tres") as StageTheme
	var sp := _spawner("hansan_1592")
	var boss := _enemy(sp, UnframedBoss.of(st.boss))  # 문턱 부르기 공용 규칙 (와키자카 보스 틀은 부르지 않는다, test_boss_frame_frenzy)
	boss.phase_invuln = 10.0  # 잠깐 막힘 (단계 전환 무적)
	boss.health.current = roundi(boss.health.max * 0.39)
	BossCalls.on_damaged(boss)
	assert_int(sp.formations.size()).is_equal(0)
	assert_int(sp.formation_counts["retry"]).is_equal(1)
	boss.health.current = 0
	await _wait_ms(400)
	assert_int(sp.formations.size()).is_equal(0)
	assert_int(sp.formation_counts["dropped"]).is_equal(1)


## 다시 시도를 기다리는 사이 구역을 넘기면 (EnemySpawner.zone_gen) 옛 구역 부르기는 새 구역에 나오지 않는다 (Codex 2026-12-01).
func test_waiting_call_dropped_after_zone_hop() -> void:
	var st := load("res://data/stages/hansan_1592.tres") as StageTheme
	var sp := _spawner("hansan_1592")
	var boss := _enemy(sp, UnframedBoss.of(st.boss))  # 문턱 부르기 공용 규칙 (와키자카 보스 틀은 부르지 않는다, test_boss_frame_frenzy)
	boss.phase_invuln = 10.0
	boss.health.current = roundi(boss.health.max * 0.39)
	BossCalls.on_damaged(boss)
	assert_int(sp.formation_counts["retry"]).is_equal(1)
	sp.zone_gen += 1  # 구역 넘김
	boss.phase_invuln = 0.0
	await _wait_ms(400)
	assert_int(sp.formations.size()).is_equal(0)
	assert_int(sp.formation_counts["dropped"]).is_equal(1)


## 자리가 다 막혀 한 명도 못 세운 대형은 나온 것으로 세지 않는다 (FormationSpawn.spawn → null, dropped).
func test_fully_blocked_formation_counts_as_dropped() -> void:
	var st := load("res://data/stages/hansan_1592.tres") as StageTheme
	var sp := _spawner("hansan_1592")
	var boss := _enemy(sp, UnframedBoss.of(st.boss))  # 문턱 부르기 공용 규칙 (와키자카 보스 틀은 부르지 않는다, test_boss_frame_frenzy)
	sp.blocked_check = func(_p: Vector2, _r: float) -> bool: return true  # 어디든 막힘
	boss.health.current = roundi(boss.health.max * 0.39)
	BossCalls.on_damaged(boss)
	assert_int(sp.formations.size()).is_equal(0)
	assert_int(sp.formation_counts["boss"]).is_equal(0)
	assert_int(sp.formation_counts["dropped"]).is_equal(1)


## 줄에 선 묶음은 차례가 와도 단계 전환 무적 중이면 미룬다 (버리지 않고 무적이 끝나면 선다, Codex 2026-12-01).
func test_queued_call_waits_out_phase_invuln() -> void:
	var st := load("res://data/stages/hansan_1592.tres") as StageTheme
	var sp := _spawner("hansan_1592")
	var boss := _enemy(sp, UnframedBoss.of(st.boss))  # 문턱 부르기 공용 규칙 (와키자카 보스 틀은 부르지 않는다, test_boss_frame_frenzy)
	boss.health.current = roundi(boss.health.max * 0.09)
	BossCalls.on_damaged(boss)  # 40·25·10% 한꺼번에: 1 + 1 + 2 = 넷, 대형 하나만 바로
	assert_int(sp.formations.size()).is_equal(1)
	boss.phase_invuln = 10.0  # 줄 차례가 오기 전에 단계 전환
	sp.call_queue.tick(CallQueueData.get_default().burst_gap + 0.01)
	assert_int(sp.formations.size()).is_equal(1)  # 무적 중: 미룸
	assert_int(sp.call_queue.pending()).is_equal(3)
	boss.phase_invuln = 0.0
	sp.call_queue.tick(0.01)
	assert_int(sp.formations.size()).is_equal(2)
	for i in 2:
		sp.call_queue.tick(CallQueueData.get_default().burst_gap + 0.01)
	assert_int(sp.formations.size()).is_equal(4)
	assert_int(sp.formation_counts["dropped"]).is_equal(0)


## 부르기 신호: 대형이 들어오는 쪽 가장자리 (위·아래·왼쪽·오른쪽), 번졌다가 시간이 다 되면 0.
func test_call_edge_side_and_fade() -> void:
	assert_int(CallEdge.side_of(Vector2(30, -400))).is_equal(0)
	assert_int(CallEdge.side_of(Vector2(-20, 500))).is_equal(1)
	assert_int(CallEdge.side_of(Vector2(-400, 10))).is_equal(2)
	assert_int(CallEdge.side_of(Vector2(400, 10))).is_equal(3)
	var e: CallEdge = auto_free(CallEdge.new())
	add_child(e)
	e.show_side(1)
	e.step(e.time * 0.25)
	assert_float(e.strength(1)).is_greater(0.3)
	assert_float(e.strength(0)).is_equal(0.0)
	e.step(e.time)
	assert_float(e.strength(1)).is_equal(0.0)


## 부르면 HUD에 가장자리 신호가 생긴다.
func test_call_flashes_edge_on_hud() -> void:
	var root := Node.new()
	add_child(auto_free(root))
	var hud := Control.new()
	hud.name = "HUD"
	root.add_child(hud)
	var st := load("res://data/stages/hansan_1592.tres") as StageTheme
	var sp: EnemySpawner = EnemySpawner.new()
	sp.enemy_scene = ENEMY_SCENE
	root.add_child(sp)
	var hero := Node2D.new()
	root.add_child(hero)
	sp.target = hero
	sp.max_alive = 40
	sp.set_waves(st.waves.duplicate() as WaveSetData)
	var boss := _enemy(sp, UnframedBoss.of(st.boss))  # 문턱 부르기 공용 규칙 (와키자카 보스 틀은 부르지 않는다, test_boss_frame_frenzy)
	boss.health.current = roundi(boss.health.max * 0.39)
	BossCalls.on_damaged(boss)
	var edge := hud.get_node_or_null("CallEdge") as CallEdge
	assert_object(edge).is_not_null()
	var lit := 0
	for i in 4:
		if edge._left[i] > 0.0:
			lit += 1
	assert_int(lit).is_equal(1)


## 부르는 쪽 가장자리 물듦은 싸움 중에 처음 만들어져도 글(영웅 대사) 아래에 놓인다 (12-28 끝 글자가 묻힘).
func test_call_edge_is_drawn_under_hud_texts() -> void:
	var world: Node = auto_free(Node.new())
	var hud := CanvasLayer.new()
	hud.name = "HUD"
	world.add_child(hud)
	for n: String in ["HurtVignette", "HeroLine"]:
		var c := Control.new()
		c.name = n
		hud.add_child(c)
	var sp := EnemySpawner.new()
	world.add_child(sp)
	CallEdge.flash(sp, Vector2.RIGHT)
	var e := hud.get_node("CallEdge")
	assert_int(e.get_index()).is_greater(hud.get_node("HurtVignette").get_index())
	assert_int(e.get_index()).is_less(hud.get_node("HeroLine").get_index())
