extends GdUnitTestSuite
## 영웅 가림 (HeroOcclusion, 사용자 12-18 '가림효과는 붓윤곽만'): 기본 켬. 큰 적이 앞(발이 아래)이고 겹칠 때만 적 그림을 영웅 위로 +
## 붓 윤곽 사본 (적 칸 가면, 머리·무기·앞쪽 자리 값). 적 재질은 그대로. 잡몹은 안 덮음. 영웅이 앞으로 나오면 원래대로. on 거짓이면 예전 그대로.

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
	data.on = true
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


func _grunt(at: Vector2) -> Enemy:
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var e: Enemy = sp.spawn_at(load("res://data/enemies/noryang_gunner.tres"), at)
	e.process_mode = Node.PROCESS_MODE_DISABLED
	return e


func test_on_by_default_no_switch() -> void:
	assert_bool(data.on).is_true()  # 사용자 12-18 고름: 기본으로 (스위치 없음)
	var ids: Array = []
	for it in TestToggles.items():
		ids.append(String(it.get("id", "")))
	assert_bool(ids.has("hero_occlusion")).is_false()


func test_off_changes_nothing() -> void:
	var o: HeroOcclusion = await _open()
	data.on = false
	var p: Player = main.player
	p.set_physics_process(false)
	var e := _boss(p.global_position + Vector2(0, 40))
	var mat := e.sprite.material
	await _frames(3)
	assert_int(e.sprite.z_index).is_equal(0)
	assert_bool(e.sprite.has_meta(HeroOcclusion.GHOST)).is_false()
	assert_object(e.sprite.material).is_same(mat)
	assert_int(o.covering.size()).is_equal(0)


func test_boss_covers_with_outline_then_releases() -> void:
	var o: HeroOcclusion = await _open()
	var p: Player = main.player
	p.set_physics_process(false)
	var e := _boss(p.global_position + Vector2(0, 40))  # 우두머리 발이 영웅 발보다 아래 = 앞
	await _frames(1)
	var mat := e.sprite.material
	await _frames(3)
	assert_int(o.covering.size()).is_equal(1)
	assert_int(e.sprite.z_index).is_equal(data.front_z)
	assert_object(e.sprite.material).is_same(mat)  # 적 재질·불투명 그대로
	var g := MetaRef.live(e.sprite, HeroOcclusion.GHOST) as Sprite2D
	assert_object(g).is_not_null()
	assert_bool(g.visible).is_true()
	var m := g.material as ShaderMaterial
	assert_object(m.get_shader_parameter("mask_tex")).is_not_null()
	assert_float(float(m.get_shader_parameter("body_h"))).is_greater(0.0)
	assert_float((m.get_shader_parameter("front") as Vector2).length()).is_equal_approx(1.0, 0.01)
	p.global_position = e.global_position + Vector2(0, 60)  # 영웅이 앞으로
	await _frames(3)
	assert_int(o.covering.size()).is_equal(0)
	assert_int(e.sprite.z_index).is_equal(0)
	assert_bool(g.visible).is_false()


func test_grunt_does_not_cover() -> void:
	var o: HeroOcclusion = await _open()
	var p: Player = main.player
	p.set_physics_process(false)
	var e := _grunt(p.global_position + Vector2(0, 20))
	await _frames(3)
	assert_float(e.data.look_size).is_less(data.min_look_size)
	assert_int(o.covering.size()).is_equal(0)
	assert_int(e.sprite.z_index).is_equal(0)


## 거인 층 (사용자 12-21 '잡몹들도 처리해 안 보이게'): 거인이 없으면 모두 0, 있으면 잡몹 0 < 거인 < 정예·중장·영웅.
func test_giant_layers_pure() -> void:
	assert_int(HeroOcclusion.layer_of(false, false, true, data)).is_equal(0)
	assert_int(HeroOcclusion.layer_of(true, false, false, data)).is_equal(0)
	assert_int(HeroOcclusion.layer_of(true, true, true, data)).is_equal(data.giant_z)
	assert_int(HeroOcclusion.layer_of(true, false, true, data)).is_equal(data.big_z)
	assert_int(data.giant_z).is_greater(0)
	assert_int(data.big_z).is_greater(data.giant_z)
	assert_bool(HeroOcclusion.is_giant(null, data)).is_false()


func _giant(at: Vector2) -> Enemy:
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var e: Enemy = sp.spawn_at(load("res://data/enemies/tsushima_pirate_chief.tres"), at)
	e.process_mode = Node.PROCESS_MODE_DISABLED
	return e


## 거인이 있으면 잡몹은 거인 몸 뒤, 정예급·영웅은 위. 영웅이 거인 뒤로 가면 영웅 그림만 내려 가려진다. 거인이 사라지면 원래대로.
func test_giant_covers_grunts_not_hero_or_big() -> void:
	var o: HeroOcclusion = await _open()
	var p: Player = main.player
	p.set_physics_process(false)
	var hero := o._hero_sprite()
	var grunt := _grunt(p.global_position + Vector2(300, -300))
	var big := _boss(p.global_position + Vector2(-400, 200))  # 거인(발 -260)보다 앞
	await _frames(3)
	assert_int(grunt.z_index).is_equal(0)
	assert_int(big.z_index).is_equal(0)  # 거인이 없으면 예전 그대로
	assert_int(hero.z_index).is_equal(0)
	var giant := _giant(p.global_position + Vector2(0, -260))  # 영웅이 앞 (거인 발이 위)
	await _frames(3)
	assert_bool(HeroOcclusion.is_giant(giant, data)).is_true()
	assert_int(grunt.z_index).is_equal(0)
	assert_int(giant.z_index).is_equal(data.giant_z)
	assert_int(big.z_index).is_equal(data.big_z)
	assert_int(hero.z_index).is_equal(data.big_z)  # 앞에 선 영웅은 거인 위
	giant.global_position = p.global_position + Vector2(0, 40)  # 거인이 앞 = 영웅이 뒤
	await _frames(3)
	assert_bool(o.covering.has(giant)).is_true()
	assert_int(hero.z_index).is_equal(0)  # 영웅 그림이 거인 몸 아래 (붓 윤곽만 남는다)
	# 정예·중장급이 거인 뒤(거인 발이 더 아래)에 서면 거인 몸 아래로 가고 붓 테두리 사본만 남는다 (둥둥 떠 보이지 않게)
	big.global_position = giant.global_position + Vector2(20, -60)
	await _frames(3)
	assert_int(big.z_index).is_equal(0)
	assert_int(o.foe_marks.size()).is_equal(1)
	var mark := MetaRef.live(giant.sprite, o.foe_marks[0][1]) as Sprite2D
	assert_object(mark).is_not_null()
	assert_bool(mark.visible).is_true()
	assert_object(mark.get_parent()).is_same(giant.sprite)
	assert_bool(giant.sprite.has_meta(StringName("%s_%d" % [HeroOcclusion.GHOST, grunt.get_instance_id()]))).is_false()  # 잡몹은 테두리 없음
	big.global_position = giant.global_position + Vector2(20, 80)  # 거인 앞으로 나오면 다시 위에, 테두리 지움
	await _frames(3)
	assert_int(big.z_index).is_equal(data.big_z)
	assert_int(o.foe_marks.size()).is_equal(0)
	giant.free()
	await _frames(3)
	assert_int(big.z_index).is_equal(0)
	assert_int(hero.z_index).is_equal(0)


## 다른 기능이 올린 적 z는 거인 층이 덮어쓰지 않는다 (21.1 Codex: 매 틀 0으로 덮어 기마 돌진 앞 층 GallopData.charge_z가 풀림).
func test_layers_keep_other_raised_z() -> void:
	var o: HeroOcclusion = await _open()
	var p: Player = main.player
	p.set_physics_process(false)
	var charge_z := GallopData.new().charge_z
	var grunt := _grunt(p.global_position + Vector2(300, -300))
	grunt.z_index = charge_z  # 기마 돌진 예고·돌진 (GallopRun.busy_velocity)
	await _frames(3)
	assert_int(grunt.z_index).is_equal(charge_z)  # 거인이 없을 때도 그대로
	var giant := _giant(p.global_position + Vector2(0, -260))
	var big := _boss(p.global_position + Vector2(-400, 200))
	await _frames(3)
	assert_int(grunt.z_index).is_equal(charge_z)  # 거인이 있어도 돌진 층 그대로
	assert_int(big.z_index).is_equal(data.big_z)  # 거인 층이 쓴 것은 그대로 관리
	big.z_index = 9  # 날아가는 몸 등 다른 기능이 덮음
	await _frames(3)
	assert_int(big.z_index).is_equal(9)
	grunt.z_index = 0  # 돌진 끝 (GallopRun.velocity_of가 0으로 되돌림) → 다시 거인 층 몫
	big.z_index = 0
	await _frames(3)
	assert_int(grunt.z_index).is_equal(0)
	assert_int(big.z_index).is_equal(data.big_z)
	giant.free()
	await _frames(3)
	assert_int(big.z_index).is_equal(0)
	assert_bool(big.has_meta(HeroOcclusion.LAYER_Z)).is_false()
	assert_object(o).is_not_null()
