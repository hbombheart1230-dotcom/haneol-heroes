extends SceneTree
## 세종 기본 공격과 정음진 제 속도 영상 (28): near = 둘레에 무리, far = 위쪽 먼 적 셋. 두 판이 같은 씨·같은 자리.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/sejong_letters_clip.gd -- <out 폴더> <near|far|stages|stages_dash|stages_charge>
## f_000.png + times.txt, 줄: SJCLIP draws <틀> <그리기 수>

func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	GameSettings.settings_path = OS.get_user_data_dir() + "/sjclip_%d.cfg" % OS.get_process_id()
	seed(3)
	var main: Node = await ShotStage.open(self, &"gyeongbokgung_1433", &"sejong")
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	var caster := player.get_node("SkillCaster") as SkillCaster
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.max_alive = 999
	spawner.waves.phase = WaveRunner.Phase.BOSS
	var atk := player.get_node("AutoAttack") as AutoAttack
	atk.set_physics_process(false)
	for i in 200:
		await process_frame
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 200)
	ShotStage.move_hero(main, spot)
	var at: Array[Vector2] = []
	if a[1] == "far":
		at = [Vector2(-120, -380), Vector2(60, -420), Vector2(170, -330)]
	else:
		for i in 8:
			at.append(Vector2.RIGHT.rotated(TAU * i / 8.0) * (110.0 + (i % 3) * 45.0))
	for p in at:
		var d := load("res://data/enemies/waegun_soldier.tres").duplicate() as EnemyData
		d.xp = 0
		var e := spawner.spawn_at(d, spot + p)
		e.target = null
		e.attack = null
		e.health.max = 9999999
		e.health.current = 9999999
	for i in 60:
		await process_frame
	VfxRng.seed_for_test(9)
	seed(9)
	var stages := a[1].begins_with("stages")  # 평타 없이 한 기술만: 20틀에 3단계, 220틀에 4단계
	var slot: int = {"stages_dash": SkillCaster.Slot.DASH, "stages_charge": SkillCaster.Slot.CHARGE}.get(a[1], SkillCaster.Slot.TAP)
	atk.set_physics_process(not stages)
	SkillGrowthData.top_open = stages
	if stages:
		SkillGrowthData.mode = 2  # 보통은 3단계까지라 지옥으로
	var n := 400 if stages else 330
	var times := FileAccess.open(a[0] + "/times.txt", FileAccess.WRITE)
	var most := 0
	var sum := 0
	for f in n:
		if f == (20 if stages else 170) or (stages and f == 220):
			if stages:
				var lv := 0
				while GrowthStep.stage(lv) < (3 if f == 20 else 4) and lv < 30:
					lv += 1
				caster.def_of(slot).vfx_level = lv
				print("SJCLIP stage %d level %d" % [GrowthStep.stage(lv), lv])
			caster.reset_cooldown(slot)
			caster.cast(slot, 1.0)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/f_%03d.png" % [a[0], f])
		times.store_line("%d f" % roundi(f * 1000.0 / 60.0))
		var draws := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		most = maxi(most, draws)
		sum += draws
		if f % 10 == 0:
			print("SJCLIP draws %d %d" % [f, draws])
	times.close()
	print("SJCLIP %s mean %.1f max %d" % [a[1], float(sum) / n, most])
	quit()
