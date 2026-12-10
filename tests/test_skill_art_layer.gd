extends GdUnitTestSuite
## 기술 그림은 적·영웅 아래 층 (SkillArtLayer, 시험판 12 "스킬 효과 때문에 적이 안 보여"):
## 그림·입자·그림 탄·웅덩이는 절대 z 0에서 FxLayer 자리(적보다 앞 순서)에, 판정 고리·베인 자국 층은 FxLayer z 그대로.

const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")


func after_test() -> void:
	Feedback.instance = null


## main과 같은 순서: 무대 → FxLayer(z 5) → 적 자리.
func _world(under: bool) -> Dictionary:
	var world: Node2D = auto_free(Node2D.new())
	add_child(world)
	world.add_child(Node2D.new())  # 무대 자리
	var f: Feedback = Feedback.new()
	f.feel = CombatFeelData.new()
	f.feel.skill_art_under = under
	f.camera = Camera2D.new()
	world.add_child(f.camera)
	f.fx = FxLayer.new()
	f.fx.z_index = 5
	world.add_child(f.fx)
	var enemies := Node2D.new()
	world.add_child(enemies)
	f.sfx_enabled = false
	world.add_child(f)
	return {"world": world, "f": f, "enemies": enemies}


func test_art_layers_drop_below_units_and_ink_stays_on_top() -> void:
	var f: Feedback = _world(true)["f"]
	for n: CanvasItem in [f.decals, f.skill_vfx]:
		assert_bool(n.z_as_relative).is_false()
		assert_int(n.z_index).is_equal(0)
	var ink := f.decals.pieces.ink_node()
	assert_bool(ink.z_as_relative).is_false()
	assert_int(ink.z_index).is_equal(5)


func test_off_keeps_old_layers() -> void:
	var f: Feedback = _world(false)["f"]
	assert_bool(f.decals.z_as_relative).is_true()
	assert_int(f.decals.z_index).is_equal(0)  # FxLayer(5) 위 그대로


func test_art_projectile_moves_before_enemies_plain_one_stays() -> void:
	var w := _world(true)
	var world: Node2D = w["world"]
	var f: Feedback = w["f"]
	var art: Projectile = PROJECTILE_SCENE.instantiate()
	art.art = PlaceholderTexture2D.new()
	world.add_child(art)
	SkillArtLayer.place(art, f.fx)
	assert_int(art.get_index()).is_equal(f.fx.get_index() + 1)
	assert_int(art.get_index()).is_less((w["enemies"] as Node).get_index())
	assert_bool(art.z_as_relative).is_false()
	assert_int(art.z_index).is_equal(0)
	var plain: Projectile = PROJECTILE_SCENE.instantiate()
	world.add_child(plain)
	var at := plain.get_index()
	SkillArtLayer.place(plain, f.fx)
	assert_int(plain.get_index()).is_equal(at)
	assert_bool(plain.z_as_relative).is_true()



## 해일검기 칼선 (사용자 12-08 S20): 칼선이 물결 위에 보이게 물결 탄은 FxLayer(그림 띠·칼선이 그려지는 VfxDecals) 앞 순서에, 같은 z.
func test_art_below_strips_goes_before_fx_layer() -> void:
	var w := _world(true)
	var world: Node2D = w["world"]
	var f: Feedback = w["f"]
	var art: Projectile = PROJECTILE_SCENE.instantiate()
	art.art = PlaceholderTexture2D.new()
	art.art_below_strips = true
	world.add_child(art)
	SkillArtLayer.place(art, f.fx)
	assert_int(art.get_index()).is_equal(f.fx.get_index() - 1)
	assert_bool(art.z_as_relative).is_false()
	assert_int(art.z_index).is_equal(f.decals.z_index)
	SkillArtLayer.place(art, f.fx)  # 이미 앞이면 그대로 (검토 12-08: FxLayer 뒤로 넘어가지 않게)
	assert_int(art.get_index()).is_less(f.fx.get_index())

func test_damage_zone_moves_under() -> void:
	var w := _world(true)
	var world: Node2D = w["world"]
	var z := DamageZone.new()
	world.add_child(z)
	SkillArtLayer.place(z, (w["f"] as Feedback).fx)
	assert_int(z.get_index()).is_less((w["enemies"] as Node).get_index())


## 기술이 여럿을 한꺼번에 맞힐 때 충격 그림이 적 떼를 덮지 않게: 붐빔 기준이 작고 간단한 심은 작게 (빛 번짐 없음).
func test_shipped_hit_impacts_simplify_early_in_crowds() -> void:
	var d := load("res://data/feel/hit_impact.tres") as HitImpactData
	assert_int(d.crowd_full).is_less_equal(3)
	assert_float(d.crowd_scale).is_less(1.0)


## 기술·내닫기 입자와 기술 빛 번짐은 코드 도형(부드러운 점·별·꽃잎·불똥·덩어리) 대신 붓 그림 (VfxBrushParts).
func test_skill_particles_and_glow_use_brush_art() -> void:
	for shape in [SkillVfxData.Shape.DOT, SkillVfxData.Shape.SPLAT, SkillVfxData.Shape.SHARD, SkillVfxData.Shape.PETAL,
			SkillVfxData.Shape.STAR]:
		var t := VfxTextures.brush(shape)
		assert_object(t).is_not_null()
		assert_str(t.resource_path).override_failure_message("shape %d" % shape).starts_with("res://assets/vfx/")
	assert_str(VfxTextures.brush_glow().resource_path).starts_with("res://assets/vfx/")
	assert_object(VfxTextures.brush(SkillVfxData.Shape.GLYPH)).is_same(VfxTextures.get_texture(SkillVfxData.Shape.GLYPH))


## 붓 그림 표는 전투 전 미리 읽기에 들어간다 (첫 입자에서 load 끊김 없게).
func test_brush_parts_are_warmed_up() -> void:
	assert_bool(FxWarmup.lazy_paths().has(VfxTextures.BRUSH_PATH)).is_true()
