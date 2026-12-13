extends GdUnitTestSuite
## K5 (12-13, 중장·정예 설계 공용 코드): 북 박자 일제·volley 사격은 동시 예고 상한 4를 건너뛰지 않고 통째로 한 자리로 센다.
## 따로 예고 + 예약이 상한을 채웠으면 마지막 박자를 미루고, 일제로 시작한 몹 수는 따로 셈에서 빠진다.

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


func _fill_solo(n: int) -> void:
	EnemyAttack.active_windups = n
	EnemyAttack.volley_windups = 0


func test_drum_strike_waits_while_cap_is_full_then_goes_as_one_slot() -> void:
	var r := _drummer()
	var v: DrumVolley = r[1]
	var d: DrumVolleyData = r[2]
	var near := sp.spawn_at(SOLDIER, Vector2(30, 0))
	var near2 := sp.spawn_at(SOLDIER, Vector2(-30, 0))
	for o in [near, near2]:
		o.set_physics_process(false)
	_fill_solo(EnemyAttack.max_concurrent)  # 중장 예고 등으로 상한이 참
	var beats := _beat_until_strike(v, d)
	assert_array(beats).is_equal([1, 2])  # 마지막 박자는 미룸
	assert_int(near.attack.state).is_equal(EnemyAttack.State.READY)
	_fill_solo(EnemyAttack.max_concurrent - 1)  # 한 자리 남
	var b := 0
	for i in 20:
		b = v.tick(d.cap_retry)
		if b > 0:
			break
	assert_int(b).is_equal(d.beats)
	assert_int(near.attack.state).is_equal(EnemyAttack.State.WINDUP)
	assert_int(near2.attack.state).is_equal(EnemyAttack.State.WINDUP)
	assert_int(EnemyAttack.volley_windups).is_equal(2)
	assert_int(EnemyAttack.solo_windups()).is_equal(EnemyAttack.max_concurrent - 1)  # 일제 둘은 따로 셈에 안 들어감
	assert_bool(EnemyAttack.active_windups + WindupReserve.slots() < EnemyAttack.max_concurrent).is_false()  # 일제가 마지막 자리를 씀: 따로 예고는 더 못 옴 (보이는 묶음 ≤ 4)
	near.attack.cancel()
	near2.attack.cancel()
	assert_int(EnemyAttack.volley_windups).is_equal(0)


func test_volley_shooter_respects_cap() -> void:
	var gun := sp.spawn_at(SOLDIER, Vector2(30, 0))
	gun.set_physics_process(false)
	var d := gun.attack.data.duplicate() as EnemyAttackData
	d.volley = true
	gun.attack.data = d
	gun.attack.first_shot_free = true  # 박자 창은 보지 않음 (상한만)
	gun.attack._cooldown = 0.0  # 나온 뒤 첫 쉼 없이
	_fill_solo(EnemyAttack.max_concurrent)
	assert_bool(EnemyAttackPhase.may_start(gun.attack, gun.global_position, player)).is_false()
	EnemyAttack.volley_windups = 3  # 셋은 일제 → 따로 하나
	assert_bool(EnemyAttackPhase.may_start(gun.attack, gun.global_position, player)).is_true()
	assert_bool(gun.attack.begin_windup(gun.global_position, player)).is_true()
	assert_int(EnemyAttack.volley_windups).is_equal(4)  # volley 사격도 일제로 셈
	gun.attack.cancel()
	assert_int(EnemyAttack.volley_windups).is_equal(3)


func test_stale_volley_count_heals_on_next_first_windup() -> void:
	EnemyAttack.active_windups = 0
	EnemyAttack.volley_windups = 5  # 지난 시험·판이 남긴 수
	var o := sp.spawn_at(SOLDIER, Vector2(30, 0))
	o.set_physics_process(false)
	assert_bool(o.attack.begin_windup(o.global_position, player)).is_true()
	assert_int(EnemyAttack.volley_windups).is_equal(0)
	assert_int(EnemyAttack.solo_windups()).is_equal(1)
