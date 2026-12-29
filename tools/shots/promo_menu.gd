extends "res://tools/shots/store_menu.gd"
## 광고: 전장 고르기에서 원정을 눌러 다른 영웅들의 전장을 차례로 보는 영상 (60칸/초, clip.mp4). 진짜 화면의 press()를 때맞춰 부른다.
## godot --path . --resolution 1080x1920 --fixed-fps 60 -s res://tools/shots/promo_menu.gd -- <출력 폴더>

const PRESS := {40: -2, 85: -3, 130: -3}  # 칸: 누르는 것 (-2 원정, -3 다음 영웅의 전장)
const FRAMES := 180


func _run() -> void:
	_out = OS.get_cmdline_user_args()[0]
	for d in ["big", "small"]:
		DirAccess.make_dir_recursive_absolute(_out.path_join(d))
	State.begin()
	Look.apply()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.intro_seen = true
	GameSettings.story_enabled = false
	GameSettings.tutorial_enabled = false
	GameSettings.tutorial_done = true
	GameSettings.heroes_all_open = true
	for id: String in WON:
		State.clear_slots(id, 3, 0, false)
	Loc.apply("ko")
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(20)
	GameSettings.full_unlocked = true  # 시작할 때 사기 확인이 비우므로 장면을 만든 뒤에
	_main.hero_select.hide()
	var list: StageSelect = _main.stage_select
	var who := OS.get_environment("HH_MENU_HERO")
	list.open(_main.hero_by_id(StringName(who if who != "" else "yi_sun_sin")), CampaignProgress.new(_main.stages, GameSettings.hero_cleared), _main.heroes)
	await _frames(30)
	for i in FRAMES:
		if PRESS.has(i):
			list.press(PRESS[i])
			print("[store] press %d at %.2f expedition %s view %s" % [PRESS[i], i / 60.0, list.expedition, list.view_hero.id])
		_hush()
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_jpg("%s/big/s_%04d.jpg" % [_out, i], 0.95)
		if i % 6 == 0:
			img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
			img.save_jpg("%s/small/t_%04d.jpg" % [_out, i], 0.8)
	State.end()
	var log: Array = []
	var rc := OS.execute("ffmpeg", ["-v", "error", "-y", "-framerate", "60", "-i", _out + "/big/s_%04d.jpg",
		"-vf", "scale=out_range=tv,format=yuv420p", "-c:v", "libx264", "-crf", "14", _out + "/clip.mp4"], log, true)
	print("[store] ffmpeg rc %d %s" % [rc, "".join(log).left(300)])
	if rc == 0:
		for n in DirAccess.get_files_at(_out + "/big"):
			DirAccess.remove_absolute(_out + "/big/" + n)
	quit()
