extends GdUnitTestSuite
## 대장 바로 + 진짜 ZoneHop (한산, 구역 셋): 판이 이미 선 뒤(구역 0·첫 물결 기다림)에 뛰어도
## 마지막 구역에 한 번만 입히고 (zone_gen +1, _reset 두 번 없음), 우두머리 자리·걸을 곳이 그 구역 것, 물결 시계·대기열이 비고 잡몹이 안 나온다.

const YI := preload("res://data/heroes/yi_sun_sin.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")


class FakeState extends RefCounted:
	func is_playing() -> bool:
		return true


class FakeMain extends Node:
	var player: Player
	var spawner: EnemySpawner
	var run_config: RunConfig
	var progress: RunProgress
	var build := RunBuild.new()
	var state := FakeState.new()

	func is_choosing() -> bool:
		return false


func after_test() -> void:
	BossRush.armed = false
	HitRecordLog.force = false
	BossSim.reset_globals()


func test_rush_jumps_to_last_zone_once_with_clean_waves() -> void:
	var m: FakeMain = auto_free(FakeMain.new())
	add_child(m)
	var p: Player = Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = YI
	m.add_child(p)
	p.set_physics_process(false)
	m.player = p
	var sp := EnemySpawner.new()
	sp.enemy_scene = ENEMY_SCENE
	m.add_child(sp)
	sp.set_physics_process(false)
	sp.target = p
	m.spawner = sp
	var st := load("res://data/stages/hansan_1592.tres") as StageTheme
	m.run_config = RunConfig.new()
	m.run_config.stage = st
	m.progress = RunProgress.new(load("res://data/runs/default_run.tres") as RunConfig)
	m.build.begin(p, null, null)
	sp.set_waves(st.waves)
	var z := ZoneHop.attach(m)
	z._physics_process(0.0)  # 판이 이미 섰다: 구역 0을 입힘
	sp.waves.tick(0.1, 0, false)  # 첫 물결 기다림 시계가 돌던 중
	var gen0 := sp.zone_gen
	assert_int(z.plan.current).is_equal(0)
	HitRecordLog.force = true
	BossRush.armed = true
	assert_bool(BossRush.begin(m)).is_true()
	var last: ZoneData = st.zones[st.zones.size() - 1]
	assert_int(z.plan.current).is_equal(st.zones.size() - 1)
	assert_int(sp.zone_gen).is_equal(gen0 + 1)  # 마지막 구역만 한 번 (_reset을 다시 돌지 않음)
	assert_vector(sp.boss_point).is_equal(last.boss_at)
	assert_vector(p.global_position).is_equal(last.entry)
	assert_bool(sp.walk_area == last.walk_area).is_true()
	assert_int(sp.waves.phase).is_equal(WaveRunner.Phase.BOSS_WAIT)
	assert_float(sp.waves._timer).is_equal(st.waves.boss_delay)  # 첫 물결 시계가 남지 않음
	assert_bool(sp.waves._queue.is_empty()).is_true()
	z._physics_process(0.0)  # 다음 틀: 다시 세우지 않고, 넘기 화살(AWAIT)도 없음
	assert_int(sp.zone_gen).is_equal(gen0 + 1)
	assert_int(z.state).is_equal(ZoneHop.State.FIGHT)
	assert_bool(z.holding()).is_false()
	for i in int(st.waves.boss_delay / 0.1) - 1:  # 우두머리 전까지 잡몹 없음
		SpawnWaves.tick(sp, 0.1)
	assert_int(sp.alive_count() + sp._warnings).is_equal(0)
