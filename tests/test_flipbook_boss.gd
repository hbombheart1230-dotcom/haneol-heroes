extends GdUnitTestSuite
## 대장 기술 여러 장 효과 (12-17 와키 칼바람 쓸기): EnemyFxSet.flip_swap(스위치 '여러 장 효과' 새로만) · 흐름 섞기(방법 3).

const WAKI_FX := "res://data/vfx/enemy/waki_fx.tres"
const GALE := "res://data/vfx/flipbook/waki_gale.tres"


func _with_switch(on: bool) -> FlipbookSwitch:
	var keep := FlipbookSwitch._d
	FlipbookSwitch._d = FlipbookSwitch.new()
	FlipbookSwitch._d.on = on
	return keep


func _gale_ring(fx: EnemyFxSet) -> SkillVfxData:
	return fx.strike[EnemyAttackData.Kind.SHOCKWAVE]


func test_waki_gale_swaps_only_when_new() -> void:
	var fx := load(WAKI_FX) as EnemyFxSet
	var ring := _gale_ring(fx)
	var keep := _with_switch(true)
	var v := fx.flipped(ring)
	assert_object(v).is_not_same(ring)
	assert_object(v.flip_cue).is_not_null()
	assert_object(v.decal).is_null()  # 한 장 돌리던 고리 대신 칸 넘기는 그림 (같은 자리에 둘이 겹치지 않게)
	assert_object(v.flip_cue.flipbook.atlas).is_not_null()
	FlipbookSwitch._d.on = false
	assert_object(fx.flipped(ring)).is_same(ring)  # 지금: 예전 그림 그대로
	FlipbookSwitch._d = keep


func test_flipped_leaves_other_art() -> void:
	var fx := load(WAKI_FX) as EnemyFxSet
	var keep := _with_switch(true)
	var slash := fx.strike[EnemyAttackData.Kind.CONE]
	assert_object(fx.flipped(slash)).is_same(slash)
	assert_object(fx.flipped(null)).is_null()
	assert_object(EnemyFxSet.new().flipped(slash)).is_same(slash)  # 바꿔 끼울 것이 없는 벌
	FlipbookSwitch._d = keep


func test_pick_returns_flip_copy_for_shockwave() -> void:
	var fx := load(WAKI_FX) as EnemyFxSet
	var keep := _with_switch(true)
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SHOCKWAVE
	assert_object(EnemyAttackFx.pick(d, fx, EnemyFxSet.Slot.STRIKE).flip_cue).is_not_null()
	FlipbookSwitch._d.on = false
	assert_object(EnemyAttackFx.pick(d, fx, EnemyFxSet.Slot.STRIKE).flip_cue).is_null()
	FlipbookSwitch._d = keep


func test_gale_data_has_flow_and_sits_under_bodies() -> void:
	var g := load(GALE) as FlipbookData
	assert_int(g.count()).is_equal(6)
	assert_object(g.flow).is_not_null()
	assert_float(g.flow_scale).is_greater(0.0)
	assert_int(g.z_index).is_less(0)  # 바닥 쪽: 고리 안 영웅·대장 몸을 덮지 않게
	assert_bool(g.rotate_with_dir).is_false()


func test_flow_turns_on_shader_and_blends_inside_frame() -> void:
	var d := FlipbookData.new()
	d.atlas = ImageTexture.create_from_image(Image.create(60, 40, false, Image.FORMAT_RGBA8))
	d.hframes = 3
	d.vframes = 2
	d.fps = 10.0
	d.flow = d.atlas
	d.flow_scale = 0.1
	var root := Node2D.new()
	add_child(root)
	var fx := FlipbookFx.spawn(d, root, Vector2.ZERO)
	var m := fx.material as ShaderMaterial
	assert_object(m).is_not_null()
	assert_bool(m.get_shader_parameter("use_flow")).is_true()
	fx._process(0.05)  # 0번 칸 절반
	assert_float(float(m.get_shader_parameter("blend"))).is_equal_approx(0.5, 0.01)
	var r := d.cell_uv(1)
	assert_vector(m.get_shader_parameter("next_cell")).is_equal(Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
	fx._process(0.5)  # 마지막 칸: 섞지 않음
	assert_float(float(m.get_shader_parameter("blend"))).is_equal(0.0)
	root.free()


func test_no_flow_keeps_plain_path() -> void:
	var d := FlipbookData.new()
	d.atlas = ImageTexture.create_from_image(Image.create(60, 40, false, Image.FORMAT_RGBA8))
	var fx := FlipbookFx.new()
	fx.setup(d, Vector2.RIGHT, 0.0)
	assert_object(fx.material).is_null()  # 흐름·붓 없으면 재질 없음 (그리기 묶음 유지)
	fx.free()


func test_gale_cue_adds_hit_edge_rim() -> void:
	var c := load("res://data/vfx/flipbook/waki_gale_cue.tres") as FlipbookCue
	assert_int(c.also.size()).is_equal(1)  # 판정 끝 먹 테 (Codex·Gemini 12-18)
	var rim := c.also[0]
	assert_float(rim.delay).is_greater(0.0)  # 소용돌이 정점 칸에 맞춰 조금 뒤
	assert_int(rim.flipbook.count()).is_equal(1)
	assert_int(rim.flipbook.z_index).is_less(0)
	assert_float(rim.fit_k).is_less(c.fit_k)  # 테 = 판정 지름, 소용돌이는 그보다 조금 큼
