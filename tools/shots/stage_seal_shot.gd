extends SceneTree
## 전장 고르기 나안 (인장 단추, 사용자 12-08) 확인 촬영: 세종 길 세 장면.
## (1) 첫 전장만 보통으로 이김 → 다음 전장이 빛남, 깬 패는 이김 도장만 (어려움 아직 닫힘)
## (2) 세 전장을 보통으로 다 이김, 처음 → 깬 패마다 푸른 인장 + 보상 점 넷, 위 안내 줄 한 번
## (3) 첫 전장은 어려움으로도 이김, 두 번째로 봄 → 첫 패는 이김 도장만, 나머지 둘 인장, 안내 줄 없음
## godot --path . -s res://tools/shots/stage_seal_shot.gd -- <출력 폴더>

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
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.tips_seen = PackedStringArray()
	GameSettings.level_cleared = {}
	GameSettings.difficulty_id = &"normal"
	sv = SubViewport.new()
	sv.size = Vector2i(720, 1280)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var screen := StageSelect.new()
	screen.size = Vector2(720, 1280)
	sv.add_child(screen)
	await process_frame
	var h: HeroData = load("res://data/heroes/sejong.tres")
	var stages: Array[StageTheme] = []
	var ids := PackedStringArray()
	for s in h.campaign.slots:
		stages.append(load("res://data/stages/%s.tres" % s.id))
		ids.append(String(s.id))
	var one := PackedStringArray([ids[0]])
	GameSettings.hero_cleared = {String(h.id): one}
	screen.open(h, CampaignProgress.new(stages, {String(h.id): one}))
	await _shot(dir.path_join("seal_1_next_glows.png"))
	GameSettings.hero_cleared = {String(h.id): ids}
	screen.open(h, CampaignProgress.new(stages, {String(h.id): ids}))
	await _shot(dir.path_join("seal_2_first_time.png"))
	DifficultyUnlock.mark(h.id, 1, StringName(ids[0]))
	screen.open(h, CampaignProgress.new(stages, {String(h.id): ids}))
	await _shot(dir.path_join("seal_3_second_visit.png"))
	DirAccess.remove_absolute(GameSettings.settings_path)
	quit()
