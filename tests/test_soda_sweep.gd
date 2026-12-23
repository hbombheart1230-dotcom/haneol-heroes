extends GdUnitTestSuite
## 소다 (12-23): 해적칼 쓸기 = 획 하나 (초승달 그림·긁힌 자국 없음), 불길 바닥 = 누운 불 획 (갈색 원·고리 없음). 판정·피해·시간은 그대로.


func _set() -> EnemyFxSet:
	return load("res://data/vfx/enemy/tsushima_fx.tres") as EnemyFxSet


func test_sweep_is_one_stroke_and_no_picture() -> void:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.CONE
	d.radius = 310.0
	assert_object(EnemyAttackFx.pick(d, _set(), EnemyFxSet.Slot.STRIKE)).is_null()
	var c := _set().element.cone
	for t in 5:
		assert_int(c.strokes(t)).is_equal(1)
		assert_int(c.dust(t)).is_equal(0)
	assert_float(c.hold).is_greater_equal(0.3)
	assert_float(c.dry).is_greater_equal(0.4)
	assert_float(c.body_color.a).is_equal(1.0)
	assert_bool(_set().element.mark_cone).is_false()


## 획 바깥 끝 = 판정 끝 (다 굵어져도 안 넘는다).
func test_sweep_ends_at_the_hit_edge() -> void:
	var parent := auto_free(Node2D.new()) as Node2D
	add_child(parent)
	var out := ElementStrokeFx.cone(parent, _set().element.cone, Vector2.ZERO, Vector2.DOWN, 310.0, 140.0, 1.0, 3, 2.0)
	assert_int(out.size()).is_equal(1)
	var fx := out[0]
	var t := 0.0
	while t < fx.data.life():
		fx._t = t
		assert_float(fx.point(0.5).length() + fx.width * fx.swell() * 0.5).is_less_equal(310.5)
		t += 0.03


func test_floor_is_flame_strokes() -> void:
	var d := load("res://data/enemies/patch/soda_burning_deck.tres") as GroundPatchData
	assert_float(d.radius).is_equal(105.0)
	assert_float(d.hurt_frac).is_equal(0.015)
	assert_float(d.duration).is_equal(5.0)
	for r in GroundPatch.rows(d.radius, d.flame_rows):
		for p: Vector2 in [r["a"], (r["a"] as Vector2) + (r["aim"] as Vector2) * float(r["len"])]:
			assert_float(p.length()).is_equal_approx(d.radius, 0.1)
	for f in DirAccess.get_files_at("res://data/enemies/patch"):
		var o := load("res://data/enemies/patch/" + f.trim_suffix(".remap")) as GroundPatchData
		if o and o != d:
			assert_object(o.flame_piece).override_failure_message(f).is_null()
