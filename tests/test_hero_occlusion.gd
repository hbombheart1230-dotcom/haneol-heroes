extends GdUnitTestSuite
## 영웅 가림 처리 (HeroOcclusion, 12-17): 끔이면 아무것도 안 바뀜, 큰 적이 앞(발이 아래)이고 겹칠 때만 적 그림을 영웅 위로,
## 가 = 실루엣 사본 (적 칸 가면), 나 = 그 적만 재질 사본에 구멍 값. 영웅이 앞으로 나오면 모두 원래대로.

var main: Node
var data: OcclusionData


func before_test() -> void:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.intro_seen = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.stage_picked = true
	GameSettings.save_settings()
	data = OcclusionData.get_default()


func after_test() -> void:
	data.mode = 0
	if is_instance_valid(main):
		main.queue_free()
	await get_tree().process_frame
	GameTime.reset()


func _open() -> HeroOcclusion:
	main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	await get_tree().process_frame
	if main.waiting_pick:
		main.begin_run()
	for i in 5:
		await get_tree().physics_frame
	(main.get_node("EnemySpawner") as EnemySpawner).active = false
	for n in get_tree().get_nodes_in_group(Enemy.GROUP):
		(n as Node).free()
	return main.get_node_or_null("HeroOcclusion") as HeroOcclusion


func _boss(at: Vector2) -> Enemy:
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var e: Enemy = sp.spawn_at(load("res://data/enemies/noryang_shimazu.tres"), at)
	e.process_mode = Node.PROCESS_MODE_DISABLED
	return e


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func test_default_off_changes_nothing() -> void:
	assert_int(data.mode).is_equal(0)  # 파일 기본 = 지금 그대로
	var o: HeroOcclusion = await _open()
	assert_object(o).is_not_null()
	var p: Player = main.player
	p.set_physics_process(false)
	var e := _boss(p.global_position + Vector2(0, 40))
	var mat := e.sprite.material
	await _frames(3)
	assert_int(e.sprite.z_index).is_equal(0)
	assert_int(e.sprite.clip_children).is_equal(CanvasItem.CLIP_CHILDREN_DISABLED)
	assert_object(e.sprite.material).is_same(mat)
	assert_int(o.covering.size()).is_equal(0)


func test_xray_covers_then_releases() -> void:
	var o: HeroOcclusion = await _open()
	data.mode = 1
	var p: Player = main.player
	p.set_physics_process(false)
	var e := _boss(p.global_position + Vector2(0, 40))  # 우두머리 발이 영웅 발보다 아래 = 앞
	await _frames(3)
	assert_int(o.covering.size()).is_equal(1)
	assert_int(e.sprite.z_index).is_equal(data.front_z)
	assert_object((e.sprite.get_meta(HeroOcclusion.GHOST) as Sprite2D).material.get_shader_parameter("mask_tex")).is_not_null()
	var g := e.sprite.get_meta(HeroOcclusion.GHOST) as Sprite2D
	assert_bool(g.visible).is_true()
	p.global_position = e.global_position + Vector2(0, 60)  # 영웅이 앞으로
	await _frames(3)
	assert_int(o.covering.size()).is_equal(0)
	assert_int(e.sprite.z_index).is_equal(0)
	assert_bool(g.visible).is_false()


func test_hole_uses_own_material_and_restores() -> void:
	var o: HeroOcclusion = await _open()
	var p: Player = main.player
	p.set_physics_process(false)
	var e := _boss(p.global_position + Vector2(0, 40))
	await _frames(3)
	var base := e.sprite.material as ShaderMaterial  # 끔인 동안의 재질 (공유일 수 있다)
	data.mode = 2
	await _frames(3)
	assert_int(o.covering.size()).is_equal(1)
	assert_object(e.sprite.material).is_not_same(base)
	assert_float(float((e.sprite.material as ShaderMaterial).get_shader_parameter("hole_alpha"))).is_less(1.0)
	var ba: Variant = base.get_shader_parameter("hole_alpha")
	assert_bool(ba == null or is_equal_approx(float(ba), 1.0)).is_true()  # 공유 재질은 그대로 (셰이더 기본 1)
	p.global_position = e.global_position + Vector2(0, 60)
	await _frames(3)
	assert_int(o.covering.size()).is_equal(0)
	assert_object(e.sprite.material).is_same(base)


## 12-18 가림만(COVER) = 덮기만·표시 없음, 붓 윤곽(OUTLINE) = 사본은 있되 채움 0.
func test_cover_only_and_outline() -> void:
	var o: HeroOcclusion = await _open()
	var p: Player = main.player
	p.set_physics_process(false)
	var e := _boss(p.global_position + Vector2(0, 40))
	await _frames(3)
	var base := e.sprite.material
	data.mode = OcclusionData.Mode.COVER
	await _frames(3)
	assert_int(o.covering.size()).is_equal(1)
	assert_int(e.sprite.z_index).is_equal(data.front_z)
	assert_bool(e.sprite.has_meta(HeroOcclusion.GHOST)).is_false()
	assert_object(e.sprite.material).is_same(base)
	data.mode = OcclusionData.Mode.OUTLINE
	await _frames(3)
	var g := e.sprite.get_meta(HeroOcclusion.GHOST) as Sprite2D
	assert_bool(g.visible).is_true()
	assert_float(float((g.material as ShaderMaterial).get_shader_parameter("body_alpha"))).is_equal(0.0)
