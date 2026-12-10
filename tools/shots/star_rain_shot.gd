extends SceneTree
## 세종 성좌진 떨어짐 정지 장면 (별비 전후 비교): 실제 main(경복궁)에서 별자리 별 다섯 자리에 StarShower를 걸고 FxLayer·입자 시간을
## 직접 밀어 '떨어지는 중'(fall_delay × k)과 '닿은 직후'를 찍는다. 예전 가지(별비 없음)에서도 같은 API라 유성 그대로 찍힌다.
## godot --path . --resolution 720x1280 -s res://tools/shots/star_rain_shot.gd -- <출력 폴더>

const KS := [0.45, 0.8, 1.15]


func _initialize() -> void:
	_run()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var main: Node = await ShotStage.open(self, &"gyeongbokgung_1433", &"sejong")
	for i in 120:
		await process_frame
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	var sk := (player.hero.kit.charge as ConstellationSkill).duplicate() as ConstellationSkill
	sk.vfx_level = 9
	var ctx := SkillContext.new()
	ctx.skill = sk
	ctx.player = player
	ctx.world = main
	ctx.fx = Feedback.instance.fx
	VfxRng.seed_for_test(3)
	var sh := StarShower.new(sk, ctx, 1.0)
	var c := player.global_position
	for i in 5:
		sh.add_star(c + Vector2(-260 + i * 130, -260 + (i % 2) * 120), i)
	paused = true  # 게임은 멈추고 그림 시간만 직접
	var fx: FxLayer = ctx.fx
	var t := 0.0
	for k: float in KS:
		var target := sk.fall_delay * k
		var step := target - t
		fx._process(step)
		sh.tick(step)
		if Feedback.instance.skill_vfx:
			Feedback.instance.skill_vfx.step(step)
		t = target
		for f in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var vk := img.get_width() / 720.0
		img.get_region(Rect2i(Vector2i(Vector2(0, 220) * vk), Vector2i(Vector2(720, 760) * vk))).save_png("%s/k%03d.png" % [out, roundi(k * 100)])
	quit()
