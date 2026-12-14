extends GdUnitTestSuite
## 대장 기술별 셈 (BossMoveTally, 메인 12-14): 예고 시작·친 수·같은 수 연속. 읽기만 하는 도구라 공격 칸을 손으로 움직여 본다
## (EnemyAttackPhase.begin이 state=WINDUP, strike가 strikes+1·last_struck을 적는 것 그대로).

const Rig := preload("res://tests/boss_check_windows_rig.gd")

var rig: Rig
var _clock_before: Callable


func before_test() -> void:
	_clock_before = EnemyAttack.clock
	rig = Rig.new()
	rig.setup(self)


func after_test() -> void:
	EnemyAttack.clock = _clock_before
	Rig.teardown()


## 예고 시작 (begin과 같은 칸).
static func _windup(t: BossMoveTally, b: Enemy, d: EnemyAttackData, follow := false) -> void:
	b.attack.data = d
	b.attack._chain_hit = follow  # begin이 _chained에서 적는 칸 (이어치기 타)
	b.attack.state = EnemyAttack.State.WINDUP
	t.tick(b)
	t.tick(b)  # 예고 중 틱은 다시 안 센다


## 예고를 마치고 친다 (strike와 같은 칸).
static func _strike(t: BossMoveTally, b: Enemy) -> void:
	b.attack.strikes += 1
	b.attack.last_struck = b.attack.data
	b.attack.state = EnemyAttack.State.RECOVER
	t.tick(b)
	b.attack.state = EnemyAttack.State.READY
	t.tick(b)


## 끊긴 예고 (그로기·기절: 치지 않고 준비로).
static func _cancel(t: BossMoveTally, b: Enemy) -> void:
	b.attack.state = EnemyAttack.State.READY
	t.tick(b)


func _two_moves(b: Enemy) -> Array[EnemyAttackData]:
	var d1: EnemyAttackData = b.attack.data
	var d2 := d1.duplicate() as EnemyAttackData
	d2.move_name = "다른 수"
	assert_str(BossMoveTally.key_of(d2)).is_equal("다른_수")
	assert_str(BossMoveTally.key_of(d1)).is_not_equal(BossMoveTally.key_of(d2))
	return [d1, d2]


func test_completed_windup_counts_start_and_hit() -> void:
	var b := rig.boss()
	var t := BossMoveTally.new()
	var d := b.attack.data
	t.tick(b)
	_windup(t, b, d)
	_strike(t, b)
	assert_array(t.moves[BossMoveTally.key_of(d)]).is_equal([1, 1, 0, 1, 0])


func test_cancelled_windup_counts_start_only() -> void:
	var b := rig.boss()
	var t := BossMoveTally.new()
	var d := b.attack.data
	t.tick(b)
	_windup(t, b, d)
	_cancel(t, b)
	assert_array(t.moves[BossMoveTally.key_of(d)]).is_equal([1, 0, 0, 0, 0])


func test_same_move_twice_is_chained() -> void:
	var b := rig.boss()
	var t := BossMoveTally.new()
	var d := b.attack.data
	t.tick(b)
	for i in 2:
		_windup(t, b, d)
		_strike(t, b)
	assert_array(t.moves[BossMoveTally.key_of(d)]).is_equal([2, 2, 1, 2, 0])


func test_other_move_between_breaks_chain() -> void:
	var b := rig.boss()
	var ds := _two_moves(b)
	var t := BossMoveTally.new()
	t.tick(b)
	for d: EnemyAttackData in [ds[0], ds[1], ds[0]]:
		_windup(t, b, d)
		_strike(t, b)
	assert_array(t.moves[BossMoveTally.key_of(ds[0])]).is_equal([2, 2, 0, 2, 0])
	assert_array(t.moves[BossMoveTally.key_of(ds[1])]).is_equal([1, 1, 0, 1, 0])


## 예고 중 다른 수로 바뀌면 새 시작 (친 수는 last_struck).
func test_switch_during_windup_is_new_start() -> void:
	var b := rig.boss()
	var ds := _two_moves(b)
	var t := BossMoveTally.new()
	t.tick(b)
	_windup(t, b, ds[0])
	_windup(t, b, ds[1])
	_strike(t, b)
	assert_array(t.moves[BossMoveTally.key_of(ds[0])]).is_equal([1, 0, 0, 0, 0])
	assert_array(t.moves[BossMoveTally.key_of(ds[1])]).is_equal([1, 1, 0, 1, 0])


## 다음 우두머리로 바뀌면 셈은 잇고 기준(친 횟수)만 다시 — 새 우두머리의 이전 strikes는 안 센다.
func test_next_boss_keeps_counts_resets_baseline() -> void:
	var b1 := rig.boss()
	var t := BossMoveTally.new()
	var d := b1.attack.data
	t.tick(b1)
	_windup(t, b1, d)
	_strike(t, b1)
	var b2 := rig.boss()
	b2.attack.strikes = 5
	t.tick(b2)
	assert_array(t.moves[BossMoveTally.key_of(d)]).is_equal([1, 1, 0, 1, 0])
	_windup(t, b2, d)
	_strike(t, b2)
	assert_array(t.moves[BossMoveTally.key_of(d)]).is_equal([2, 2, 1, 2, 0])


func test_line_empty_then_filled() -> void:
	var b := rig.boss()
	var t := BossMoveTally.new()
	t.tick(b)
	assert_str(t.line("x")).is_empty()
	_windup(t, b, b.attack.data)
	_strike(t, b)
	var ln := t.line("sunsin")
	assert_str(ln).starts_with("[boss-moves] sunsin waegun_commander ")
	assert_str(ln).contains("name=%s starts=1 hits=1 chained=0 blows=1" % BossMoveTally.key_of(b.attack.data))


## 열쇠: 이름 → 따로 된 파일 이름 → 박힌 수는 Kind + 속 id (같은 우두머리 파일 이름으로 뭉치지 않게) → Kind.
func test_key_of_fallbacks() -> void:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SLAM
	assert_str(BossMoveTally.key_of(d)).is_equal("SLAM")
	d.move_name = "칼 바람"
	assert_str(BossMoveTally.key_of(d)).is_equal("칼_바람")
	d.move_name = ""
	d.resource_path = "res://data/enemies/boss_x.tres::Resource_ab1"
	assert_str(BossMoveTally.key_of(d)).is_equal("SLAM_Resource_ab1")
	assert_str(BossMoveTally.key_of(null)).is_equal("?")


## 이어치기 3타(3연 베기 같은 사슬)는 한 번 쓴 것: starts 1 · hits 1 · chained 0 · blows 3.
## 따로 두 번 연달아 쓰면 chained 1 (이어치기 타는 연속 판정에 들지 않는다).
func test_follow_up_chain_is_one_use() -> void:
	var b := rig.boss()
	var t := BossMoveTally.new()
	var d := b.attack.data
	var k := BossMoveTally.key_of(d)
	t.tick(b)
	_windup(t, b, d)
	_strike(t, b)
	for i in 2:
		_windup(t, b, d, true)
		_strike(t, b)
	assert_array(t.moves[k]).is_equal([1, 1, 0, 3, 0])
	_windup(t, b, d)  # 같은 수를 다시 고름 (새 쓰기)
	_strike(t, b)
	for i in 2:
		_windup(t, b, d, true)
		_strike(t, b)
	assert_array(t.moves[k]).is_equal([2, 2, 1, 6, 0])


## 같은 틱에 첫 타가 치고 바로 이어치기 예고가 시작돼도: 친 것은 hits로 (이어치기 표시에 덮이지 않음), 이어치기 예고는 starts 없음.
func test_strike_and_follow_windup_same_tick() -> void:
	var b := rig.boss()
	var t := BossMoveTally.new()
	var d := b.attack.data
	var k := BossMoveTally.key_of(d)
	t.tick(b)
	_windup(t, b, d)
	b.attack.strikes += 1  # 첫 타가 치고
	b.attack.last_struck = d
	b.attack._chain_hit = true  # 같은 틱에 이어치기 예고 시작
	b.attack.state = EnemyAttack.State.WINDUP
	t.tick(b)
	assert_array(t.moves[k]).is_equal([1, 1, 0, 1, 0])
	_strike(t, b)  # 이어치기 타
	assert_array(t.moves[k]).is_equal([1, 1, 0, 2, 0])


## 맞힘 (land, 12-14): 영웅 체력이 우두머리가 친 틱에 줄면 그 쓰기에 하나 — 이어치기 타가 또 맞혀도 쓰기마다 한 번.
func test_land_counts_once_per_use() -> void:
	var b := rig.boss()
	var p := rig.player
	var t := BossMoveTally.new()
	var d := b.attack.data
	t.tick(b, p)
	b.attack.data = d
	b.attack._chain_hit = false
	b.attack.state = EnemyAttack.State.WINDUP
	t.tick(b, p)
	_hurt(p, b, &"attack")
	b.attack.strikes += 1
	b.attack.last_struck = d
	b.attack.state = EnemyAttack.State.RECOVER
	t.tick(b, p)
	b.attack.data = d
	b.attack._chain_hit = true  # 이어치기 타도 맞힘 → 같은 쓰기라 그대로 1
	b.attack.state = EnemyAttack.State.WINDUP
	t.tick(b, p)
	_hurt(p, b, &"attack")
	b.attack.strikes += 1
	b.attack.state = EnemyAttack.State.RECOVER
	t.tick(b, p)
	assert_int(int(t.moves[BossMoveTally.key_of(d)][4])).is_equal(1)
	assert_str(t.line("x")).contains("land=1")


## 친 틱이 아닌데 우두머리 피해 (따라붙는 내닫기 등)는 '_other'. 다른 적이 친 것은 안 셈.
func test_land_other_and_foreign() -> void:
	var b := rig.boss()
	var p := rig.player
	var t := BossMoveTally.new()
	t.tick(b, p)
	_hurt(p, b, &"attack")
	t.tick(b, p)
	_hurt(p, null, &"arrow")
	t.tick(b, p)
	assert_int(int(t.moves["_other"][4])).is_equal(1)
	assert_int(t.moves.size()).is_equal(1)


## 표시(BossMark): 우두머리가 깐 표시를 본 쓰기에 묶고, 표시가 터져 지워진 뒤 '표시'로 맞아도 그 쓰기에 하나 (지워진 노드를 들고 있지 않음).
func test_land_by_mark_after_mark_is_freed() -> void:
	var b := rig.boss()
	var p := rig.player
	var t := BossMoveTally.new()
	var d := b.attack.data
	t.tick(b, p)
	b.attack.data = d
	b.attack._chain_hit = false
	b.attack.state = EnemyAttack.State.WINDUP
	var m := BossMark.new()
	m.source = b
	m.set_physics_process(false)
	b.get_parent().add_child(m)
	t.tick(b, p)
	m.free()  # 터진 틱에 지워짐
	t.tick(b, p)
	_hurt(p, null, &"mark")
	t.tick(b, p)
	assert_int(int(t.moves[BossMoveTally.key_of(d)][4])).is_equal(1)


## 영웅 체력을 깎고 맞은 기록을 남긴다 (PlayerHurt.hit이 HitLog.note를 부르는 것과 같은 칸).
static func _hurt(p: Player, src: Object, cause: StringName) -> void:
	p.health.current -= 5
	HitLog.cur = src
	p.hit_log.note(cause)
	HitLog.cur = null
