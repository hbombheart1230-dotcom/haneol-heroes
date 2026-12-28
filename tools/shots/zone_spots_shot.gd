extends SceneTree
## 구역 걷는 끝 정지 그림 (37): 전장의 구역 겉모습에서 영웅을 가장 꺾인 두 모서리 안쪽(또는 준 자리)에 세워 한 장씩, 그리기 호출도 센다. 전·후 가지에서 같은 자리.
## godot --path . --resolution 540x960 -s res://tools/shots/zone_spots_shot.gd -- <출력 폴더> <무대:구역[:x:y]>...   (구역 0부터)
## 줄: ZSPOT <무대> z<n> <자리> draws <n>

const IN := 150.0  # 모서리에서 전장 안쪽으로


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	var main: Node = null
	var now := ""
	for i in range(1, a.size()):
		var w := a[i].split(":")
		if w[0] != now:
			if main:
				main.queue_free()
				await process_frame
			now = w[0]
			GameSettings.settings_path = OS.get_user_data_dir() + "/probe_%d_%d.cfg" % [OS.get_process_id(), i]  # 전장마다 새 저장: 같은 파일이면 main이 저장된 첫 전장으로 되돌린다
			main = await ShotStage.open(self, StringName(now), &"gwanggaeto")
			for k in 60:
				await process_frame
				_calm(main)
		var st := load("res://data/stages/%s.tres" % now) as StageTheme
		var z: ZoneData = st.zones[int(w[1])]
		ZoneLook.apply(main.get_node("Arena") as Arena, z, st)
		var spots: Array[Vector2] = []
		if w.size() > 3:
			spots.append(Vector2(float(w[2]), float(w[3])))
		else:
			spots = corners(z.walk_area if z.walk_area.size() >= 3 else st.walk_area)
		for n in spots.size():
			ShotStage.move_hero(main, spots[n])
			for k in 40:
				await process_frame
				_calm(main)
			await RenderingServer.frame_post_draw
			var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			root.get_texture().get_image().save_jpg("%s/%s_z%s_%d.jpg" % [a[0], now, w[1], n], 0.88)
			print("ZSPOT %s z%s %s draws %d" % [now, w[1], spots[n], draws])
	quit()


func _calm(main: Node) -> void:
	paused = false
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	for e in sp.get_children():
		if e is Enemy:
			e.free()
	(main.get_node("Player") as Player).grant_invulnerability(9999.0)


## 가장 많이 꺾인 두 모서리의 안쪽 (서로 떨어진 것).
static func corners(poly: PackedVector2Array) -> Array[Vector2]:
	var mid := Vector2.ZERO
	for p in poly:
		mid += p / poly.size()
	var list: Array = []
	for i in poly.size():
		var u := (poly[i] - poly[i - 1]).normalized()
		var v := (poly[(i + 1) % poly.size()] - poly[i]).normalized()
		list.append([absf(u.angle_to(v)), poly[i] + (mid - poly[i]).normalized() * IN])
	list.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	var out: Array[Vector2] = []
	for c: Array in list:
		if out.is_empty() or out[0].distance_to(c[1]) > 700.0:
			out.append(c[1])
		if out.size() == 2:
			break
	return out
