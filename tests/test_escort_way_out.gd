extends GdUnitTestSuite
## 지옥 겹침 (BossEscort): 바닥이 열려 있고 대장 공격 밖인 같은 한 자리가 있을 때만 호위가 끼어든다 (12-27 코드 검토 11).

const E_STATE := EnemyAttack.State

var sp: EnemySpawner
var player: Player


func before_test() -> void:
	EnemyAttack.clock = func() -> float: return 100.0
	BossEscort.counts = {}
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 100)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = player
	sp.horde_enabled = false
	sp.difficulty_mode = 2
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	BossSim.reset_globals()
	EnemyAttack.clock = Callable()
	EnemyAttack.active_windups = 0


## 대장의 둥근 내려찍기 (가운데 at, 반지름 r)가 곧 떨어질 때 옆에 선 호위가 겹치나. 호위의 줄은 가로다.
func _overlaps(at: Vector2, r: float, wall: Callable) -> bool:
	var st := load("res://data/stages/myeongnyang_1597.tres") as StageTheme
	sp.elite_data = st.elite
	sp.blocked_check = wall
	var b := sp.spawn_at(BossModePick.apply(st.boss), Vector2.ZERO)
	var d := BossEscort.data_of(b)
	var e := sp.spawn_at(load("res://data/enemies/%s.tres" % d.id), Vector2(150, 100))
	for x: Enemy in [b, e]:
		x.set_physics_process(false)
		x.difficulty_mode = 2
		x.target = player
		x.attack.cancel()
		x.attack.hold_left = 0.0
	e.set_meta(BossFrenzyRoar.SUMMONED, true)
	var shot := EnemyAttackData.new()
	shot.kind = EnemyAttackData.Kind.SLAM
	shot.move_name = String(d.move)
	shot.radius = r
	shot.damage = 5
	b.attack.data = shot
	b.attack.state = E_STATE.WINDUP
	b.attack.windup_serial += 1
	b.attack.target_point = at
	b.attack._windup_total = 1.0
	b.attack._timer = 0.2
	BossEscort.tick(b, sp)
	var on := e.attack.state == E_STATE.WINDUP
	assert_int(int(BossEscort.counts.get("overlap", 0))).is_equal(int(on))
	for x: Enemy in [b, e]:
		x.attack.cancel()
		x.free()
	BossEscort.counts = {}
	return on


## 대장 공격 바로 밖: 위는 대장 공격 안, 아래는 벽. 따로 보면 둘 다 통과하지만 설 자리가 없다.
func test_one_side_is_a_wall_and_the_other_is_the_boss() -> void:
	var at := Vector2(0, -30)
	assert_bool(_overlaps(at, 90.0, func(_p: Vector2, _m: float) -> bool: return false)).is_true()
	assert_bool(_overlaps(at, 90.0, func(p: Vector2, _m: float) -> bool: return p.y < 60.0)).is_true()  # 벽이 대장 쪽이면 아래로 나간다
	assert_bool(_overlaps(at, 90.0, func(p: Vector2, _m: float) -> bool: return p.y > 150.0)).is_false()


## 대장 공격 안: 줄을 벗어나는 쪽으로 나갈 자리가 다 벽이면 (옆으로만 열림, 거기는 호위의 줄) 끼어들지 않는다.
func test_the_way_out_of_the_boss_attack_is_walled() -> void:
	var at := Vector2(0, 100)
	assert_bool(_overlaps(at, 110.0, func(_p: Vector2, _m: float) -> bool: return false)).is_true()
	assert_bool(_overlaps(at, 110.0, func(p: Vector2, _m: float) -> bool: return p.y > 180.0)).is_true()  # 위는 열렸다
	assert_bool(_overlaps(at, 110.0, func(p: Vector2, _m: float) -> bool: return absf(p.y - 100.0) > 80.0)).is_false()
