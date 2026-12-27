extends SceneTree
## 영웅 고르기 화면 캡처: 서 있는 화면 두 장 + 영웅마다 고르는 연출 네 장면.
## godot --path . --resolution 720x1280 -s res://tools/shots/hero_select_shot.gd -- <출력 폴더> [fresh]
## fresh: 새로 깐 앱의 저장으로, 화면 크기 그대로 한 장만 (fresh_<가로>x<세로>.png).

const HEROES := ["yi_sun_sin", "gwanggaeto", "shin_saimdang", "sejong"]  # 여는 순서 (HeroUnlockOrder)


func _initialize() -> void:
	_run()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var list: Array[HeroData] = []
	for id in HEROES:
		list.append(load("res://data/heroes/%s.tres" % id) as HeroData)
	var hs := HeroSelect.new()
	hs.size = Vector2(720, 1280)
	root.add_child(hs)
	await process_frame  # _ready(숨김)가 먼저 돌게
	if OS.get_cmdline_user_args().has("fresh"):
		GameSettings.load_settings("user://shot_no_such_save.cfg")  # 저장 파일 없음 = 새로 깐 앱
		hs.size = root.get_visible_rect().size
		hs.open(list, HeroUnlock.locks(list, []))
		await _wait(0.6)
		await _shot(out, "fresh_%dx%d" % [int(hs.size.x), int(hs.size.y)])
		quit()
		return
	hs.open(list)
	await _wait(0.6)
	await _shot(out, "idle_a")
	await _wait(1.3)
	await _shot(out, "idle_b")
	for i in HEROES.size():
		hs.open(list)
		await _wait(0.4)
		var c := hs.slot_rect(i).get_center()
		hs.handle_touch(1000, c, true)
		hs.handle_touch(1000, c, false)
		var f := 0
		for p in [0.18, 0.34, 0.58, 0.88]:
			await _until(func() -> bool: return hs.pick_progress() >= p or hs.pick_progress() < 0.0)
			await _shot(out, "pick_%s_%d" % [HEROES[i], f])
			f += 1
		await _wait(0.4)
	quit()


func _until(cond: Callable) -> void:
	var n := 0
	while n < 240 and not bool(cond.call()):
		await process_frame
		n += 1


func _shot(out: String, name: String) -> void:
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))


func _wait(s: float) -> void:
	await create_timer(s, true, false, true).timeout
