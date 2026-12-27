extends GdUnitTestSuite
## 북방 정예·중장 찌르기·돌진 끝 터짐 (33): 몸은 맞는 폭, 밖으로는 금세 사라지는 조각과 금, 찌르기는 찌른 쪽으로 길쭉.

const NORTH := ["galohan_earth", "galdahap_snow_troop", "murongxi_blizzard_troop", "limanju_ice_troop"]


func after_test() -> void:
	EnemyFxSet.stage_now = null


func _tip(kind: int) -> SkillVfxData:
	var fx := load("res://data/vfx/enemy/north_fx.tres") as EnemyFxSet
	var d := EnemyAttackData.new()
	d.kind = kind
	d.width = 60.0
	return BorrowedMoveLook.snug(fx, d, EnemyFxSet.Slot.IMPACT, EnemyAttackFx.pick(d, fx, EnemyFxSet.Slot.IMPACT), {"strip": false, "fit": 0.0})


func test_only_thrusts_stretch_along_the_aim() -> void:
	for f: String in NORTH:
		EnemyFxSet.stage_now = load("res://data/vfx/element/%s.tres" % f)
		assert_float(_tip(EnemyAttackData.Kind.THRUST).decal_long).override_failure_message(f).is_equal_approx(1.55, 0.001)
		assert_float(_tip(EnemyAttackData.Kind.CHARGE).decal_long).is_equal(1.0)
	EnemyFxSet.stage_now = load("res://data/vfx/element/soda_powder.tres")
	assert_float(_tip(EnemyAttackData.Kind.THRUST).decal_long).is_equal(1.0)


## 길쭉함은 겨눈 쪽으로만: 그 쪽 점은 1.4배, 옆 점은 그대로. 1이면 자리만 옮긴다.
func test_long_decal_keeps_its_width() -> void:
	var v := SkillVfxData.new()
	v.decal_long = 1.4
	for deg in [0, 37, 90, 200]:
		var aim := Vector2.from_angle(deg_to_rad(deg))
		var m := VfxLongDecal.place({"data": v, "pos": Vector2(10, 20), "aim": aim.angle()})
		assert_vector(m * (aim * 50.0)).is_equal_approx(Vector2(10, 20) + aim * 70.0, Vector2.ONE * 0.01)
		assert_vector(m * (aim.orthogonal() * 50.0)).is_equal_approx(Vector2(10, 20) + aim.orthogonal() * 50.0, Vector2.ONE * 0.01)
	assert_that(VfxLongDecal.place({"data": SkillVfxData.new(), "pos": Vector2(3, 4)})).is_equal(Transform2D(0.0, Vector2(3, 4)))


## 맞는 폭 밖으로 나가는 것은 모두 0.2초 안에 사라진다. 오래 남는 것은 폭 안에만.
func test_what_flies_past_the_hit_is_gone_at_once() -> void:
	for f: String in NORTH:
		var el := load("res://data/vfx/element/%s.tres" % f) as BossElementSet
		assert_array(el.tip_hits).override_failure_message(f).is_not_empty()
		assert_int(el.tip_hit_k.size()).is_equal(el.tip_hits.size())
		for i in el.tip_hits.size():
			var h := el.tip_hits[i]
			assert_object(h.palette).is_not_null()
			if el.tip_hit_k[i] > 1.0:
				assert_float(maxf(maxf(h.life, h.chip_life), h.crack_life)).override_failure_message(h.resource_path).is_less_equal(0.2)
				assert_float(h.fly + h.trail if h.jets else 0.0).is_less_equal(0.2)  # 가는 줄기도 그 안에
				assert_bool(h.crown or h.shade or h.dust > 0).is_false()


## 조각은 네모가 아니라 뾰족한 파편, 테는 얇게 (메인 12-28). 다른 기술의 조각은 전과 같은 그물·층.
func test_pieces_are_thin_edged_shards_only_here() -> void:
	for f: String in ["earth", "snow", "blizzard", "ice", "earth_clods"]:
		assert_bool((load("res://data/vfx/hit/tip_%s.tres" % f) as BossHitData).chip_shard).override_failure_message(f).is_true()
	assert_object(BossHitMesh.shards()).is_not_same(BossHitMesh.chips())
	assert_object(BossHitMesh.shards()).is_same(BossHitMesh.shards())
	var plain := BossHitData.new()
	assert_bool(plain.chip_shard).is_false()
	assert_int(plain.z).is_equal(0)
	assert_float(plain.chip_edge.a).is_equal(0.0)
	assert_float(plain.chip_life).is_equal(1.0)


## 앞으로 늘어나는 것은 첫 그림뿐, 뒤에 남는 잔향·바닥 먹은 맞는 폭 그대로.
func test_only_the_first_picture_stretches() -> void:
	for f: String in NORTH:
		EnemyFxSet.stage_now = load("res://data/vfx/element/%s.tres" % f)
		var v := _tip(EnemyAttackData.Kind.THRUST)
		for l in (v.stack.layers if v.stack else [] as Array[SkillVfxData]):
			if l:
				assert_float(l.decal_long).override_failure_message(f).is_equal(1.0)
