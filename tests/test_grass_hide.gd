extends GdUnitTestSuite
## 초충도 풀숲 (GrassPlan·GrassHide): 숨으면 적이 겨냥을 놓친다 (우두머리·바로 곁·공격 중은 예외), 나오며 친 첫 공격 ×1.5.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SAIM := preload("res://data/heroes/shin_saimdang.tres")
const MOUSE := preload("res://data/enemies/cc_mouse.tres")
const GRASS := preload("res://data/stages/hazards/chochungdo_grass.tres")
const DT := 1.0 / 60.0


func after_test() -> void:
	for n in get_children():
		if n is StageHazards:
			n.free()


func test_inside_and_ambush_extra() -> void:
	var pts := PackedVector3Array([Vector3(0, 0, 100)])
	assert_int(GrassPlan.inside(pts, Vector2(90, 0))).is_equal(0)
	assert_int(GrassPlan.inside(pts, Vector2(110, 0))).is_equal(-1)
	assert_int(GrassPlan.ambush_extra(20, 1.5)).is_equal(10)
	assert_int(GrassPlan.ambush_extra(1, 1.5)).is_equal(1)
	assert_int(GrassPlan.ambush_extra(20, 1.0)).is_equal(0)


func test_state_hides_then_arms_ambush_on_leaving_and_spend_reveals() -> void:
	var st := GrassPlan.State.new(GRASS)
	assert_int(st.step(DT, true)).is_equal(1)
	assert_bool(st.hidden()).is_true()
	assert_bool(st.ambush_ready()).is_true()  # 숨은 채로 쳐도 기습
	assert_int(st.step(DT, false)).is_equal(-1)
	assert_bool(st.hidden()).is_false()
	assert_bool(st.ambush_ready()).is_true()  # 나온 뒤 잠깐
	for i in roundi((GRASS.ambush_window + 0.05) / DT):
		st.step(DT, false)
	assert_bool(st.ambush_ready()).is_false()
	st.step(DT, true)
	st.spend()
	assert_bool(st.hidden()).is_false()  # 친 뒤엔 풀숲 안이어도 드러난다
	for i in roundi((GRASS.reveal_time + 0.05) / DT):
		st.step(DT, true)
	assert_bool(st.hidden()).is_true()


func _setup() -> GrassHide:
	var hz := StageHazards.new()
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	h.max = 100
	h.current = 100
	p.add_child(h)
	add_child(p)
	p.hero = SAIM
	p.set_physics_process(false)
	hz.player = p
	add_child(hz)
	hz.setup([GRASS] as Array[StageHazardData])
	var g := hz.get_child(0) as GrassHide
	g.set_physics_process(false)
	return g


func _enemy(at: Vector2, target: Node2D, boss: bool = false) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = MOUSE
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = at
	e.health.max = 999
	e.health.current = 999
	e.target = target
	if boss:
		e.add_to_group(Enemy.BOSS_GROUP)
	return e


func _grass_center() -> Vector2:
	return Vector2(GRASS.patches[0].x, GRASS.patches[0].y)


func test_hiding_fools_minions_but_not_bosses_or_close_ones_and_leaving_restores() -> void:
	var g := _setup()
	var p := g.host.player
	var far := _enemy(_grass_center() + Vector2(400, 0), p)
	var near := _enemy(_grass_center() + Vector2(40, 0), p)
	var boss := _enemy(_grass_center() + Vector2(-400, 0), p, true)
	p.global_position = _grass_center()
	g._physics_process(DT)
	assert_bool(g.state.hidden()).is_true()
	assert_object(far.target).is_not_same(p)  # 들어간 자리 미끼로
	assert_object(near.target).is_same(p)  # 바로 곁은 안다
	assert_object(boss.target).is_same(p)  # 우두머리는 속지 않는다
	p.global_position = _grass_center() + Vector2(0, 600)
	g._physics_process(DT)
	assert_object(far.target).is_same(p)
	assert_int(g.hides).is_equal(1)
	assert_int(g.lost_aims).is_equal(1)


func test_first_hit_after_leaving_is_an_ambush_and_only_once() -> void:
	var g := _setup()
	var p := g.host.player
	var e := _enemy(Vector2(2000, 2000), p)
	var e2 := _enemy(Vector2(2100, 2000), p)
	p.global_position = _grass_center()
	g._physics_process(DT)  # 숨고 적 피해 알림에 붙는다
	p.global_position = _grass_center() + Vector2(0, 600)
	g._physics_process(DT)  # 나옴: 기습 시간
	e.health.damage(20)
	e2.health.damage(20)  # 같은 틀(한 번 휘두름)에 맞은 다른 적도 기습
	assert_int(e.health.current).is_equal(999 - 30)
	assert_int(e2.health.current).is_equal(999 - 30)
	assert_int(g.ambushes).is_equal(1)
	g._physics_process(DT)  # 다음 틀: 기습을 썼다
	e.health.damage(20)
	assert_int(e.health.current).is_equal(999 - 50)
	assert_int(g.ambushes).is_equal(1)


## 풀숲을 새로 깔며 풀릴 때: 속아 있던 적의 겨냥이 영웅에게 돌아온다 (풀린 미끼를 겨눈 채 남으면 출시 엔진이 죽는 꼴).
func test_freed_grass_gives_the_aim_back() -> void:
	var g := _setup()
	var p := g.host.player
	var far := _enemy(_grass_center() + Vector2(400, 0), p)
	p.global_position = _grass_center()
	g._physics_process(DT)
	assert_object(far.target).is_not_same(p)
	g.free()
	assert_bool(is_instance_valid(far.target)).is_true()
	assert_object(far.target).is_same(p)


## 미리 계산해 둔 풀잎 (2026-12-03 한가한 틀): 덩이마다 풀잎 수·뿌리·높이가 예전 식 그대로.
func test_cached_blades_match_the_old_formula() -> void:
	var g := _setup()
	g._cache_blades()
	var d := g.data
	assert_int(g._blade_from.size()).is_equal(d.patches.size() + 1)
	for i in d.patches.size():
		var c := Vector2(d.patches[i].x, d.patches[i].y)
		var r := d.patches[i].z
		var n := int(d.blades_per_100 * r / 100.0 * r / 100.0 * 3.0)
		assert_int(g._blade_from[i + 1] - g._blade_from[i]).is_equal(n)
		if n < 3:
			continue
		var k := 2
		var a := k * 2.39996 + i
		var dd := sqrt(float(k) / n) * r * 0.92
		var j := g._blade_from[i] + k
		assert_vector(g._blade_base[j]).is_equal_approx(c + Vector2(cos(a) * dd, sin(a) * dd * 0.62), Vector2.ONE * 0.01)
		assert_float(g._blade_tip[j].y).is_equal_approx(-(38.0 + 22.0 * absf(sin(k * 1.7 + i))), 0.01)


## 곁에 있는 덩이만 흔들린다 (2026-12-03 배경 움직임 최소): 덩이 반지름 + 30 안이면 그 번호, 멀면 -1.
func test_near_patch_is_only_the_one_beside_the_hero() -> void:
	var g := _setup()
	var pt := g.data.patches[0]
	assert_int(g.near_patch(Vector2(pt.x, pt.y))).is_equal(0)
	assert_int(g.near_patch(Vector2(pt.x, pt.y) + Vector2(pt.z + 29.0, 0))).is_equal(0)
	assert_int(g.near_patch(Vector2(1e6, 1e6))).is_equal(-1)


## 튕겨 떠서 풀숲 위를 지나는 동안은 옅어지지 않는다 (33): 숨음 셈은 그대로, 내려앉으면 옅어진다.
func test_flung_over_grass_stays_clear() -> void:
	var g := _setup()
	var p := g.host.player
	var view := p.get_node_or_null("PlayerView") as CanvasItem
	if view == null:
		view = Node2D.new()
		view.name = "PlayerView"
		p.add_child(view)
	p.global_position = _grass_center()
	p.hinder.fling(Vector2.ZERO, 0.5, Vector2(78, 0.5), 84.0)
	g._physics_process(DT)
	assert_bool(g.state.hidden()).is_true()
	assert_float(view.modulate.a).is_equal(1.0)
	p.hinder.fling(Vector2.ZERO, 0.0, Vector2.ZERO, 0.0)
	g._physics_process(DT)
	assert_float(view.modulate.a).is_equal_approx(GRASS.hidden_alpha, 0.001)


## 숨은 채 장치를 새로 깔면 (다음 구역) 비친 몸이 남지 않는다 (37).
func test_leaving_the_zone_while_hidden_clears_the_view() -> void:
	var g := _setup()
	var hz := g.host
	var view := Node2D.new()
	view.name = "PlayerView"
	hz.player.add_child(view)
	hz.player.global_position = Vector2(GRASS.patches[0].x, GRASS.patches[0].y)
	g._physics_process(DT)
	assert_float(view.modulate.a).is_equal_approx(GRASS.hidden_alpha, 0.001)
	hz.setup([] as Array[StageHazardData])
	assert_float(view.modulate.a).is_equal(1.0)
