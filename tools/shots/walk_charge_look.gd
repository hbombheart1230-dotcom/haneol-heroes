extends SceneTree
## 걷기 기 표시 모양 미리보기 (W1 '걸음이 기를 채운다', 표시만 — 게임 코드 없음): 영웅이 오른쪽으로 1.6초 걷다 서고 왼쪽으로 걷는 동안
## 걸은 시간으로 기(0→1, 1초에 가득)를 채워 모양 하나를 영웅 발밑에 그린다. 4번 기 모으기의 붓 고리·마디와 헷갈리지 않게 고리는 안 쓴다.
##   pool : 발밑 먹 웅덩이가 번져 커지고, 가득 차면 한지색 윤이 돌며 잔물결.
##   brush: 몸 뒤로 붓 획 꼬리가 자라고, 가득 차면 끝이 한지색으로 빛남 (비백).
## godot --path . --resolution 720x1280 --fixed-fps 15 -s res://tools/shots/walk_charge_look.gd -- <출력 폴더> <pool|brush|none>

const STEP := 1.0 / 15.0
const PLAN := [[Vector2.RIGHT, 1.6], [Vector2.ZERO, 0.5], [Vector2.LEFT, 1.4], [Vector2.ZERO, 0.4]]
const INK := Color(0.08, 0.08, 0.1, 0.78)
const HANJI := Color(0.95, 0.91, 0.8, 0.95)


class Look extends Node2D:
	var kind := "pool"
	var k := 0.0
	var dir := Vector2.RIGHT
	var t := 0.0

	func _draw() -> void:
		var full := k >= 1.0
		var foot := Vector2(0, 26)
		if kind == "pool":
			var r := lerpf(10.0, 46.0, k)
			draw_set_transform(foot, 0.0, Vector2(1.0, 0.42))
			draw_circle(Vector2.ZERO, r, INK)
			if full:  # 한지색 윤 + 잔물결
				draw_circle(Vector2(-r * 0.25, -r * 0.2), r * 0.35, Color(HANJI, 0.55 + 0.25 * sin(t * 9.0)))
				var ripple := fmod(t * 1.6, 1.0)
				draw_arc(Vector2.ZERO, r * (1.0 + ripple * 0.6), 0.0, TAU, 40, Color(INK, 0.6 * (1.0 - ripple)), 3.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		elif kind == "brush":
			var len := lerpf(14.0, 110.0, k)
			var w := lerpf(4.0, 16.0, k)
			var a := foot - dir * 8.0
			var b := a - dir * len
			draw_line(a, b, INK, w)
			draw_circle(b, w * 0.5, INK)
			if full:  # 끝이 한지색 비백
				var tip := a.lerp(b, 0.35)
				draw_line(a, tip, Color(HANJI, 0.7 + 0.25 * sin(t * 10.0)), w * 0.45)


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var kind: String = args[1] if args.size() > 1 else "pool"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	var look := Look.new()
	look.kind = kind
	player.add_child(look)
	player.move_child(look, 0)  # 영웅 그림(PlayerView)보다 먼저 = 몸 아래, 바닥보다는 위 (z -1은 바닥 밑으로 들어가 안 보였다)
	var times := PackedStringArray()
	var now := 0.0
	var n := 0
	var seg_end := 0.0
	for seg in PLAN:
		seg_end += seg[1]
		var dir: Vector2 = seg[0]
		while now < seg_end:
			player.set_move_input(dir)
			await process_frame
			now += STEP
			var walking := player.walk_velocity().length() > player.move_speed * 0.1 and not player.is_dashing()
			look.k = clampf(look.k + STEP * (1.0 if walking else -0.5), 0.0, 1.0)  # 1초 걸으면 가득, 서 있으면 2초에 빠짐
			if player.walk_velocity().length() > 1.0:
				look.dir = player.walk_velocity().normalized()
			look.t = now
			look.visible = kind != "none"
			look.queue_redraw()
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.resize(img.get_width() / 2, img.get_height() / 2)
			img.save_png(out + "/f_%03d.png" % n)
			times.append("%d" % int(now * 1000.0))
			n += 1
	FileAccess.open(out + "/times.txt", FileAccess.WRITE).store_string("\n".join(times))
	print("[walk-charge-look] %s frames %d" % [kind, n])
	quit()
