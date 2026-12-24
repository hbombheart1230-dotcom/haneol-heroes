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


## 벌판 자료: 적게 시작해 넷째 바퀴에 14, 그 뒤로도 14 (S20에서 20·24는 떨어짐). 무리 켜짐, 등장 자리는 화면 바로 밖.
func test_field_data_climbs_to_the_cap_and_stays() -> void:
	var s: SurvivalData = (load(FIELD) as StageTheme).survival
	assert_int(s.pack_max).is_greater_equal(s.pack_min)
	assert_int(s.pack_min).is_greater(1)
	var caps := range(9).map(func(k: int) -> int: return ceili(s.cap * s.cap_scale(k)))
	assert_array(caps).is_equal([9, 11, 13, 14, 14, 14, 14, 14, 14])
	assert_float(s.edge_min).is_greater(0.0)
	assert_float(s.edge_max).is_less_equal(30.0)
	assert_float(s.pack_spread).is_less_equal(30.0)
	assert_float(s.rush_in).is_greater(1.0)


## 화면 밖의 졸병만 들어올 때까지 빨리 걷는다. 이 길로 나온 졸병이 아니면 (정예·대장) 그대로, 들어오면 저절로 풀린다.
func test_only_grunts_outside_the_view_hurry_in() -> void:
	_rig(4)
	for i in 2:
		SurvivalSpawn.tick(sp, 1.0 / 60.0)
	var list := _enemies()
	assert_int(list.size()).is_equal(4)
	for e in list:
		e.set_physics_process(false)
		e._boost_left = 0.0  # 등장하는 틱에 이미 걸렸을 수 있다
	list[1].global_position = Vector2.ZERO
	list[2].remove_meta(SurvivalSpawn.META)
	SurvivalSpawn.rush(sp, Rect2(-360, -640, 720, 1280), 1.5)
	assert_float(list[0].speed_scale()).is_equal_approx(1.5, 0.001)
	assert_float(list[1].speed_scale()).is_equal_approx(1.0, 0.001)
	assert_float(list[2].speed_scale()).is_equal_approx(1.0, 0.001)
	# 북 둘레 (1.3배)가 남은 시간을 늘려도, 화면에 들어오면 1.5배는 풀리고 북의 배율만 남는다
	list[0].global_position = Vector2.ZERO
	list[0].boost(1.3, EnemyAura.HOLD)
	assert_float(list[0].speed_scale()).is_equal_approx(1.5, 0.001)
	SurvivalSpawn.rush(sp, Rect2(-360, -640, 720, 1280), 1.5)
	list[0].boost(1.3, EnemyAura.HOLD)
	assert_float(list[0].speed_scale()).is_equal_approx(1.3, 0.001)


## 등장 틱이 자료의 빠르기로 스스로 건다 (훑기 간격 안에).
func test_tick_applies_the_rush_from_the_data() -> void:
	var d := _rig(4)
	d.rush_in = 2.0
	for i in SurvivalSpawn.RECALL_EVERY + 4:
		SurvivalSpawn.tick(sp, 1.0 / 60.0)
		for e in _enemies():
			e.set_physics_process(false)
		await get_tree().physics_frame
	for e in _enemies():
		assert_float(e.speed_scale()).is_equal_approx(2.0, 0.001)


## 나오는 순간 몸 (발에서 위로 선 그림)이 화면에 걸리지 않는다: 어느 쪽에서 나오든, 무리든 하나씩이든.
func test_no_part_of_the_body_shows_at_the_spawn() -> void:
	var d := _rig(8)
	d.edge_min = 10.0
	d.edge_max = 30.0
	d.pack_spread = 30.0
	var view := Rect2(-330, -587, 660, 1174)
	var out := SurvivalSpawn.body_view(view, SOLDIER)
	var pad := OffscreenCatchup.sprite_pad(SOLDIER)
	assert_float(pad.x).is_greater(20.0)
	for i in 300:
		if i % 4 == 0:
			sp.survival.start_pack(4, 4)
		for p: Vector2 in [SurvivalSpawn.pack_point(sp, sp.survival, out, d), SurvivalSpawn.spawn_point(sp, sp.survival, out, d)]:
			assert_bool(view.intersects(Rect2(p.x - pad.x, p.y - pad.y, pad.x * 2.0, pad.y))).override_failure_message(str(p)).is_false()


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


## 큰 벌판의 소품은 칸별 자식이 그린다 (화면 밖 칸은 엔진이 안 그림), 지금 전장들은 예전처럼 한 노드.
func test_big_field_props_are_drawn_per_cell() -> void:
	var st := load(FIELD) as StageTheme
	var big: StageProps = auto_free(StageProps.new())
	add_child(big)
	big.setup(st, st.background_rect)
	assert_int(big.cells.size()).is_greater(8)
	var n := 0
	for c in big.cells:
		n += (c.get("list") as Array).size()
		for it in c.get("list") as Array:
			assert_float(((it[0] as Vector2) - (c.get("list")[0][0] as Vector2)).length()).is_less_equal(StageProps.CELL * 1.5)
	assert_int(n).is_equal(big.items.size())
	var seen := 0  # 화면 한 장(660×1174)에 그림 소품이 두셋 (벌판 여러 곳의 평균)
	var views := 0
	for x in range(-1500, 1501, 750):
		for y in range(-1500, 1501, 750):
			views += 1
			for it in big.items:
				if int(it[1]) == 2 and Rect2(x - 330, y - 587, 660, 1174).has_point(it[0]):
					seen += 1
	assert_float(float(seen) / views).is_between(1.8, 3.5)
	var small: StageProps = auto_free(StageProps.new())
	add_child(small)
	small.setup(load("res://data/stages/hansan_1592.tres"), Rect2(-1130, -1841, 2258, 3386))
	assert_int(small.cells.size()).is_equal(0)
