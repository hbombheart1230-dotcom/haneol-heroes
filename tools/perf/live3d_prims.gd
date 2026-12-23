extends SceneTree
## 실시간 3D 모델이 한 프레임 조각 수(primitives)에 얼마나 드는지 (12-23, S20 소다 광폭 34~54만).
## table: data/live3d 설정마다 삼각형·꼭짓점·화면 칸·한 번 그릴 때 조각 수·화면 키(px, 쉬는 자세 — S20은 720폭의 두 배)
##   godot --path . --resolution 720x1280 -s res://tools/perf/live3d_prims.gd -- table
## scene: 실제 main에서 정한 정예들(g:) 또는 대장(boss|frenzy)을 세우고, 여러 때에 멈춰 모델을 하나씩 숨기며 전체 조각 수를 잰다
##   … -- scene <전장> <영웅> <g:정예+정예+정예|boss|frenzy>
## 결과 줄: L3TAB … / L3TOT 전체·모두 숨김 / L3HIDE 모델마다 줄어든 수 / L3RUN 프레임 평균·최대

const Rig := preload("res://scripts/art/live3d/live3d_rig.gd")


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	GameSettings.settings_path = OS.get_user_data_dir() + "/l3prims_%d.cfg" % OS.get_process_id()
	seed(7)
	if a[0] == "table":
		await _table()
	else:
		await _scene(StringName(a[1]), StringName(a[2]), a[3])
	quit()


static func total() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)


## 메시 삼각형·꼭짓점 (모델 안 전부).
static func tris(model: Node) -> Vector2i:
	var out := Vector2i.ZERO
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var m := (n as MeshInstance3D).mesh
		for s in (m.get_surface_count() if m else 0):
			var arr := m.surface_get_arrays(s)
			var verts := (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			out += Vector2i((arr[Mesh.ARRAY_INDEX].size() if arr[Mesh.ARRAY_INDEX] else verts) / 3, verts)
	return out


## 지금 그리는 리그들 (숨긴 예열 리그 제외).
static func rigs(root: Node) -> Array:
	return root.find_children("*", "", true, false).filter(func(n: Node) -> bool:
		return n.get_script() == Rig and n.viewport and not n.parked() and n.viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS)


## 리그 화면들이 스스로 센 조각 수 (3D 몸 + 그림자).
static func rig_prims(list: Array) -> int:
	var sum := 0
	for r in list:
		for t in [Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_TYPE_SHADOW]:
			sum += r.viewport.get_render_info(t, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	return sum


func _settle(n: int = 3) -> void:
	for i in n:
		await RenderingServer.frame_post_draw


func _table() -> void:
	await _settle(5)
	var base := total()
	for f in DirAccess.get_files_at("res://data/live3d"):
		var id := f.trim_suffix(".remap").trim_suffix(".tres")
		var d := load("res://data/live3d/%s.tres" % id) as Live3DHeroData
		if d == null or not ResourceLoader.exists(d.model_path):
			continue
		var scale := 1.0
		var ed: EnemyData = null
		if ResourceLoader.exists("res://data/enemies/%s.tres" % id):
			ed = load("res://data/enemies/%s.tres" % id) as EnemyData
			d = EnemySprite3D.live_data(ed) if EnemySprite3D.live_data(ed) else d
			scale = ed.sprite_scale
		var r := Rig.new()
		root.add_child(r)
		r.setup(d, {})
		await _settle(4)
		var cost := total() - base
		var img: Image = r.viewport.get_texture().get_image()
		var box := img.get_used_rect()
		var t := tris(r.pivot)
		print("L3TAB %s model %s kind %s tris %d verts %d view %d prims %d times %.2f shadow %d body_px %d screen_px720 %.0f" % [id,
			d.model_path.get_base_dir().get_file(), "enemy" if ed else "other", t.x, t.y, r.viewport.size.x, cost, float(cost) / maxf(t.x, 1.0),
			r.viewport.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
			box.size.y, box.size.y / d.render_scale * scale])
		r.free()
		await _settle(2)


func _scene(stage: StringName, hero: StringName, what: String) -> void:
	var main: Node = await ShotStage.open(self, stage, hero)
	for i in 200:  # 무대 제목 띠 + 예열
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	var spot := player.global_position
	var boss: Enemy = null
	sp.active = true
	if what.begins_with("g:"):  # 정한 정예들을 함께
		sp.waves.phase = WaveRunner.Phase.BOSS
		var ids := what.substr(2).split("+")
		for k in ids.size():
			sp.spawn_elite(spot + Vector2(-120 + 120 * k, -220), load("res://data/enemies/%s.tres" % ids[k]) as EnemyData)
	else:
		sp.waves.phase = WaveRunner.Phase.BOSS
		for c in sp.breather.get_connections():
			sp.breather.disconnect(c["callable"])
		boss = sp.spawn_boss()
		boss.global_position = spot + Vector2(0, -200)
	var all: Array = []
	var mine: Array = []
	for i in 1500:
		await RenderingServer.frame_post_draw
		if player.global_position.distance_to(spot) > 60.0 and not player.is_dashing():
			ShotStage.move_hero(main, spot)
		if i == 150 and what == "frenzy" and is_instance_valid(boss):
			boss.health.current = int(boss.health.max * 0.09)
			BossPhases.on_damaged(boss)
		if i >= 300:
			all.append(total())
			mine.append(rig_prims(rigs(root)))
		if i in [420, 900, 1400]:
			await _hide_each(main, i)
	print("L3RUN %s %s frames %d total_avg %d total_max %d models_avg %d models_max %d" % [stage, what, all.size(),
		_avg(all), all.max(), _avg(mine), mine.max()])


## 멈춘 화면에서: 모델을 하나씩 숨겨 준 만큼 + 전부 숨긴 나머지.
func _hide_each(main: Node, at: int) -> void:
	paused = true
	await _settle()
	var full := total()
	var list := rigs(root)
	print("L3TOT frame %d total %d rigs %d rig_sum %d calls %d" % [at, full, list.size(), rig_prims(list),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	for r in list:
		r.pivot.visible = false
		await _settle()
		var who: Node = r.get_parent()
		var sprite := who.get("sprite") as Node2D if who is Enemy else null
		var px := 0.0
		if sprite:
			px = r.viewport.size.y * sprite.global_scale.y * main.get_viewport().get_canvas_transform().get_scale().y
		print("L3HIDE frame %d model %s who %s tris %d drop %d view %d view_on_screen720 %.0f" % [at, r.data.model_path.get_base_dir().get_file(),
			String((who as Enemy).data.id) if who is Enemy else String(who.name), tris(r.pivot).x, full - total(), r.viewport.size.x, px])
		r.pivot.visible = true
	for r in list:
		r.pivot.visible = false
	await _settle()
	print("L3TOT frame %d all_hidden %d" % [at, total()])
	for r in list:
		r.pivot.visible = true
	await _settle()
	print("L3TOT frame %d again %d" % [at, total()])
	paused = false


static func _avg(l: Array) -> int:
	return int(l.reduce(func(s: int, v: int) -> int: return s + v, 0) / maxi(l.size(), 1))
