extends SceneTree
## 탐침 (사용자 제보 2026-12-03 "사임당이 수박 들쥐에 닿기 전에 피가 닳음"): 초충도·사임당, 진짜 main.tscn.
## 사임당은 가만히 서 있고 (피하지 않음) 들쥐 하나가 다가와 내려친다. 판정 그림을 겹쳐 그린다 (분석용, 게임 화면 아님):
##  노랑 원 = 내려치기 맞는 원 (target_point, radius), 하늘 원 = 영웅 접촉 감지(ContactSensor 30), 흰 원 = 영웅 몸(22),
##  초록 원 = 들쥐 몸 충돌(16), 십자 = 실제 자리(global_position). 세 장: 예고 시작 / 예고 중간 / 피가 닳은 순간 → 한 장으로 붙임.
## godot --path . -s res://tools/shots/mouse_hit_probe.gd -- <out.png>
## 끝에 "MOUSE_HIT ..." 줄들: 예고 시작·맞음 시각, 그때 들쥐↔영웅 거리, 맞는 원 중심↔영웅 거리, 피해·까닭.

const MOUSE := "res://data/enemies/cc_mouse.tres"
const CROP := Vector2i(520, 420)

var _main: Node
var _overlay: Overlay
var _focus := Vector2.ZERO


class Overlay extends Node2D:
	var mouse: Enemy
	var player: Player

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if is_instance_valid(player):
			draw_arc(player.global_position, 30.0, 0.0, TAU, 48, Color(0.3, 0.8, 1.0), 2.0)
			draw_arc(player.global_position, 22.0, 0.0, TAU, 48, Color(1, 1, 1), 2.0)
			_cross(player.global_position, Color(1, 1, 1))
		if is_instance_valid(mouse):
			draw_arc(mouse.global_position, 16.0, 0.0, TAU, 32, Color(0.3, 1.0, 0.3), 2.0)
			_cross(mouse.global_position, Color(0.3, 1.0, 0.3))
			var a := mouse.attack
			if a and a.state == EnemyAttack.State.WINDUP:
				draw_arc(a.target_point, a.data.radius, 0.0, TAU, 64, Color(1.0, 0.9, 0.1), 3.0)
				_cross(a.target_point, Color(1.0, 0.9, 0.1))

	func _cross(p: Vector2, c: Color) -> void:
		draw_line(p + Vector2(-8, 0), p + Vector2(8, 0), c, 2.0)
		draw_line(p + Vector2(0, -8), p + Vector2(0, 8), c, 2.0)


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	_main = await ShotStage.open(self, &"chochungdo", &"shin_saimdang")
	for i in 30:
		await process_frame
	if _main.is_choosing():
		_main.seal_choice.pick(0)
	var player := _main.get_node("Player") as Player
	var spot := ShotStage.dark_spot(_main)
	var spawner := _main.get_node("EnemySpawner") as EnemySpawner
	var t_wait := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_wait < 3500:  # 물결 알림 띠가 지나가게
		player.global_position = spot
		for e in get_nodes_in_group(&"enemies"):
			(e as Node).queue_free()
		await process_frame
	spawner.process_mode = Node.PROCESS_MODE_DISABLED
	player.health.current = player.health.max
	for n in ["AutoAttack", "SkillCaster"]:  # 사임당이 들쥐를 먼저 잡지 않게 (맞는 것만 본다)
		var c := player.get_node_or_null(n)
		if c:
			c.process_mode = Node.PROCESS_MODE_DISABLED
	var mouse := spawner.spawn_at(load(MOUSE), spot + Vector2(320, -60))
	mouse.process_mode = Node.PROCESS_MODE_PAUSABLE  # 생성기는 멈췄어도 (새 적 안 나오게) 들쥐는 움직인다
	_overlay = Overlay.new()
	_overlay.mouse = mouse
	_overlay.player = player
	_overlay.z_index = 100
	player.get_parent().add_child(_overlay)
	var shots: Array[Image] = []
	var hp0 := player.health.current
	var t0 := Time.get_ticks_msec()
	var windup_at := -1.0
	var mid_taken := false
	var hurt := [false, 0, ""]
	player.hurt.connect(func(n: int) -> void:
		if not hurt[0]:
			hurt[0] = true
			hurt[1] = n
			hurt[2] = String(player.hit_log.last) if player.hit_log else "?")
	while Time.get_ticks_msec() - t0 < 8000 and is_instance_valid(mouse):
		player.global_position = spot
		player.set_move_input(Vector2.ZERO)
		_focus = (player.global_position + mouse.global_position) * 0.5 + Vector2(0, -40)
		await RenderingServer.frame_post_draw
		var now := (Time.get_ticks_msec() - t0) / 1000.0
		var a := mouse.attack
		if a and a.state == EnemyAttack.State.WINDUP and windup_at < 0.0:
			windup_at = now
			shots.append(_grab())
			print("MOUSE_HIT windup t=%.2f mouse↔hero %.0f px, circle center↔hero %.0f px, radius %.0f, windup %.2fs, tell_level %d" % [now,
				mouse.global_position.distance_to(player.global_position), a.target_point.distance_to(player.global_position), a.data.radius, a._windup_total, a.tell_level])
		elif windup_at >= 0.0 and not mid_taken and now - windup_at > a._windup_total * 0.6:
			mid_taken = true
			shots.append(_grab())
		if hurt[0]:
			shots.append(_grab())
			print("MOUSE_HIT hurt t=%.2f (windup+%.2fs) amount %d cause %s hp %d→%d mouse↔hero %.0f px, mouse state %d" % [now, now - windup_at, hurt[1], hurt[2],
				hp0, player.health.current, mouse.global_position.distance_to(player.global_position), a.state if a else -1])
			break
		await process_frame
	if shots.is_empty():
		print("MOUSE_HIT no windup/hurt in 8s")
	else:
		_join(shots).save_png(out)
	quit()


func _grab() -> Image:
	var img := root.get_texture().get_image()
	var px := Vector2(img.get_size()) / root.get_visible_rect().size
	var mid := _focus
	var scr := (root.get_canvas_transform() * mid) * px  # 영웅과 들쥐 사이를 가운데로
	var c := (Vector2i(scr) - CROP / 2).clamp(Vector2i.ZERO, img.get_size() - CROP)
	var r := img.get_region(Rect2i(c, CROP))
	r.convert(Image.FORMAT_RGBA8)
	return r


func _join(list: Array[Image]) -> Image:
	var w := CROP.x * list.size() + 8 * (list.size() - 1)
	var img := Image.create(w, CROP.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0))
	for i in list.size():
		img.blit_rect(list[i], Rect2i(Vector2i.ZERO, CROP), Vector2i(i * (CROP.x + 8), 0))
	return img
