extends GdUnitTestSuite
## 시험 안 다(붓 물보라 넘김 그림)·라(먹 입자·일렁임) (12-16): 기본 끔, 넘김 그림은 칸을 다 넘기면 사라지고, 색은 쪽빛 먹.


func test_off_by_default() -> void:
	var d := load(ImpactExtras.PATH) as ImpactExtrasData
	assert_bool(d.flip_on or d.part_on or d.shock_on).is_false()


func test_flipbook_plays_every_frame_once_then_frees() -> void:
	var d := load(ImpactExtras.PATH) as ImpactExtrasData
	assert_int(d.flip_cols * d.flip_rows).is_between(8, 16)
	assert_int(d.flip_sheet.get_width() % d.flip_cols).is_equal(0)
	var f := FlipbookFx.make(d)
	add_child(f)
	f._process(0.0)
	assert_int(f.frame()).is_equal(0)
	f._process((f.frame_count() - 0.5) / d.flip_fps)
	assert_int(f.frame()).is_equal(f.frame_count() - 1)
	assert_bool(f.is_queued_for_deletion()).is_false()
	f._process(1.0 / d.flip_fps)
	assert_bool(f.is_queued_for_deletion()).is_true()


func test_shock_is_short_and_particles_one_shot() -> void:
	var d := load(ImpactExtras.PATH) as ImpactExtrasData
	assert_float(d.shock_time).is_less_equal(0.15)
	var p: InkBurstParticles = auto_free(InkBurstParticles.make(d, false, Vector2.RIGHT))
	assert_bool(p.one_shot).is_true()
	assert_int(p.amount).is_equal(d.hit_amount)


func test_colours_are_ink_indigo_not_red_or_gold() -> void:
	var d := load(ImpactExtras.PATH) as ImpactExtrasData
	for c: Color in [d.flip_color, d.part_color]:
		assert_bool(c.b >= c.r and c.b >= c.g * 0.9).is_true()
