extends GdUnitTestSuite
## 길을 따라 나는 효과 (RoadFx, 30): 이만주 먼 돌진의 얼음 금 · 모용희 갈고리의 줄과 눈바람.

const CRACK := "res://data/vfx/road/limanju_crack.tres"
const PULL := "res://data/vfx/road/murongxi_pull.tres"


func _far(id: String) -> Array:
	var e := load("res://data/enemies/%s.tres" % id) as EnemyData
	for t: EnemyTraitData in e.traits:
		if t.habit_far_attack:
			return [e.attack_fx, t.habit_far_attack]
	return []


func test_far_attacks_use_their_road() -> void:
	for c: Array in [["four_garrisons_chief", CRACK, EnemyAttackData.Kind.CHARGE], ["yodong_murongxi", PULL, EnemyAttackData.Kind.PULL]]:
		var got := _far(c[0])
		assert_int((got[1] as EnemyAttackData).kind).is_equal(c[2])
		assert_object(RoadFx.of(got[0], got[1])).is_same(load(c[1]))
		assert_bool(EnemyBladeTrail.has_art(got[1], got[0])).is_true()  # 획은 하나


## 원소를 빌려 쓰는 정예·중장은 예전대로, 다른 종류의 공격에도 안 걸린다.
func test_road_only_for_its_owner_and_kind() -> void:
	var got := _far("four_garrisons_chief")
	var borrow := EnemyFxSet.new()
	assert_object(RoadFx.of(borrow, got[1])).is_null()
	var cut := (got[1] as EnemyAttackData).duplicate() as EnemyAttackData
	cut.kind = EnemyAttackData.Kind.THRUST
	assert_object(RoadFx.of(got[0], cut)).is_null()


func test_side_bands_speak_the_same_ice() -> void:
	assert_object((load("res://data/vfx/enemy/limanju_fx.tres") as EnemyFxSet).band_piece.road).is_same(load(CRACK))


## 조각은 맞는 띠 안에 서고, 수가 넘치지 않고, 앞에서 뒤로 차례다.
func test_shards_stand_inside_the_band() -> void:
	for size: Vector2 in [Vector2(620, 110), Vector2(1600, 320)]:
		var n: RoadFx = auto_free(RoadFx.make(load(CRACK), size.x, size.y, 0.0))
		var list := n.shards()
		assert_int(list.size()).is_between(8, RoadFx.SHARD_MAX)
		var last := -100.0
		for s in list:
			var at: Vector2 = s["at"]
			assert_float(absf(at.y)).is_less_equal(size.y * 0.5)
			assert_float(at.x).is_between(0.0, size.x)
			assert_float(at.x).is_greater(last - size.x / list.size())
			last = at.x


func test_leaves_by_itself_and_keeps_global_random() -> void:
	seed(5)
	var want := randi()
	seed(5)
	for p: String in [CRACK, PULL]:
		var n := RoadFx.make(load(p), 480.0, 90.0, 1.2, Vector2(300, 200), true)
		add_child(n)
		n._draw()
		n._process(0.1)
		assert_bool(n.is_queued_for_deletion()).is_false()
		n._process(n.data.life)
		assert_bool(n.is_queued_for_deletion()).is_true()
	assert_int(randi()).is_equal(want)


func test_warmed_before_the_fight() -> void:
	for c: Array in [["limanju", CRACK], ["murongxi", PULL]]:
		var found := FxWarmup.collect([load("res://data/vfx/enemy/%s_fx.tres" % c[0])])
		assert_bool((found["flow"] as Array).has((load(c[1]) as RoadFxData).shader())).is_true()
