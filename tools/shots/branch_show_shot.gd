extends SceneTree
## 패 화면 갈래 표시 전후 (사용자 12-14 '추천' 가·나): 같은 패 셋을 '지금'(BranchShowData.on 끔)과 '새로'(켬)로 찍고
## 그리기 호출 수도 찍는다. 순신만 (갈래·형이 있는 영웅).
## godot --path . --resolution 720x1280 -s res://tools/shots/branch_show_shot.gd -- <출력 폴더>
## 출력: <장면>_old.png · <장면>_new.png (normal = 갈래 패 셋, locked = 물결 잠김, form = 형 둘), lock_banner.png

var sv: SubViewport


func _initialize() -> void:
	_run()


func _frame() -> int:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)


func _card(pool: UpgradePool, id: StringName) -> UpgradeDef:
	for u in pool.upgrades:
		if u.id == id:
			return u
	return null


func _run() -> void:
	var dir: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	sv = SubViewport.new()
	sv.size = Vector2i(720, 1280)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var bg := ColorRect.new()
	bg.color = Color(0.36, 0.42, 0.34)
	bg.size = Vector2(720, 1280)
	sv.add_child(bg)
	var p := Player.new()
	p.hero = load("res://data/heroes/yi_sun_sin.tres")
	sv.add_child(p)
	var b := RunBuild.new()
	b.begin(p, null, null, false)
	var cards := UpgradeCards.new()
	cards.size = Vector2(720, 1280)
	cards.build = b
	sv.add_child(cards)
	var pool := b.hero.upgrade_pool
	var majors := b.hero.major_pool
	var show := BranchShowData.get_default()
	var scenes := [
		["normal", [_card(pool, &"pado_more"), _card(pool, &"haeryong_wide"), _card(pool, &"vitality")], false,
			{&"pado_more": 2, &"pado_long": 0, &"haeryong_wide": 1}],
		["locked", [_card(pool, &"pado_long"), _card(pool, &"haeil_big"), _card(pool, &"counter_window")], false,
			{&"pado_more": 3, &"pado_long": 1, &"haeryong_wide": 1}],
		["form", [_card(majors, &"major_whirl"), _card(majors, &"major_follow")], true,
			{&"pado_more": 2, &"haeryong_wide": 2}],
	]
	var base := await _frame()
	for sc: Array in scenes:
		var choice: Array[UpgradeDef] = []
		choice.assign(sc[1])
		for on in [false, true]:
			show.on = on
			cards.open(choice, sc[2], sc[3])
			cards._age = 1.0
			var calls := await _frame()
			print("BRANCH_SHOW %s %s draw_calls=%d (+%d over empty)" % [sc[0], "new" if on else "old", calls, calls - base])
			sv.get_texture().get_image().save_png(dir.path_join("%s_%s.png" % [sc[0], "new" if on else "old"]))
	cards.close()
	show.on = true
	var banner := BranchLockBanner.new()
	banner.size = Vector2(720, 1280)
	sv.add_child(banner)
	BranchLockBanner.pending.clear()
	BranchLockBanner.note(pool, &"", &"wave")
	banner.step(0.0)
	var bc := await _frame()
	print("BRANCH_SHOW lock_banner draw_calls=%d (+%d over empty)" % [bc, bc - base])
	sv.get_texture().get_image().save_png(dir.path_join("lock_banner.png"))
	quit()
