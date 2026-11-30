extends SceneTree
## 회피 성공 → 반격 연출 프레임 캡처 (ParryFeelData 안 하나): 영웅 둘레 적 셋, 회피 성공 → 8프레임 뒤 반격.
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/parry_shot.gd -- <출력 폴더> <안 tres 경로>
## (--fixed-fps 60: 프레임 저장이 느려도 효과 시간이 프레임 수로 흐른다)
## 폴더에 f_0000.png … (3프레임마다 영웅 둘레 480x480 잘라냄)


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	var fb := Feedback.instance
	fb.parry = load(a[1]) as ParryFeelData
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var grunt := load("res://data/enemies/waegun_soldier.tres") as EnemyData
	if grunt == null:
		grunt = sp.enemy_data
	for off in [Vector2(150, -60), Vector2(-170, 20), Vector2(60, 170)]:
		sp.spawn_at(grunt, player.global_position + off)
	for i in 20:
		await process_frame
	var n := 0
	for i in 75:
		if i == 6:
			player.register_evade()
		if i == 14:
			var c := player.get_node("SkillCaster") as SkillCaster
			c.cast(SkillCaster.Slot.COUNTER)
		await process_frame
		if i % 3 == 0:
			var img := root.get_texture().get_image()
			var w := img.get_width()
			var h := img.get_height()
			var r := Rect2i(w / 2 - 240, h / 2 - 240, 480, 480)
			img.get_region(r).save_png("%s/f_%04d.png" % [out, n])
			n += 1
	quit()
