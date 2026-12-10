extends SceneTree
## 원정 보기 "▶ 다음 영웅의 전장" 단추 캡처 (전장 고르기): 사임당이 자기 전장을 다 이겨 원정을 연 뒤.
## godot --path . -s res://tools/shots/next_hero_shot.gd -- <출력 폴더> <이름> <가로> <세로>
## Fold 7: 접힘 720x1845 (긴 쪽이 늘어남), 펼침 1365x1280 (canvas_items·expand, 짧은 쪽 기준).


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var dir: String = a[0]
	var shot_name: String = a[1]
	var vp := Vector2(float(a[2]), float(a[3]))
	DirAccess.make_dir_recursive_absolute(dir)
	var sv := SubViewport.new()
	sv.size = Vector2i(vp)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var screen := StageSelect.new()
	screen.size = vp
	sv.add_child(screen)
	await process_frame
	var real: Array[StageTheme] = []
	for id in ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]:
		real.append(load("res://data/stages/%s.tres" % id))
	var saimdang: HeroData = load("res://data/heroes/shin_saimdang.tres")
	var all: Array[HeroData] = []
	for id in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		all.append(load("res://data/heroes/%s.tres" % id))
	GameSettings.hero_clears = {"shin_saimdang": 1}
	GameSettings.hero_cleared = {"shin_saimdang": PackedStringArray(["chochungdo"])}
	screen.open(saimdang, CampaignProgress.new(real, {"shin_saimdang": PackedStringArray(["chochungdo"])}), all)
	screen.press(-2)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png(dir.path_join("next_hero_%s.png" % shot_name))
	GameSettings.hero_cleared = {}
	GameSettings.hero_clears = {}
	quit()
