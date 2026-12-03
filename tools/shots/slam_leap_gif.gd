extends SceneTree
## 내려치기 뛰어들기 전후 움짤 (사용자 2026-12-03 안 '가'): 영웅은 가만히, 졸병 하나가 다가와 내려친다 (진짜 main.tscn, 겹침 그림 없음).
## godot --path . -s res://tools/shots/slam_leap_gif.gd -- <mouse|soldier> <out_dir>
## mouse = 초충도·사임당·수박 들쥐, soldier = 경복궁·세종·여진 졸병 (왜군 졸병은 찌르기라 해당 없음). 프레임 f_000.png…와 times.txt ("ms 공격상태").
## 끝에 "SLAM_LEAP kind=… strike_dist=…" (친 순간 졸병↔영웅 거리, 여러 번이면 모두).

const CASES := {
	"mouse": [&"chochungdo", &"shin_saimdang", "res://data/enemies/cc_mouse.tres"],
	"soldier": [&"gyeongbokgung_1433", &"sejong", "res://data/enemies/jurchen_soldier.tres"],
}
const CROP := Vector2i(520, 560)

var _focus := Vector2.ZERO


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var kind: String = args[0]
	var out: String = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	var c: Array = CASES[kind]
	var main: Node = await ShotStage.open(self, c[0], c[1])
	for i in 30:
		await process_frame
	if main.is_choosing():
		main.seal_choice.pick(0)
	var player := main.get_node("Player") as Player
	var spot := ShotStage.dark_spot(main)
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var t_wait := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_wait < 3500:  # 물결 알림 띠가 지나가게
		player.global_position = spot
		for e in get_nodes_in_group(&"enemies"):
			(e as Node).queue_free()
		await process_frame
	spawner.process_mode = Node.PROCESS_MODE_DISABLED
	for n in ["AutoAttack", "SkillCaster"]:  # 영웅이 졸병을 먼저 잡지 않게
		var cn := player.get_node_or_null(n)
		if cn:
			cn.process_mode = Node.PROCESS_MODE_DISABLED
	var e := spawner.spawn_at(load(c[2]), spot + Vector2(300, -80))
	e.process_mode = Node.PROCESS_MODE_PAUSABLE
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var dists := PackedStringArray()
	var prev := -1
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 4200 and is_instance_valid(e):
		player.global_position = spot
		player.health.current = player.health.max  # 쓰러지지 않게 (맞음 반응은 그대로)
		_focus = (player.global_position + e.global_position) * 0.5 + Vector2(0, -50)
		await RenderingServer.frame_post_draw
		var st: int = e.attack.state if e.attack else -1
		if prev == EnemyAttack.State.WINDUP and st != EnemyAttack.State.WINDUP:
			dists.append("%.0f" % e.global_position.distance_to(player.global_position))
		prev = st
		if shots.size() % 1 == 0:
			shots.append(_grab())
			lines.append("%d %d" % [Time.get_ticks_msec() - t0, st])
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	print("SLAM_LEAP kind=%s frames=%d strike_dist=%s" % [kind, shots.size(), ",".join(dists)])
	quit()


func _grab() -> Image:
	var img := root.get_texture().get_image()
	var px := Vector2(img.get_size()) / root.get_visible_rect().size
	var scr := (root.get_canvas_transform() * _focus) * px
	var c := (Vector2i(scr) - CROP / 2).clamp(Vector2i.ZERO, img.get_size() - CROP)
	var r := img.get_region(Rect2i(c, CROP))
	r.resize(CROP.x / 2, CROP.y / 2, Image.INTERPOLATE_BILINEAR)
	r.convert(Image.FORMAT_RGBA8)
	return r
