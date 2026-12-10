extends SceneTree
## 세종 4번 성좌진: 꾹 눌러 옆으로 끌며 모으는 조준 장면 프레임 (사용자 12-10 '조준할 때 가로가 답답해' 전후 비교).
## wide = ConstellationSkill.aim_view_wide (1 = 예전 화면 안, 1.5 = 지금). 끝에 놓아 별이 박히는 것까지.
## godot --path . --resolution 330x587 -s res://tools/shots/sejong_wide_aim_gif.gd -- <출력 폴더> <wide> [끌기 각도 도=0]


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0]
	var wide := float(args[1]) if args.size() > 1 else 1.5
	var deg := float(args[2]) if args.size() > 2 else 0.0
	DirAccess.make_dir_recursive_absolute(out)
	var main: Node = await ShotStage.open(self, &"gyeongbokgung_1433", &"sejong")
	await _wait(1.2)
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	var caster := player.get_node("SkillCaster") as SkillCaster
	(caster.kit.charge as ConstellationSkill).aim_view_wide = wide
	caster.reset_cooldown(SkillCaster.Slot.CHARGE)
	caster.on_press(7, Time.get_ticks_usec() / 1_000_000.0)
	var drag := Vector2.RIGHT.rotated(deg_to_rad(deg))
	var n := 0
	for i in 40:  # 끌며 모으기 (약 1.3초)
		player.set_move_input(drag)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/f_%03d.png" % [out, n])
		n += 1
	var sk := caster.kit.charge as ConstellationSkill
	print("[wide-aim] wide=%.2f charging=%s power=%.2f far=%.0f view1=%.0f viewW=%.0f" % [wide, caster.is_charging(), caster.aim.power,
		sk.steer_far(caster.aim.power), sk.view_reach(player, player.global_position, drag), sk.view_reach(player, player.global_position, drag, wide)])
	caster.on_release(7, Time.get_ticks_usec() / 1_000_000.0)
	for i in 30:  # 놓은 뒤 별이 박힘
		player.set_move_input(Vector2.ZERO)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/f_%03d.png" % [out, n])
		n += 1
	quit()


func _wait(s: float) -> void:
	var end := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
