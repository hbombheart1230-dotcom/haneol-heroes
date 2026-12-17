extends GdUnitTestSuite
## 여러 장 효과 (FlipbookData · FlipbookFx · FlipbookCue · 스위치, 12-17): 칸 시각·머묾·반복·칸 UV·타격 칸 신호·놓기.

const HAERYONG := "res://data/vfx/flipbook/haeryong_apex.tres"
const HAERYONG_CUE := "res://data/vfx/flipbook/haeryong_cue.tres"
const SWITCH := "res://data/vfx/flipbook/flipbook_switch.tres"


func _fb(n := 6, fps := 10.0) -> FlipbookData:
	var d := FlipbookData.new()
	var img := Image.create(60, 40, false, Image.FORMAT_RGBA8)
	d.atlas = ImageTexture.create_from_image(img)
	d.hframes = 3
	d.vframes = 2
	d.frames = n
	d.fps = fps
	return d


func test_frame_at_steps_and_ends() -> void:
	var d := _fb()
	assert_int(d.frame_at(0.0)).is_equal(0)
	assert_int(d.frame_at(0.15)).is_equal(1)
	assert_int(d.frame_at(0.59)).is_equal(5)
	assert_int(d.frame_at(0.61)).is_equal(-1)
	assert_float(d.length()).is_equal_approx(0.6, 0.0001)


func test_holds_lengthen_peak() -> void:
	var d := _fb()
	d.holds = PackedFloat32Array([1, 1, 1, 3])
	assert_float(d.length()).is_equal_approx(0.8, 0.0001)
	assert_float(d.frame_start(3)).is_equal_approx(0.3, 0.0001)
	assert_int(d.frame_at(0.55)).is_equal(3)
	assert_int(d.frame_at(0.65)).is_equal(4)


func test_loop_wraps() -> void:
	var d := _fb(4)
	d.loop = true
	assert_int(d.frame_at(0.45)).is_equal(0)
	assert_int(d.frame_at(0.75)).is_equal(3)


func test_count_caps_to_grid() -> void:
	assert_int(_fb(0).count()).is_equal(6)
	assert_int(_fb(9).count()).is_equal(6)
	assert_int(_fb(5).count()).is_equal(5)


func test_cell_uv() -> void:
	var r := _fb().cell_uv(4)
	assert_float(r.position.x).is_equal_approx(1.0 / 3.0, 0.0001)
	assert_float(r.position.y).is_equal_approx(0.5, 0.0001)
	assert_float(r.size.x).is_equal_approx(1.0 / 3.0, 0.0001)


func test_hit_frame_emits_once_and_frees_at_end() -> void:
	var d := _fb()
	d.hit_frames = PackedInt32Array([3])
	var root := Node2D.new()
	add_child(root)
	var fx := FlipbookFx.spawn(d, root, Vector2(10, 20), Vector2.LEFT, 0.0)
	assert_object(fx).is_not_null()
	var hits := [0]
	fx.hit.connect(func(_f: int) -> void: hits[0] += 1)
	fx._process(0.35)  # 0 → 3 넘어감: 타격 칸 한 번
	assert_int(fx.frame).is_equal(3)
	fx._process(0.1)
	assert_int(hits[0]).is_equal(1)
	fx._process(0.3)
	assert_bool(fx.is_queued_for_deletion()).is_true()
	root.free()


func test_setup_pivot_scale_and_left_flip() -> void:
	var d := _fb()
	d.pivot = Vector2(0.1, 0.5)
	d.size_px = 100.0
	var fx := FlipbookFx.new()
	fx.setup(d, Vector2.LEFT, 0.0)
	assert_vector(fx.offset).is_equal(Vector2(-2.0, -10.0))  # 칸 20x20
	assert_float(fx.scale.x).is_equal_approx(5.0, 0.0001)
	assert_float(fx.scale.y).is_equal_approx(-5.0, 0.0001)  # 왼쪽을 보면 위아래 뒤집기
	fx.free()


func test_shader_only_when_brush_used() -> void:
	var d := _fb()
	var a := FlipbookFx.new()
	a.setup(d, Vector2.RIGHT, 0.0)
	assert_object(a.material).is_null()
	d.erode_from = 0.5
	var b := FlipbookFx.new()
	b.setup(d, Vector2.RIGHT, 0.0)
	assert_object(b.material).is_not_null()
	a.free()
	b.free()


func test_data_files_load() -> void:
	var d := load(HAERYONG) as FlipbookData
	assert_object(d).is_not_null()
	assert_object(d.atlas).is_not_null()
	assert_int(d.count()).is_equal(6)
	assert_bool(d.hit_frames.size() > 0).is_true()
	var c := load(HAERYONG_CUE) as FlipbookCue
	assert_object(c.flipbook).is_same(d)
	assert_object(load(SWITCH) as FlipbookSwitch).is_not_null()


func test_haeryong_wears_cue() -> void:
	var hero := load("res://data/heroes/yi_sun_sin.tres") as HeroData
	var s := hero.kit.tap as HaeryongSkill
	assert_object(s).is_not_null()
	assert_object(s.flip_cue).is_not_null()


func test_toggle_listed() -> void:
	var ids := []
	for it in TestToggles.items():
		ids.append(String(it.get("id", "")))
	assert_bool(ids.has("fx_flipbook")).is_true()


func test_cue_on_from_first_stage() -> void:
	assert_int(FlipbookCue.new().from_stage).is_equal(0)  # 성장 단계는 0부터 (해룡참 처음 단계에도 나온다)
	assert_int((load(HAERYONG_CUE) as FlipbookCue).from_stage).is_equal(0)


func test_cue_off_when_switch_now() -> void:
	var c := load(HAERYONG_CUE) as FlipbookCue
	var keep := FlipbookSwitch._d
	FlipbookSwitch._d = FlipbookSwitch.new()
	assert_bool(FlipbookFx.cue_on(c, 0)).is_true()
	FlipbookSwitch._d.on = false
	assert_bool(FlipbookFx.cue_on(c, 0)).is_false()  # 지금: 예전 휘감는 용 그대로
	assert_bool(FlipbookFx.cue_on(null, 4)).is_false()
	FlipbookSwitch._d = keep


func test_first_offsets_cells() -> void:
	var d := _fb()
	d.first = 5
	d.frames = 1
	assert_int(d.count()).is_equal(1)
	assert_int(d.cell(0)).is_equal(5)
	d.frames = 0
	d.first = 4
	assert_int(d.count()).is_equal(2)
	var fx := FlipbookFx.new()
	fx.setup(d, Vector2.RIGHT, 0.0)
	assert_int(fx.frame).is_equal(4)
	fx.free()


func test_kurushima_bite_two_layers() -> void:
	var c := load("res://data/vfx/flipbook/kur_bite_cue.tres") as FlipbookCue
	assert_int(c.also.size()).is_equal(1)  # 그리기 2 상한 (boss-press 사슬 2장 + 플립북 1~2, 12-17)
	var zs := [c.flipbook.z_index]
	for m in c.also:
		zs.append(m.flipbook.z_index)
	zs.sort()
	assert_array(zs).is_equal([0, 2])  # 먼지→바닥 갈라짐 · 튀는 조각 (깊이)


func test_kurushima_snap_one_draw_on_chain_dir() -> void:
	var c := load("res://data/vfx/flipbook/kur_snap_cue.tres") as FlipbookCue
	assert_object(c.flipbook.atlas).is_not_null()
	assert_int(c.also.size()).is_equal(0)  # 끊김은 그리기 1
	assert_int(c.from_stage).is_equal(0)
	assert_bool(c.flipbook.rotate_with_dir).is_true()  # 사슬 방향으로 갈라짐
	assert_array(Array(c.flipbook.hit_frames)).is_equal([1])


func test_overshoot_curve() -> void:
	var d := _fb()
	assert_float(d.pop_k(0.05)).is_equal(1.0)  # 끔
	d.overshoot = 0.2
	d.pop_time = 0.1
	assert_float(d.pop_k(0.0)).is_equal_approx(0.85, 0.001)
	assert_float(d.pop_k(0.05)).is_equal_approx(1.2, 0.001)  # 꼭대기에서 넘침
	assert_float(d.pop_k(0.2)).is_equal(1.0)


func test_glow_pulses_at_hit_frame() -> void:
	var d := _fb()
	d.hit_frames = PackedInt32Array([2])
	d.glow = 0.8
	d.glow_time = 0.2
	assert_float(d.glow_at(0.1)).is_equal(0.0)  # 타격 칸 전
	assert_float(d.glow_at(0.2)).is_equal_approx(0.8, 0.001)
	assert_float(d.glow_at(0.3)).is_equal_approx(0.4, 0.001)
	assert_float(d.glow_at(0.5)).is_equal(0.0)


func test_layers_turn_shader_on() -> void:
	var d := _fb()
	assert_bool(d.wants_shader()).is_false()
	d.boil_px = 1.5
	assert_bool(d.wants_shader()).is_true()
	var fx := FlipbookFx.new()
	fx.setup(d, Vector2.RIGHT, 0.0)
	assert_float(float((fx.material as ShaderMaterial).get_shader_parameter("boil_px"))).is_equal(1.5)
	fx.free()
	d.plain = true
	assert_bool(d.wants_shader()).is_false()


## 통합 조건 (12-18, stage-flourish가 test_tap_shapes 해룡을 '지금'으로 고정): 새로(기본)에서 실제 tap.cast →
## 용 머리 길이 그려지고, 정점 터짐 여러 장 하나가 용 머리 길 끝(head.point(1.0))에 선다.
func test_haeryong_new_burst_at_head_end() -> void:
	GameTime.reset()
	FlipbookSwitch._d = load(SWITCH) as FlipbookSwitch
	FlipbookSwitch._d.on = true
	var fb := Feedback.new()
	fb.decals = VfxDecals.new()
	add_child(fb.decals)
	var old_fb := Feedback.instance
	Feedback.instance = fb
	var player := Player.new()
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = load("res://data/heroes/yi_sun_sin.tres") as HeroData
	add_child(player)
	player.global_position = Vector2(400, 300)
	player.facing = Vector2.RIGHT
	var e: Enemy = (load("res://scenes/enemy.tscn") as PackedScene).instantiate()
	e.data = load("res://data/enemies/heavy.tres")
	add_child(e)
	e.set_physics_process(false)
	e.global_position = player.global_position + Vector2(0, 120)
	var ctx := SkillContext.new()
	ctx.player = player
	ctx.world = self
	ctx.projectile_scene = load("res://scenes/projectile.tscn")
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return [e]
	var s := (player.hero.kit.tap as HaeryongSkill).duplicate() as HaeryongSkill
	assert_object(s.flip_cue).is_not_null()
	s.flip_cue = s.flip_cue.duplicate() as FlipbookCue
	s.flip_cue.delay = 0.0  # 타이머 없이 바로 (시각 0.25s는 데이터, 여기선 자리만 본다)
	s.cast(ctx, 0.0)
	var dr: Array = get_children().filter(func(c: Node) -> bool: return c is InkDragonFx)
	assert_int(dr.size()).is_greater_equal(1)  # 용은 그대로 (새로에서도, 12-17 역할 나눔)
	var head_end := Vector2(400, 300) + (dr[0] as InkDragonFx).point(1.0)
	var fx: Array = get_children().filter(func(c: Node) -> bool: return c is FlipbookFx)
	assert_int(fx.size()).is_equal(1)  # 정점 터짐 하나 (그리기 1)
	assert_vector((fx[0] as FlipbookFx).global_position).is_equal_approx(head_end, Vector2(1, 1))
	Feedback.instance = old_fb
	for c in get_children():
		if c == player or c == e or c == fb.decals or c is FlipbookFx or c is InkDragonFx or c is FanWaveFx or c is DamageZone:
			remove_child(c)
			c.free()
	fb.free()
	GameTime.reset()
