extends GdUnitTestSuite
## 북이 받을 적을 만난다 (메인 12-22): 4군 6진은 보통에도 졸병이 덤비고, 한산은 북잡이가 조총 줄과 같은 물결에 있다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")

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
	await get_tree().process_frame
	sp.formations.clear()
	for c in sp.get_children():
		c.free()
	BossSim.reset_globals()


func _spawn(id: String, at: Vector2) -> Enemy:
	var e := sp.spawn_at(load("res://data/enemies/%s.tres" % id) as EnemyData, at)
	e.set_physics_process(false)
	return e


func _winding(list: Array) -> int:
	return list.filter(func(e: Enemy) -> bool: return e.attack.state == EnemyAttack.State.WINDUP).size()


func _strike(id: String) -> DrumVolley:
	var v := _spawn(id, Vector2(0, -200)).get_node("DrumVolley") as DrumVolley
	v.set_physics_process(false)
	v.strike()
	return v


## 4군 6진: 졸병 셋까지.
func test_four_garrisons_three_soldiers_join() -> void:
	var men: Array = []
	for i in 5:
		men.append(_spawn("fg_soldier", Vector2(i * 20 - 40, 20)))
	_strike("fg_driver_elite")
	assert_int(_winding(men)).is_equal(3)


## 한산 3물결 (12-28 중장을 넷째로 옮기며 졸병 물결이 셋째로): 북 신호수가 조총 줄과 같은 물결에, 둘째 줄보다 먼저 나온다 (메인 12-22 "북잡이가 조총 줄과 같은 물결에"). 이마이는 6물결에 남는다.
func test_hansan_drum_meets_the_gunner_line() -> void:
	var st := load("res://data/stages/hansan_1592.tres") as StageTheme
	var d := load("res://data/enemies/hs_drum_signal.tres") as EnemyData
	var at := st.waves.waves.filter(func(x: WaveData) -> bool: return x.enemies.has(d))  # 번호가 아니라 북 신호수가 있는 물결
	assert_int(at.size()).is_equal(1)
	var w: WaveData = at[0]
	assert_int(w.enemies.count(d)).is_equal(1)
	assert_int(w.enemies.find(d)).is_less(w.formation_after[1])
	assert_bool(w.formations.any(func(f: FormationData) -> bool: return f.on_drum)).is_true()
	assert_object(d.drum_volley).is_not_null()
	assert_object(d.boss_feel).is_null()  # 중장이 아니다: 쓰러져도 처치 연출 없음
	assert_bool(st.waves.waves[5].enemies.has(load("res://data/enemies/waegun_captain.tres"))).is_true()
	assert_bool(TroopLink.data().marks.has(d.id)).is_true()
