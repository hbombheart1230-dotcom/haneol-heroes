extends SceneTree
## 4번 기 모으기 놓는 순간 미리보기 (0.4.5 C1·C2, 짧게/길게 갈림): 실제 한산 장면에서 영웅 하나가 오른쪽 위 적 줄(다섯)을 겨눠
## 모은 정도 c(0~1)로 놓고, 놓기 직전부터 seconds초 동안 그린 프레임마다 <출력 폴더>/f_000.png…와 times.txt를 남긴다.
## GIF는 tools/shots/frames_to_gif.py. 표시: s = 놓는 순간, h = 적이 피해를 입음.
## 찍는 동안 게임을 slow배 느리게 돌린다 (창 한 장 읽기가 느려 칸이 모자라서: 0.25면 4배 많이 찍힘 — GIF는 그만큼 느린 보기).
## godot --path . --resolution 720x1280 -s res://tools/shots/charge_release_gif.gd -- <영웅 id> <출력 폴더> <c> [실제 초=2.8] [slow=0.15]

const CROP := Vector2i(720, 720)
const AIM := Vector2(1.0, -0.6)


func _initialize() -> void:
	_run()


func _run() -> void:
	seed(7)
	var a := OS.get_cmdline_user_args()
	var hero := StringName(a[0])
	var out: String = a[1]
	var c := float(a[2])
	var seconds := float(a[3]) if a.size() > 3 else 2.8
	var slow := float(a[4]) if a.size() > 4 else 0.15
	DirAccess.make_dir_recursive_absolute(out)
	var main: Node = await ShotStage.open(self, &"hansan_1592", hero)
	await _wait(3.2)  # 무대 제목 띠가 사라질 때까지
	var hud := main.get_node_or_null("HUD") as CanvasLayer
	if hud:
		hud.visible = false  # 물결 띠·단추가 그림을 가리지 않게
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	var atk := player.get_node_or_null("AutoAttack")
	if atk:
		atk.set_physics_process(false)
		atk.set_process(false)
	var spot := ShotStage.brazier_spot(main) + Vector2(-120, 220)
	ShotStage.move_hero(main, spot)
	player.grant_invulnerability(999.0)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	var data: EnemyData = load("res://data/enemies/waegun_soldier.tres")
	var dir := AIM.normalized()
	var hurt := [0]
	for i in 5:
		var e := sp.spawn_at(data, spot + dir * (170.0 + 70.0 * i) + dir.orthogonal() * (14.0 * (i % 2)))
		e.set_physics_process(false)
		e.health.max = 99999
		e.health.current = 99999
		e.health.damaged.connect(func(_a: Variant, _b: Variant, _c: Variant, _d: Variant, _e: Variant, applied: int) -> void:
			if applied > 0:
				hurt[0] += 1)
	await _wait(0.3)
	var now := Time.get_ticks_usec() / 1_000_000.0
	caster.input.press(0, now, SkillInput.Source.GESTURE, caster.kit.gesture_hold_threshold)
	await physics_frame
	player.set_move_input(dir)  # 끌어서 방향 잡기
	await physics_frame
	await physics_frame
	player.set_move_input(Vector2.ZERO)
	ShotStage.move_hero(main, player.global_position)
	now = Time.get_ticks_usec() / 1_000_000.0
	caster.input._press_time = now - caster.input._threshold - caster.input.full_charge_time * c
	await _wait(0.2)
	var lines: PackedStringArray = []
	var shots: Array[Image] = []  # 찍는 동안은 파일로 쓰지 않는다 (png 쓰기가 느려 칸이 모자람)
	Engine.time_scale = slow
	var t0 := Time.get_ticks_msec()
	var released := false
	var last_hurt := 0
	var i := 0
	while Time.get_ticks_msec() - t0 < int(seconds * 1000.0):
		var tag := ""
		if not released and Time.get_ticks_msec() - t0 >= int(150 / slow):
			released = true
			caster.on_release(0, Time.get_ticks_usec() / 1_000_000.0)
			tag = "s"
		await RenderingServer.frame_post_draw
		if hurt[0] > last_hurt:
			tag += "h"
			last_hurt = hurt[0]
		var img := root.get_texture().get_image()
		var center := Vector2i(player.get_global_transform_with_canvas().origin + dir * 220.0)  # 영웅과 적 줄 사이
		var r := Rect2i(center - CROP / 2, CROP).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		shots.append(img.get_region(r))
		lines.append("%d %s" % [Time.get_ticks_msec() - t0, tag])
		i += 1
	Engine.time_scale = 1.0
	for k in shots.size():
		shots[k].save_png("%s/f_%03d.png" % [out, k])
	var f := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("CHARGEGIF %s c=%.2f frames=%d hurt=%d" % [hero, c, i, hurt[0]])
	quit()


func _wait(sec: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < int(sec * 1000.0):
		await process_frame
