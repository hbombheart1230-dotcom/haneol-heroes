extends SceneTree
## 적장 (정예·중장·대장)의 화면에 그려진 몸 크기 재기 (30 "너무 뭉쳐서 싸워"): 진짜 판에 하나씩 세우고 네 쪽을 보게 해 그림의 알파를 읽는다.
## 줄: [cmd-width] <id> 등급 몸반지름 | 너비 가운데값·높이 가운데값·발 자리. 너비 = 몸통 너비 (세로로 높이의 CORE 몫 넘게 찬 칸의 폭 — 창끝·깃발은 뺌), 높이 = 그림 전체.
## godot --path . --resolution 330x587 -s res://tools/shots/commander_width.gd -- {OUT} [시작 번호] [끝 번호] [적 id들, 쉼표]

const CORE := 0.22
const DIR := "res://data/enemies/"


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_width_%d.cfg" % OS.get_process_id()
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	player.set_physics_process(false)
	var list: Array[EnemyData] = []
	for f in DirAccess.get_files_at(DIR):
		var d := load(DIR + f.trim_suffix(".remap")) as EnemyData if f.contains(".tres") else null
		if d and (d.is_boss or d.is_elite or d.boss_feel or d.super_armor) and d.sprite_sheet and (a.size() < 4 or String(d.id) in a[3].split(",")):
			list.append(d)
	var from := int(a[1]) if a.size() > 1 else 0
	var to := mini(int(a[2]) if a.size() > 2 else list.size(), list.size())
	var at := player.global_position
	for i in range(from, to):
		for c in sp.get_children():
			if c is Enemy:
				c.free()
		player.global_position = at + Vector2(0, 260)
		var e := sp.spawn_at(list[i], at)
		if e == null:
			continue
		if e.attack:
			e.attack.hold(9999.0)
		e.move_speed = 0.0
		var ws: Array[float] = []
		var hs: Array[float] = []
		var feet: Array[float] = []
		for dir: Vector2 in [Vector2.DOWN, Vector2.RIGHT, Vector2(1, -1), Vector2.UP]:
			player.global_position = at + dir.normalized() * 260.0
			for k in 30:
				await process_frame
			e.global_position = at
			await RenderingServer.frame_post_draw
			var r := _body(e.sprite)
			if r.size.x > 0.0:
				ws.append(r.size.x)
				hs.append(r.size.y)
				feet.append(r.end.y)
		ws.sort()
		hs.sort()
		feet.sort()
		if ws.is_empty():
			print("[cmd-width] %s none" % list[i].id)
			continue
		print("[cmd-width] %s %s r %.0f size %.2f | w %.0f h %.0f feet %.0f | all_w %s" % [list[i].id, "boss" if list[i].is_boss else ("mid" if list[i].boss_feel else "elite"),
			e.body_radius * e.size_mult, e.size_mult, ws[ws.size() / 2], hs[hs.size() / 2], feet[feet.size() / 2], str(ws.map(func(x: float) -> int: return roundi(x)))])
	quit()


## 그림 속 몸통 네모 (적 중심에서, 세계 px).
func _body(s: AnimatedSprite2D) -> Rect2:
	var t := s.sprite_frames.get_frame_texture(s.animation, s.frame) if s and s.sprite_frames else null
	var im := t.get_image() if t else null
	if im == null:
		return Rect2()
	if im.is_compressed():
		im.decompress()
	var u := im.get_used_rect()
	if u.size.y <= 0:
		return Rect2()
	var x0 := -1
	var x1 := -1
	for x in range(u.position.x, u.end.x):
		var n := 0
		for y in range(u.position.y, u.end.y, 2):
			n += int(im.get_pixel(x, y).a > 0.3)
		if n * 2 >= u.size.y * CORE:
			x0 = x if x0 < 0 else x0
			x1 = x
	if x0 < 0:
		return Rect2()
	var k := s.global_scale.abs()
	var mid := Vector2(im.get_size()) * 0.5
	return Rect2((Vector2(x0, u.position.y) - mid + s.offset) * k + s.position, Vector2(x1 - x0 + 1, u.size.y) * k)
