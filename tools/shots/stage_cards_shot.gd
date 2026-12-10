extends SceneTree
## 전장 고르기 화면을 네 영웅 길마다 한 장씩 (진짜 전장 12곳, 셋 다 이긴 뒤 — 패 그림이 모두 밝게) 찍는다.
## 18.1 '다 거북선' 고침 확인용.
## godot --path . -s res://tools/shots/stage_cards_shot.gd -- <출력 폴더>

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]

var sv: SubViewport


func _initialize() -> void:
	_run()


func _shot(path: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png(path)


func _run() -> void:
	var dir: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	sv = SubViewport.new()
	sv.size = Vector2i(720, 1280)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var screen := StageSelect.new()
	screen.size = Vector2(720, 1280)
	sv.add_child(screen)
	await process_frame
	var all: Array[HeroData] = []
	for id in HEROES:
		all.append(load("res://data/heroes/%s.tres" % id))
	var stages: Array[StageTheme] = []
	var cleared := {}
	for h in all:
		var ids := PackedStringArray()
		for s in h.campaign.slots:
			stages.append(load("res://data/stages/%s.tres" % s.id))
			ids.append(String(s.id))
		cleared[String(h.id)] = ids
	GameSettings.hero_cleared = cleared
	for h in all:
		screen.open(h, CampaignProgress.new(stages, cleared), all)
		await _shot(dir.path_join("stage_cards_%s.png" % h.id))
	GameSettings.hero_cleared = {}
	quit()
