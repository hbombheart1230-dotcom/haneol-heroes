extends GdUnitTestSuite
## 싸움·전장 흐름의 틈 (12-24 훑기, fight_bugs_1224.md): 물결 끝·구역 넘기·대장 등장·아군 지원이 겹치는 순간.

const YI := preload("res://data/heroes/yi_sun_sin.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const PATCH := preload("res://data/enemies/patch/cc_pond.tres")
const WAKI := preload("res://data/enemies/waegun_commander.tres")

var now := 100.0


class FakeState extends RefCounted:
	signal ended(result: int)

	func is_playing() -> bool:
		return true


class FakeMain extends Node:
	var player: Player
	var spawner: EnemySpawner
	var run_config: RunConfig
	var progress: RunProgress
	var seal_choice: SealChoice
	var settings: SettingsScreen
	var breakables: BreakableField
	var state := FakeState.new()

	func is_choosing() -> bool:
		return false


func before_test() -> void:
	BossSim.reset_globals()
	SetPieceHush.reset()
	now = 100.0
	EnemyAttack.clock = func() -> float: return now


func after_test() -> void:
	SetPieceHush.reset()
	BossSim.reset_globals()


func _player(parent: Node) -> Player:
	var p := Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = YI
	parent.add_child(p)
	p.set_physics_process(false)
	return p


func _spawner(parent: Node, p: Player) -> EnemySpawner:
	var sp := EnemySpawner.new()
	sp.enemy_scene = ENEMY_SCENE
	sp.horde_enabled = false
	parent.add_child(sp)
	sp.set_physics_process(false)
	sp.target = p
	return sp


func _waves(cap: int) -> WaveSetData:
	var ws := WaveSetData.new()
	ws.refill_each = true
	ws.max_alive = cap
	ws.spawn_stagger = 0.0
	return ws


## 구역 끝 물결에서 '아군 지원'을 눌렀는데 넘어가며 장치를 새로 깔면, 단추만 쓰이고 아군이 오지 않던 것.
func test_called_ally_scene_survives_a_zone_hop() -> void:
	var hz: StageHazards = auto_free(StageHazards.new())
	add_child(hz)
	var list: Array[StageHazardData] = [load("res://data/stages/setpieces/hansan_crane_wing.tres")]
	hz.setup(list)
	(hz.get_child(0) as BattleEvent).set_piece.ask()
	hz.setup(list)  # 구역 넘기 (ZoneHop._apply)
	assert_bool((hz.get_child(0) as BattleEvent).set_piece.asked).is_true()
	hz.setup(list)  # 안 부른 장면은 그대로 안 온다
	(hz.get_child(0) as BattleEvent).set_piece.asked = false
	hz.setup(list)
	assert_bool((hz.get_child(0) as BattleEvent).set_piece.asked).is_false()


## 갈라지는 정예가 물결의 마지막 적이면, 조각은 한 틀 뒤에 나와서 물결이 먼저 끝나고 패 고르는 사이에 조각이 덤볐다.
func test_wave_waits_for_the_pieces_of_a_splitting_elite() -> void:
	var p: Player = auto_free(_player(self))
	var sp: EnemySpawner = auto_free(_spawner(self, p))
	var ws := _waves(8)
	ws.waves.append(WaveData.new())
	ws.waves.append(WaveData.new())
	sp.set_waves(ws)
	sp.waves.index = 0
	sp.waves.phase = WaveRunner.Phase.RUN
	var af: EliteAffixData
	for a: EliteAffixData in Enemy.ai_data().elite_affixes:
		if a.split_count > 0:
			af = a
	var e := sp.spawn_at(SOLDIER, Vector2(100, 0), func(x: Enemy) -> void: x.affix = af)
	e.health.kill()
	SpawnWaves.tick(sp, 0.016)  # 쓰러진 바로 그 틀
	assert_int(sp.waves.phase).is_equal(WaveRunner.Phase.RUN)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_int(sp.alive_count()).is_equal(af.split_count)
	SpawnWaves.tick(sp, 0.016)
	assert_int(sp.waves.phase).is_equal(WaveRunner.Phase.RUN)
	for c in sp.get_children():
		if c is Enemy:
			(c as Enemy).affix = null
			(c as Enemy).health.kill()
	SpawnWaves.tick(sp, 0.016)
	SpawnWaves.tick(sp, 0.016)
	assert_int(sp.waves.phase).is_equal(WaveRunner.Phase.GAP)


## 자리를 정하지 않은 대장(적장 사냥 벌판)은 화면 밖 520~700px 아무 데나 나왔다: 바위 속일 수도 있고 영웅이 못 찾는다.
func test_boss_without_a_set_place_stands_on_screen_and_clear() -> void:
	var p: Player = auto_free(_player(self))
	var cam := Camera2D.new()
	p.add_child(cam)
	cam.make_current()
	var sp: EnemySpawner = auto_free(_spawner(self, p))
	sp.boss_data = WAKI
	sp.set_waves(_waves(8))
	sp.view_margin = 40.0
	sp.blocked_check = func(at: Vector2, _r: float) -> bool: return at.x > 0.0  # 오른쪽은 다 바위
	var half := sp.view_half()
	for i in 12:
		sp.boss_spawned_once = false
		sp.rng.seed = i
		var b := sp.spawn_boss()
		assert_float(b.global_position.x).is_less_equal(0.0)
		assert_float(absf(b.global_position.x)).is_less_equal(half.x)
		assert_float(absf(b.global_position.y)).is_less_equal(half.y)
		assert_float(b.global_position.length()).is_greater(150.0)
		b.free()


## 대형이 화면 상한만큼 크면, 앞의 졸병이 '대형 몫'을 비켜 주느라 영영 안 나와 물결이 끝나지 않았다 (지금 전장 자료엔 없음).
func test_big_formation_never_blocks_the_soldier_before_it() -> void:
	var ws := _waves(8)
	var w := WaveData.new()
	w.enemies = [SOLDIER, SOLDIER]
	var f := FormationData.new()
	f.count = 8
	w.formations = [f]
	w.formation_after = PackedInt32Array([1])
	ws.waves.append(w)
	var r := WaveRunner.new(ws, 0.0)
	r.tick(0.1, 0, false)
	var out: Array = []
	for i in 20:
		r.tick(0.1, 0, false)
		var got := r.next_spawn(0, 8)  # 나온 적은 바로 쓰러진다
		if not got.is_empty():
			out.append(got[0])
	assert_int(out.size()).is_equal(3)


## 앞 구역에서 남긴 느려지는 바닥이 새 구역 같은 자리에 그대로 남던 것 (탄·표시는 지우고 바닥만 안 지움).
func test_zone_hop_clears_floor_patches() -> void:
	var m: FakeMain = auto_free(FakeMain.new())
	add_child(m)
	m.player = _player(m)
	m.spawner = _spawner(m, m.player)
	var st := load("res://data/stages/hansan_1592.tres") as StageTheme
	m.run_config = RunConfig.new()
	m.run_config.stage = st
	var z := ZoneHop.attach(m)
	z._physics_process(0.0)
	var g := GroundPatch.lay(m.spawner, PATCH, Vector2(0, 100), m.player, self)
	assert_bool(g.is_queued_for_deletion()).is_false()
	z._apply(st.zones[1], true)
	assert_bool(g.is_queued_for_deletion()).is_true()


## 필살이 막 나가려는데 아군 장면의 고요(최대 4.6초)가 걸리면, 대장이 '영웅이 달아나 못 친 것'으로 보고 필살을 접으며 피할 수 없는 벌을 줬다.
func test_ally_hush_does_not_count_as_fleeing_the_finisher() -> void:
	var p: Player = auto_free(_player(self))
	p.global_position = Vector2(0, 200)
	var sp: EnemySpawner = auto_free(_spawner(self, p))
	sp.boss_data = WAKI
	var b := sp.spawn_boss()
	b.set_physics_process(false)
	var bb := BossBigBeat.of(b)
	var a := b.attack
	var first := bb.data.start_attack()
	a.state = EnemyAttack.State.READY
	a.data = first
	a.set_meta(BossBigBeat.LOCK, first)
	bb.state = BossBigBeat.State.RUN
	bb._started = false
	bb._serial = a.windup_serial
	bb._cue = 0.0
	bb.waited = 0.0
	SetPieceHush.begin(bb.data.max_wait + 1.0)
	for i in roundi((bb.data.max_wait + 0.5) * 60.0):
		now += 1.0 / 60.0
		bb.tick(1.0 / 60.0)
	assert_int(bb.state).is_equal(BossBigBeat.State.RUN)
	SetPieceHush.reset()
	for i in roundi((bb.data.max_wait + 0.5) * 60.0):  # 고요가 끝났는데도 못 치면 예전처럼 접는다
		now += 1.0 / 60.0
		bb.tick(1.0 / 60.0)
	assert_int(bb.state).is_equal(BossBigBeat.State.WAIT)


## 영웅을 친 적이 같은 틀에 지워지면 맞은 기록이 오류로 끊기고, 그 한 대(쓰러뜨린 한 대까지)가 기록에서 빠졌다 (훑기에서 잡음).
func test_hit_record_survives_a_striker_that_is_gone() -> void:
	var m: FakeMain = auto_free(FakeMain.new())
	add_child(m)
	m.player = _player(m)
	m.spawner = _spawner(m, m.player)
	var e := m.spawner.spawn_at(SOLDIER, Vector2(40, 0))
	m.player.hit_log.src = e
	e.free()
	HitRecordLog.dir = "user://hitlog_gaps_test"  # 이 판의 기록이 진짜 기록 폴더에 남아 뒤 시험(기록 보내기)이 읽지 않게
	var log := HitRecordLog.new()
	log._main = m
	m.add_child(log)
	log._pending.append([5, 1, "1.000"])
	log._flush()
	assert_array(log._pending).is_empty()
	assert_int(log.lines.size()).is_equal(1)
	log.free()  # 나무에서 빠지며 파일을 쓴다: 여기서 쓰고 지운다
	for n in DirAccess.get_files_at(HitRecordLog.dir):
		DirAccess.remove_absolute(HitRecordLog.dir.path_join(n))
	HitRecordLog.dir = HitRecordLog.DIR
