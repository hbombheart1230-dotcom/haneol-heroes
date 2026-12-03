extends SceneTree
## 영웅 순서대로 열기 화면 (HeroUnlock): 처음 깐 앱의 영웅 고르기(순신만 열림, 셋은 먹 실루엣 + 여는 조건),
## 순신이 한산도를 깬 뒤 광개토가 차오르는 중·다 차오른 뒤.
## godot --path . --resolution 1080x1920 -s res://tools/shots/hero_unlock_shot.gd -- <출력 폴더>

var out_dir := ""


func _initialize() -> void:
	_run()


func _run() -> void:
	out_dir = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	GameSettings.heroes_all_open = false
	GameSettings.hero_unlock_seen = PackedStringArray()
	GameSettings.hero_cleared = {}
	GameSettings.level_cleared = {}
	var m: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()  # 영웅·무대 목록만 (나무에 붙이지 않음)
	var heroes: Array = m.heroes
	var stages: Array = m.stages
	var list: Array[HeroData] = []
	for h in heroes:
		list.append(h)
	var sel := HeroSelect.new()
	sel.size = Vector2(root.size)
	root.add_child(sel)
	sel.open(list, HeroUnlock.locks(heroes, stages))
	await _wait(0.6)
	await _shot("unlock_1_fresh")
	var yi: HeroData = heroes[0]
	DifficultyUnlock.mark(yi.id, 0, yi.campaign.ids()[0])
	print("[unlock] call line: ", HeroUnlock.call_line(heroes[1]))
	sel.open(list, HeroUnlock.locks(heroes, stages), HeroUnlock.pending_reveal(heroes))
	await _wait(0.55)
	await _shot("unlock_2_reveal")
	await _wait(1.2)
	await _shot("unlock_3_opened")
	m.free()
	quit()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("shot ", name)


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
