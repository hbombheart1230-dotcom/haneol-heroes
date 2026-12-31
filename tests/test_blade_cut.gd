extends GdUnitTestSuite
## 죽림공 낫 2연의 벤 자국 (BladeCutFx, 29): 한쪽 끝 → 다른 끝으로 0.08초 안에, 꼬리부터 마름, 띠 밖으로 안 나감, 두 타 다 날이 겨눈 쪽.

const CUT := "res://data/vfx/flow/jungnim_scythe.tres"


func test_draws_fast_then_dries() -> void:
	var d: BladeCutData = load(CUT)
	assert_float(d.draw).is_less_equal(0.08)
	assert_float(BladeCutFx.at_time(d, 0.0).x).is_equal_approx(d.start_k, 0.001)
	assert_float(BladeCutFx.at_time(d, d.draw).x).is_equal_approx(1.0, 0.001)
	assert_float(BladeCutFx.at_time(d, d.draw).y).is_equal(0.0)
	assert_float(BladeCutFx.at_time(d, d.draw + d.hold + d.dry).y).is_equal_approx(1.0, 0.001)


func test_stays_inside_the_band() -> void:
	var d: BladeCutData = load(CUT)
	for i in 21:
		var s := i / 20.0
		var y := BladeCutFx.edge(d, s, 150.0)
		assert_float(y).is_less_equal(75.0)
		assert_float(y - BladeCutFx.thickness(d, s, 150.0)).is_greater_equal(-75.0)
	assert_float(BladeCutFx.edge(d, 0.5, 150.0)).is_equal_approx(75.0, 0.01)  # 가운데 = 판정 끝


func test_both_hits_put_the_edge_on_the_far_side() -> void:
	var el: BossElementSet = load("res://data/vfx/element/jungnim_leaves.tres")
	assert_object(el.own_cut).is_not_null()
	assert_object(FxWarmup.flow_shader(el.own_cut)).is_same(BladeCutFx.SHADER)
	var world: Node2D = auto_free(Node2D.new())
	add_child(world)
	for way: Vector2 in [Vector2(260, 180), Vector2(-260, 180)]:
		var from := Vector2(0, 100) - way * 0.5
		var fx := BladeCutFx.play(world, el.own_cut, from, from + way, 150.0, Vector2.DOWN)
		fx.set_process(false)
		var mid := fx.to_global(Vector2(fx._len * 0.5, BladeCutFx.edge(el.own_cut, 0.5, 150.0)))
		assert_float(mid.y).is_greater(100.0)


## 부채꼴 (공용 부품): 날이 판정 끝을 따라 돌고 밖으로 안 나간다.
func test_cone_edge_follows_the_hit_rim() -> void:
	var world: Node2D = auto_free(Node2D.new())
	add_child(world)
	var fx := BladeCutFx.cone(world, load(CUT), Vector2.ZERO, Vector2.DOWN, 200.0, 100.0, 1.0)
	fx.set_process(false)
	for i in 11:
		var p := fx.to_global(fx.at(i / 10.0, 0.0))
		assert_float(p.length()).is_equal_approx(200.0, 0.1)
		assert_float(absf(p.angle_to(Vector2.DOWN))).is_less_equal(deg_to_rad(50.1))


## 이름으로 고르기: cuts가 먼저, null이면 그 기술만 뺀다. 띠가 아닌 기술은 이름이 있어야만.
func test_cuts_are_picked_by_name() -> void:
	var c: BladeCutData = load(CUT)
	var s := BossElementSet.new()
	s.own_cut = c
	s.cuts = {"뺄 것": null, "부채 베기": c}
	var band := EnemyAttackData.new()
	band.kind = EnemyAttackData.Kind.THRUST
	band.length = 100.0
	band.width = 300.0
	var fan := EnemyAttackData.new()
	fan.kind = EnemyAttackData.Kind.CONE
	assert_object(s.cut_for("아무 띠", band)).is_same(c)
	assert_object(s.cut_for("뺄 것", band)).is_null()
	assert_object(s.cut_for("부채 베기", fan)).is_same(c)
	assert_object(s.cut_for("다른 부채", fan)).is_null()


## 대숲 낫질은 도는 베기(부채꼴 360°)만 벤 자국, 같은 이름의 자세 잡기·움켜잡기는 그대로. 꼬리는 다 돌고 곧 마른다.
func test_reap_circles_once_only_for_the_spin() -> void:
	var s: BossElementSet = load("res://data/vfx/element/jungnim_leaves.tres")
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.CONE
	var c := s.cut_for("대숲 낫질", d)
	assert_object(c).is_not_null()
	assert_float(c.draw + c.hold + c.dry).is_less_equal(0.65)
	assert_float(BladeCutFx.at_time(c, c.draw).y).is_greater(0.3)  # 다 돌았을 땐 꼬리가 이미 마르는 중 (고리로 안 보이게)
	var world: Node2D = auto_free(Node2D.new())
	add_child(world)
	var fx := BladeCutFx.cone(world, c, Vector2.ZERO, Vector2.DOWN, 240.0, 360.0, -1.0)
	fx.set_process(false)
	assert_float(c.span * 360.0).is_less_equal(300.0)  # 가장 많이 보일 때도 온 고리가 아니다 (메인 12-24)
	assert_float(fx.at(0.0, 0.0).length()).is_less(200.0)
	assert_float(fx.at(0.9, 0.0).length()).is_equal_approx(240.0, 0.1)
	for k: int in [EnemyAttackData.Kind.SLAM, EnemyAttackData.Kind.THRUST]:
		d.kind = k
		assert_object(s.cut_for("대숲 낫질", d)).is_null()


## 갈다합 도끼: 내려베기와 이어 치는 가로 타 둘 다 벤 자국, 다음 예고(이어치기 틈) 언저리에서 다 마른다. 붓 그림은 안 나온다.
func test_galdahap_axe_cuts_dry_before_the_next_tell() -> void:
	var e: EnemyData = load("res://data/enemies/jurchen_chieftain.tres")
	var s: BossElementSet = load("res://data/vfx/element/galdahap_snow.tres")
	var n := 0
	for p: EnemyAttackData in e.patterns:
		if p.move_name != "도끼 휘두르기":
			continue
		var x := p
		while x and x.move_name == "도끼 휘두르기":
			var c := s.cut_for(x.move_name, x)
			assert_object(c).is_not_null()
			if x.follow_up:
				assert_float(c.draw + c.hold + c.dry).is_less_equal(x.follow_gap + 0.1)
			n += 1
			x = x.follow_up
	assert_int(n).is_greater_equal(2)


## 도끼 (갈다합): 날이 띠 밖으로 안 나가면서 낫보다 깊고 굵다.
func test_axe_is_heavier_than_the_scythe_and_stays_in_band() -> void:
	var axe: BladeCutData = load("res://data/vfx/flow/galdahap_cut.tres")
	var scythe: BladeCutData = load(CUT)
	assert_float(axe.depth * (1.0 + axe.cover)).is_greater(scythe.depth * 1.4)
	assert_float(axe.edge_px).is_greater(scythe.edge_px)
	for i in 21:
		var s := i / 20.0
		assert_float(BladeCutFx.edge(axe, s, 175.0)).is_less_equal(87.5)


## 셋이 색만 다른 같은 획이 아니게 (메인 12-24): 낫 = 휘고 뾰족, 도끼 = 두껍고 느리고 뭉툭, 칼 = 거의 곧고 얇고 금이 남음.
func test_three_bosses_cut_differently() -> void:
	var scythe: BladeCutData = load(CUT)
	var axe: BladeCutData = load("res://data/vfx/flow/galdahap_cut.tres")
	var blade: BladeCutData = load("res://data/vfx/flow/limanju_blade.tres")
	assert_float(blade.bow).is_less(scythe.bow * 0.4)
	assert_float(blade.depth).is_less(scythe.depth)
	assert_float(blade.crack).is_greater(0.0)
	assert_float(axe.blunt).is_greater(0.5)
	assert_float(axe.draw).is_greater(scythe.draw * 1.4)
	assert_float(scythe.blunt + scythe.crack + axe.crack).is_equal(0.0)
	assert_object((load("res://data/vfx/element/limanju_ice.tres") as BossElementSet).own_cut).is_same(blade)


## 당랑거철 (30): 풀 덩어리 대신 벤 자국, 다음 타가 들어오기 전에 다 마르고, 진짜 치는 길에서 한 번씩 반대쪽으로. 획의 가운데 = 판정의 가운데.
func test_mantis_beat_claws_are_alternating_cuts() -> void:
	var was := Feedback.instance
	var fb: Feedback = auto_free(Feedback.new())
	fb.fx = auto_free(FxLayer.new())
	add_child(fb.fx)
	add_child(fb)
	Feedback.instance = fb
	var e: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	e.data = load("res://data/enemies/chochungdo2_mantis.tres") as EnemyData
	add_child(e)
	e.set_physics_process(false)
	e.attack.aim_origin = Vector2(12, 34)
	e.attack.aim_dir = Vector2.DOWN
	var a := e.data.boss_feel.big_beat.attack.follow_up
	var last := 0.0
	for i in 4:
		assert_int(a.kind).is_equal(EnemyAttackData.Kind.CONE)
		assert_int(a.sweep_side).is_equal(0)
		assert_bool(BladeCutFx.strike(e, a)).is_true()
		var fx := fb.fx.get_children().filter(func(c: Node) -> bool: return c is BladeCutFx)[-1] as BladeCutFx
		assert_float(absf(fx._side)).is_equal(1.0)
		if i > 0:
			assert_float(fx._side).is_equal(-last)
		last = fx._side
		assert_vector(fx.global_position).is_equal_approx(Vector2(12, 34), Vector2(0.01, 0.01))
		if a.follow_up:
			assert_float(fx.data.life()).is_less(a.follow_gap + a.follow_up.windup)
		a = a.follow_up
	assert_object(a).is_null()
	Feedback.instance = was


## 모용희: 눈발이 따라붙는 네 번째 꼴. 다른 셋에는 눈발이 없다.
func test_murong_blade_trails_snow() -> void:
	var m: BladeCutData = (load("res://data/vfx/element/murongxi_blizzard.tres") as BossElementSet).own_cut
	assert_object(m).is_not_null()
	assert_float(m.drift).is_greater(0.5)
	assert_int(m.big_flakes).is_between(3, 5)  # 큰 것 몇, 잔 것 많이 (메인 12-25)
	assert_int(m.flakes).is_greater(m.big_flakes * 5)
	assert_float(m.cover).is_less((load("res://data/vfx/flow/oshiwake_blade.tres") as BladeCutData).cover)  # 39 크기: 띠를 채우되 같은 꼴의 쇠빛 획보다는 성기다 (눈발이 보이게)
	assert_float(m.life()).is_greater_equal(m.draw + m.hold + m.drift_time)
	for f: String in [CUT, "res://data/vfx/flow/galdahap_cut.tres", "res://data/vfx/flow/limanju_blade.tres"]:
		assert_float((load(f) as BladeCutData).drift).is_equal(0.0)


## 창의 긴 후리기: 양 끝은 판정 끝 그대로, 가운데만 곧게 펴진다 (판정 밖으로 안 나감).
func test_straight_cone_keeps_its_ends() -> void:
	var d := load("res://data/vfx/flow/mid_spear.tres") as BladeCutData
	assert_float(d.straight).is_greater(0.5)
	var fx: BladeCutFx = auto_free(BladeCutFx.new())
	fx.data = d
	fx._w = 240.0
	fx._half = deg_to_rad(55.0)
	assert_float(fx.at(0.0, 0.0).length()).is_equal_approx(240.0, 0.5)
	assert_float(fx.at(1.0, 0.0).length()).is_equal_approx(240.0, 0.5)
	assert_float(fx.at(0.5, 0.0).x).is_between(240.0 * cos(deg_to_rad(55.0)), 200.0)


## 모용희 내려찍기 (칼 휘두르기 둘째·갈고리 뒤): 눈 터짐. 첫째 가로 타는 벤 자국이 먼저 잡아가 겹치지 않는다.
func test_murong_chops_burst_snow() -> void:
	var chop := load("res://data/vfx/hit/murongxi_chop.tres")
	var e := load("res://data/enemies/yodong_murongxi.tres") as EnemyData
	var chops: Array[EnemyAttackData] = []  # 칼 휘두르기 둘째 · 멀리 서 있기 벌 갈고리의 끝 · 뽑힌 갈고리의 끝 · 뽑힌 내려찍기
	for p: EnemyAttackData in e.patterns:
		if p.move_name == "칼 휘두르기":
			chops.append(p.follow_up)
	for tr: EnemyTraitData in e.traits:
		if tr.habit_far_attack:
			chops.append(tr.habit_far_attack.follow_up)
	var drawn: Resource = load("res://data/enemies/draw/murongxi_four_pool.tres")
	for list: Variant in drawn.get_property_list().map(func(q: Dictionary) -> Variant: return drawn.get(q["name"])):
		if list is Array:
			for x: Variant in list:
				if x is EnemyAttackData and (x as EnemyAttackData).kind == EnemyAttackData.Kind.PULL:
					chops.append((x as EnemyAttackData).follow_up)
				elif x is EnemyAttackData and (x as EnemyAttackData).resource_name == "draw_chop":
					chops.append(x)
	assert_int(chops.size()).is_equal(4)
	for c in chops:
		assert_object(BossHitFx.found(e.attack_fx, BossElementFx.move_id(c))).is_same(chop)
	var spin: EnemyAttackData = e.patterns.filter(func(x: EnemyAttackData) -> bool: return x.move_name == "칼 휘두르기")[0]
	assert_object(e.attack_fx.element_set().cut_for(BossElementFx.move_id(spin), spin)).is_not_null()


## 모용희 방패 성벽: 방패는 비껴 서지만 눈은 맞는 원에서 터진다. 솟는 막은 물·먹의 것이라 눈에는 안 쓴다 (메인 12-25).
func test_murong_wall_bursts_on_the_hit_circle() -> void:
	var fx := load("res://data/vfx/enemy/murongxi_fx.tres") as EnemyFxSet
	var wall := BossHitFx.found(fx, "방패 성벽") as BossHitData
	assert_object(wall).is_not_null()
	assert_int(wall.at).is_equal(1)
	for n: String in ["방패 성벽", "방패 성벽+세우기", "칼 휘두르기"]:
		assert_bool((BossHitFx.found(fx, n) as BossHitData).crown).override_failure_message(n).is_false()
