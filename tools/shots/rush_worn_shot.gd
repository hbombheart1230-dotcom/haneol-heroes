extends SceneTree
## 대장 바로 입은 패 화면 사진 (시험판 12-24): 입은 패 목록(RushWorn)과 길 묻기(RushPathAsk, 섞어서 이름) 한 장씩.
## godot --path . --resolution 720x1280 -s res://tools/shots/rush_worn_shot.gd -- <출력 폴더> <영웅 id> <전장 id> <길 id> [forms]
## forms = 입은 것 대신 그 영웅의 변형과 짝패를 모두 한 장씩 (그림 견주기)

func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var hero := StringName(a[1])
	var stage := StringName(a[2])
	var way := StringName(a[3])
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = "user://rush_worn_none.cfg"
	var main: Node = await ShotStage.open(self, stage, hero)
	await _wait(2.0)
	BossRush.armed = true
	RushPath.ask = true
	var row: Dictionary = BossRush.table().row(hero, stage)
	BossRush.dress(main, row, way)
	if a.size() > 4 and a[4] == "forms":
		var all := {}
		for u: UpgradeDef in (RushWorn.last["hero"] as HeroData).major_pool.upgrades:
			if FormPairArt.special(u):
				all[u.id] = 1
		RushWorn.last["stacks"] = all
	await _wait(1.2)
	root.get_texture().get_image().save_png("%s/worn.png" % out)
	for c in main.get_children():  # 입은 패 화면 닫기
		if c is CanvasLayer and c.get_child_count() > 0 and c.get_child(0) is RushWorn:
			(c.get_child(0) as RushWorn).close()
	await _wait(0.3)
	var layer := CanvasLayer.new()
	layer.layer = 6
	main.add_child(layer)
	var ask := RushPathAsk.new()
	layer.add_child(ask)
	ask.ask((main.get_node("Player") as Player).hero, row)
	await _wait(1.0)
	root.get_texture().get_image().save_png("%s/ask.png" % out)
	print("RUSHWORN done")
	quit()


func _wait(sec: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < int(sec * 1000.0):
		await process_frame
