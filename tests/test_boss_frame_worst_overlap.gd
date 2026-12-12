extends GdUnitTestSuite
## 와키자카 부르기 최악 겹침 (메인 12-13 결정): 우두머리 부하는 쏟아지는 것이 설계라 화면 총수 상한은 없다.
## (1) 부른 근접 물결(그로기·70% 등장)만은 melee_cap(데이터) 안, (2) 한꺼번에 겹친 실제 최대가 데이터로 센 설계 최대를 넘지 않는다.
## 설계 최대 = 근접 상한(우두머리 포함) + 그로기 철포 줄 × 줄 상한 + 70% 철포 줄 + 체력 문턱 대형 × 묶음 합 (≈ 73)
##   + 상한 없이 더 오는 것: 광폭 부르기(alive_cap까지, 대형이 먼저 설 수 있음) + 광폭 정예·중간 우두머리 + 70% 중간 우두머리.
## 주기 부르기·단계 부하는 화면 전체 수(minion_count)가 max_minions 아래일 때만이라 이 최대에 더하지 않는다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const WAKI := preload("res://data/enemies/waegun_commander.tres")
const CALLS := preload("res://data/combat/waki_calls.tres")
const HANSAN := "res://data/stages/hansan_1592.tres"

var player: Player
var sp: EnemySpawner
var now := 100.0


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 300)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	now = 100.0
	EnemyAttack.clock = func() -> float: return now


func after_test() -> void:
	EnemyAttack.clock = Callable()
	EnemyAttack.active_windups = 0


static func _sum(a: PackedInt32Array) -> int:
	var n := 0
	for x in a:
		n += x
	return n


static func _max(a: PackedInt32Array) -> int:
	var n := 0
	for x in a:
		n = maxi(n, x)
	return n


## 데이터로 센 설계 최대 {core, extra, total}.
static func design_bound(ws: WaveSetData) -> Dictionary:
	var fz := WAKI.boss_feel.frenzy
	var core := CALLS.melee_cap + CALLS.groggy_gunners.count * CALLS.groggy_gunner_lines_max + CALLS.entrance_gunners.count \
			+ ws.call_formation.count * _sum(ws.boss_call_count)
	var extra := fz.alive_cap + _max(fz.elite_by_level) + _max(fz.mid_by_level) + _max(fz.mid_next_by_level) \
			+ (1 if CALLS.entrance_hp > 0.0 else 0)
	return {"core": core, "extra": extra, "total": core + extra}


## 판 위의 적 + 먹 번짐 중인 자리 (지워지는 중인 것 빼고).
func _on_field() -> int:
	return sp.alive_count() + sp.get_children().filter(func(x: Node) -> bool: return x is SpawnWarning and not x.is_queued_for_deletion()).size()


## 부른 근접(괴롭히는 사본) + 기다림.
func _called_melee() -> int:
	var copies := [BossFrameCalls.harass(CALLS.groggy_melee, CALLS.harass_damage_mult), BossFrameCalls.harass(CALLS.entrance_melee, CALLS.harass_damage_mult)]
	var n := sp.get_children().filter(func(x: Node) -> bool: return x is Enemy and not x.is_queued_for_deletion() and copies.has((x as Enemy).data)).size()
	return n + BossFrameCalls.pending(sp)


func test_bound_from_data_near_design() -> void:
	var ws := (load(HANSAN) as StageTheme).waves as WaveSetData
	var b := design_bound(ws)
	assert_int(int(b["core"])).is_between(65, 80)  # 메인 설계 ≈ 73 (근접 24 + 철포 4 + 5 + 대형 10 × 4)
	assert_int(int(b["extra"])).is_greater(0)


## 한 방에 70% → 9% (70% 물결 + 체력 문턱 대형 1·1·2 + 광폭) 바로 뒤 그로기 두 번: 먹 번짐을 실제로 돌려 30초.
func test_worst_overlap_within_design() -> void:
	var ws := ((load(HANSAN) as StageTheme).waves as WaveSetData).duplicate() as WaveSetData
	sp.set_waves(ws)
	sp.boss_data = WAKI
	var boss := sp.spawn_boss()
	boss.set_physics_process(false)
	boss.phase_invuln = 0.0
	boss.attack.state = EnemyAttack.State.READY
	boss.health.current = int(boss.health.max * 0.09)
	BossFrameCalls.on_damaged(boss)
	BossCalls.on_damaged(boss)
	assert_bool(BossFrenzy.check(boss, 0.09)).is_true()
	BossFrameCalls.on_groggy(boss)
	var q := CallQueue.of(sp)
	var peak := 0
	var melee_peak := 0
	var t := 0.0
	while t < 30.0:
		if is_equal_approx(t, 5.0):
			BossFrameCalls.on_groggy(boss)  # 둘째 그로기 (기세)
		q.tick(0.1)
		BossFrenzyRoar.tick(boss, 0.1)
		boss.phase_invuln = maxf(boss.phase_invuln - 0.1, 0.0)  # 게임은 Enemy 틱
		FrenzySummons.tick(boss, sp, 0.1)
		for w in sp.get_children().filter(func(x: Node) -> bool: return x is SpawnWarning and not x.is_queued_for_deletion()):
			(w as SpawnWarning)._physics_process(0.1)
		now += 0.1
		t += 0.1
		peak = maxi(peak, _on_field())
		melee_peak = maxi(melee_peak, _called_melee())
	var b := design_bound(ws)
	print("worst overlap: peak %d, called melee %d, bound core %d + extra %d = %d" % [peak, melee_peak, b["core"], b["extra"], b["total"]])
	assert_int(melee_peak).is_greater(0)
	assert_int(melee_peak).is_less_equal(CALLS.melee_cap)
	assert_int(peak).is_greater(CALLS.melee_cap)  # 쏟아짐: 근접 상한보다 많이 선다 (총수 상한 없음)
	assert_int(peak).is_less_equal(int(b["total"]))
