extends GdUnitTestSuite
## 끝없는 싸움 12-23 (메인): 졸병은 한 무리씩 같은 쪽에서 붙어 나오고, 빈자리가 한 무리만큼 나면 다음 무리가 온다.
## 그림 띠 끝 옅어짐 (StripTip)과 한 장뿐인 패 바로 익히기 (CardAuto)도 여기.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const FIELD := "res://data/stages/survival_field.tres"

var player: Player
var sp: EnemySpawner


func after_test() -> void:
	StripTip.px = 0.0
	CardFree.on = false


func _rig(cap: int) -> SurvivalData:
	player = auto_free(Player.new())
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2.ZERO
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	add_child(sp)
	sp.set_physics_process(false)
	sp.spawn_table = [SOLDIER]
	sp.spawn_weights = PackedFloat32Array([1])
	var d := SurvivalData.new()
	d.cap = cap
	d.early_cap = PackedFloat32Array()
	d.spawn_per_tick = 2
	d.pack_min = 4
	d.pack_max = 4
	SurvivalSpawn.setup(sp, d, 77)
	return d


func _enemies() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for c in sp.get_children():
		if c is Enemy and not (c as Enemy).health.is_dead() and not c.is_queued_for_deletion():
			out.append(c)
	return out


## 무리 넷은 서로 붙어 (흩어짐 지름 안) 화면 밖 같은 쪽에 선다. 다음 무리는 다른 자리.
func test_a_pack_arrives_together_on_one_side() -> void:
	var d := _rig(8)
	for i in 2:
		SurvivalSpawn.tick(sp, 1.0 / 60.0)
	var first := _enemies()
	assert_int(first.size()).is_equal(4)
	var view := Rect2(-360, -640, 720, 1280)
	for a in first:
		assert_bool(view.has_point(a.global_position)).is_false()
		for b in first:
			assert_float(a.global_position.distance_to(b.global_position)).is_less_equal(d.pack_spread * 2.0 + 1.0)
	for i in 2:
		SurvivalSpawn.tick(sp, 1.0 / 60.0)
	var all := _enemies()
	assert_int(all.size()).is_equal(8)
	var c0 := Vector2.ZERO
	var c1 := Vector2.ZERO
	for i in 4:
		c0 += all[i].global_position / 4.0
		c1 += all[i + 4].global_position / 4.0
	assert_float(c0.distance_to(c1)).is_greater(d.pack_spread * 2.0)


## 가득 찬 뒤: 하나 죽어서는 안 나오고, 한 무리만큼(넷) 비면 바로 다음 무리.
func test_next_pack_waits_for_a_packs_worth_of_room() -> void:
	_rig(8)
	for i in 6:
		SurvivalSpawn.tick(sp, 1.0 / 60.0)
	assert_int(sp.alive_count()).is_equal(8)
	var list := _enemies()
	for i in 3:
		list[i].health.kill()
	for i in 3:
		SurvivalSpawn.tick(sp, 1.0 / 60.0)
	assert_int(sp.survival.spawned).is_equal(8)
	list[3].health.kill()
	for i in 3:
		SurvivalSpawn.tick(sp, 1.0 / 60.0)
	assert_int(sp.survival.spawned).is_equal(12)


## 벌판 자료: 상한은 그대로 14, 무리 켜짐, 첫 바퀴부터 화면에 열 마리 (가운데값 9 이상을 겨눔).
func test_field_data_keeps_cap_and_fills_early() -> void:
	var s: SurvivalData = (load(FIELD) as StageTheme).survival
	assert_int(s.cap).is_equal(14)
	assert_int(s.pack_max).is_greater_equal(s.pack_min)
	assert_int(s.pack_min).is_greater(1)
	assert_int(ceili(s.cap * s.cap_scale(0))).is_greater_equal(10)


## 띠 끝 옅어짐: 꺼지면 토막 하나 (예전 그리기 그대로), 켜지면 끝 px 안이 계단으로 옅어지고 그 앞은 그대로.
func test_strip_tip_fades_only_the_end() -> void:
	assert_array(StripTip.cuts(0.0, 1.0, 700.0, 700.0)).is_equal([[0.0, 1.0, 1.0]])
	StripTip.px = 60.0
	assert_array(StripTip.cuts(0.0, 0.5, 700.0, 700.0)).is_equal([[0.0, 0.5, 1.0]])
	assert_array(StripTip.cuts(0.0, 1.0, 300.0, 700.0)).is_equal([[0.0, 1.0, 1.0]])  # 아직 끝까지 안 그어짐
	var cuts := StripTip.cuts(0.5, 1.0, 700.0, 700.0)
	assert_int(cuts.size()).is_equal(1 + StripTip.STEPS)
	assert_float(float(cuts[0][1]) * 700.0).is_equal_approx(640.0, 0.01)
	assert_float(float(cuts[-1][1])).is_equal_approx(1.0, 0.0001)
	for i in range(1, cuts.size()):
		assert_float(float(cuts[i][0])).is_equal_approx(float(cuts[i - 1][1]), 0.0001)  # 빈틈 없이 이어짐
		assert_float(float(cuts[i][2])).is_less(float(cuts[i - 1][2]))  # 갈수록 옅게


class FakeMain extends Node:
	var player: Node2D = null


## 한 장뿐인 패: 곁 모드에서만 창 없이 익힘 (보통 전장·여러 장은 창).
func test_single_card_is_taken_only_in_side_modes() -> void:
	var m: FakeMain = auto_free(FakeMain.new())
	var u := UpgradeDef.new()
	u.title = "잔칼"
	assert_bool(CardAuto.take(m, [u], false)).is_false()  # 보통 전장
	CardFree.on = true
	assert_bool(CardAuto.take(m, [u, u], false)).is_false()
	assert_bool(CardAuto.take(m, [], false)).is_false()
	assert_str(CardAuto.line(u)).contains("잔칼")
