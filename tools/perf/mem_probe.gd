extends SceneTree
## 한 판이 무엇을 메모리에 쥐는지 표로 (출시 점검 12-24, 4GB 폰 문턱 2.25GB). 창 모드 (텍스처가 실제로 올라가야 한다):
##   capture.yml -f script=res://tools/perf/mem_probe.gd -f args='{OUT}/mem hansan_1592:yi_sun_sin manju_north:gwanggaeto …'
## 판을 차례로 한 프로세스에서 연다 (앱에서 전장을 이어 하는 것과 같게): 뒤 판에 앞 판 것이 남으면 그대로 보인다.
## 판마다 <출력>_<번호>.csv (그림 한 장에 한 줄: 경로, 크기, 꼴, 밉, 바이트)와 요약 줄 [mem] 을 낸다.
## 엔진 수치(TEXTURE_MEM_USED)에서 파일 그림 합을 뺀 나머지 = 코드로 만든 그림 + 화면(SubViewport)·글자판.
## RssAnon: 소프트웨어 그리기라 텍스처도 이 프로세스 메모리에 있다 (폰의 Anonymous RSS와 같은 뜻, 값은 폰과 다름).

const SETTLE := 40
const IMG := ["png", "jpg", "jpeg", "webp", "svg"]
const OTHER := ["scn", "glb", "res", "tres", "tscn", "ogg", "wav", "ttf", "otf"]

var _paths := {"img": PackedStringArray(), "other": PackedStringArray()}


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	for top in ["res://assets", "res://data", "res://scenes"]:
		_scan(top)
	print("[mem] files img %d other %d" % [_paths["img"].size(), _paths["other"].size()])
	_line("start", {})
	await _unit_costs()
	GameSettings.settings_path = "user://mem_probe_%d.cfg" % OS.get_process_id()
	var i := 0
	for job in a.slice(1):
		i += 1
		await _stage(job.get_slice(":", 0), job.get_slice(":", 1), "%s_%02d" % [a[0], i])
	GameSettings.remove_save_files()
	quit()


## 엔진 수치가 무엇을 얼마로 세나: 압축 그림 한 장, 3D 화면 한 칸 (모자란 몫을 풀이하려고).
func _unit_costs() -> void:
	var v0 := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
	var t: Texture2D = load("res://assets/live3d/waegun_commander/albedo.png")
	var v1 := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
	print("[mem] unit 2048 압축 그림: 파일 셈 %.1f MB, 엔진 %.1f MB" % [_tex(t)["bytes"] / 1048576.0, (v1 - v0) / 1048576.0])
	print("[mem] unit msaa %s shadow %s" % [ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d"), SubViewport.new().positional_shadow_atlas_size])
	for v: Array in [[448, true, 0], [448, true, 1], [224, true, 0], [448, false, 0]]:  # [크기, 3D, 1 = 빛 하나 더]
		v0 = Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
		var vp := SubViewport.new()
		vp.size = Vector2i(v[0], v[0])
		vp.own_world_3d = true
		vp.disable_3d = not v[1]
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		if v[1]:
			var cam := Camera3D.new()
			vp.add_child(cam)
			if v[2] == 1:
				vp.add_child(DirectionalLight3D.new())
		root.add_child(vp)
		for i in 4:
			await process_frame
		print("[mem] unit 화면 %s: 엔진 %.2f MB" % [v, (Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) - v0) / 1048576.0])
		vp.free()
		await process_frame


func _stage(stage: String, hero: String, out: String) -> void:
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.opening_seen = true
	GameSettings.coach_seen = true
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.story_enabled = false
	GameSettings.hero_picked = true
	GameSettings.stage_picked = true
	GameSettings.want_stage_list = false
	GameSettings.hero_id = StringName(hero)
	GameSettings.stage_id = StringName(stage)
	GameSettings.heroes_all_open = true
	GameSettings.save_settings()
	var t0 := Time.get_ticks_msec()
	var st := load("res://data/stages/%s.tres" % stage)
	print("[mem] stage load %s %d ms" % [stage, Time.get_ticks_msec() - t0])
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	st = null
	for f in 10:
		await process_frame
	var player := main.get_node_or_null("Player")
	if player:
		player.call("grant_invulnerability", 600.0)
	var warm := 0
	while warm < 900 and _warming(main):  # 3D 몸 예열이 끝날 때까지 (대장·중장까지 다 올라온 뒤가 꼭대기)
		warm += 1
		await process_frame
	for f in SETTLE:
		await process_frame
	await RenderingServer.frame_post_draw
	_report("%s:%s" % [stage, hero], main, out, warm)
	if OS.get_environment("HH_MEM_APART") != "":
		await _take_apart(main)
	main.queue_free()
	for f in 4:
		await process_frame
	_line("after_free %s" % stage, {})
	if OS.get_environment("HH_MEM_AFTER") != "":
		_statics()


## 노드를 하나씩 지우며 그림 메모리가 얼마나 주는지 (파일 그림으로 풀이 안 되는 몫을 누가 쥐나).
func _take_apart(main: Node) -> void:
	paused = true
	var list: Array = []
	for n in main.get_children():
		for c in n.get_children():
			list.append(c)
		list.append(n)
	for n: Node in list:
		if not is_instance_valid(n):
			continue
		var v0 := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
		var what := "%s/%s (%s)" % [n.get_parent().name, n.name, n.get_class()]
		n.set_script(null)
		n.free()
		for f in 2:
			await process_frame
		var d := (v0 - Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)) / 1048576.0
		if absf(d) > 1.5:
			print("[mem] apart %7.1f MB %s" % [d, what])
	paused = false


func _warming(main: Node) -> bool:
	for n in main.get_children():
		if n.get_script() and String((n.get_script() as Script).resource_path).ends_with("live3d_warm_rig.gd"):
			return n.is_processing()
	return false


func _report(name: String, main: Node, out: String, warm: int) -> void:
	var rows: Array = []
	var by := {}
	var total := 0
	for p in _paths["img"]:
		if not ResourceLoader.has_cached(p):
			continue
		var t := load(p) as Texture2D
		if t == null:
			continue
		var r := _tex(t)
		rows.append([r["bytes"], p, r])
		total += r["bytes"]
		var g := _group(p)
		by[g] = int(by.get(g, 0)) + int(r["bytes"])
	rows.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	var f := FileAccess.open(out + "_tex.csv", FileAccess.WRITE)
	f.store_line("bytes,path,w,h,format,mips")
	for r in rows:
		f.store_line("%d,%s,%d,%d,%s,%s" % [r[0], r[1], r[2]["w"], r[2]["h"], r[2]["fmt"], r[2]["mips"]])
	f.close()
	var res := FileAccess.open(out + "_res.csv", FileAccess.WRITE)
	res.store_line("ext,path")
	var kinds := {}
	for p in _paths["other"]:
		if ResourceLoader.has_cached(p):
			res.store_line("%s,%s" % [p.get_extension(), p])
			kinds[p.get_extension()] = int(kinds.get(p.get_extension(), 0)) + 1
	res.close()
	var vp := 0
	var vps := 0
	for v in main.find_children("*", "SubViewport", true, false):
		vps += 1
		vp += (v as SubViewport).size.x * (v as SubViewport).size.y
	_nodes(main)
	_line("STAGE " + name, {"warm_frames": warm, "file_tex_mb": _mb(total), "file_tex_n": rows.size(), "viewports": vps,
		"viewport_mpx": snappedf(vp / 1.0e6, 0.01), "cached": kinds, "nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))})
	_statics()
	var gs := by.keys()
	gs.sort_custom(func(x: String, y: String) -> bool: return by[x] > by[y])
	for g in gs.slice(0, 40):
		print("[mem]   %8.1f MB  %s" % [by[g] / 1048576.0, g])


## 장면 노드(스크립트 변수·재질 값)가 쥔, 파일이 아닌 그림.
func _nodes(main: Node) -> void:
	print("[mem] rs_debug ", RenderingServer.has_method("texture_debug_usage"))
	var by := {}
	var seen_t := {}
	for n in [root] + root.find_children("*", "", true, false):
		var seen := {}
		var got := {}
		for p in n.get_property_list():
			if p["type"] in [TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY] and int(p["usage"]) & (PROPERTY_USAGE_STORAGE | PROPERTY_USAGE_SCRIPT_VARIABLE):
				_walk(n.get(p["name"]), seen, got, 0)
		for t: Texture2D in got.values():
			if (t.resource_path == "" or t.resource_path.contains("::")) and not seen_t.has(t.get_instance_id()):
				seen_t[t.get_instance_id()] = true
				var k := "%s %s" % [n.name, t.get_class()]
				by[k] = int(by.get(k, 0)) + int(_tex(t)["bytes"])
	var ks := by.keys()
	ks.sort_custom(func(x: String, y: String) -> bool: return by[x] > by[y])
	for k in ks.slice(0, 25):
		print("[mem] node %8.1f MB %s" % [by[k] / 1048576.0, k])


## 스크립트의 정적 변수가 쥔 그림 (파일 그림·코드로 만든 그림 따로): 장면을 내려도 남는 것.
func _statics() -> void:
	var rows: Array = []
	var re := RegEx.create_from_string("(?m)^static var (\\w+)")
	var all := {}
	for c in ProjectSettings.get_global_class_list() + [{"path": "res://scripts/art/live3d/live3d_warm_rig.gd"}, {"path": "res://scripts/art/live3d/live3d_library.gd"}]:
		var path := String(c["path"])
		if not path.begins_with("res://scripts/") or not ResourceLoader.has_cached(path):
			continue
		var sc := load(path) as Script
		for m in re.search_all(FileAccess.get_file_as_string(path)):
			var seen := {}
			var got := {}
			_walk(sc.get(m.get_string(1)), seen, got, 0)
			var files := 0
			var made := 0
			for t: Texture2D in got.values():
				all[t.get_instance_id()] = t
				if t.resource_path == "" or t.resource_path.contains("::"):
					made += int(_tex(t)["bytes"])
				else:
					files += int(_tex(t)["bytes"])
			if files + made > 524288:
				rows.append([files + made, "%s.%s" % [path.get_file(), m.get_string(1)], files, made, got.size()])
				if files + made > 20971520:
					var top := got.values()
					top.sort_custom(func(x: Texture2D, y: Texture2D) -> bool: return _tex(x)["bytes"] > _tex(y)["bytes"])
					print("[mem] top %s: %s" % [m.get_string(1), ", ".join(top.slice(0, 14).map(func(t: Texture2D) -> String: return "%s %.1f" % [t.resource_path.trim_prefix("res://assets/"), _tex(t)["bytes"] / 1048576.0]))])
	rows.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	for r in rows.slice(0, 40):
		print("[mem] static %8.1f MB (파일 %.1f, 만든 것 %.1f, %d장) %s" % [r[0] / 1048576.0, r[2] / 1048576.0, r[3] / 1048576.0, r[4], r[1]])
	var font := 0
	var sizes := {}
	for p in _paths["other"]:
		if p.get_extension() in ["ttf", "otf"] and ResourceLoader.has_cached(p):
			var ff := load(p) as FontFile
			for i in ff.get_cache_count():
				for sz in ff.get_size_cache_list(i):
					for k in ff.get_texture_count(i, sz):
						var im := ff.get_texture_image(i, sz, k)
						font += im.get_data_size() if im else 0
						sizes["%s i%d %d/%d" % [p.get_file().left(4), i, sz.x, sz.y]] = "%s %dx%d%s" % [sizes.get("%s i%d %d/%d" % [p.get_file().left(4), i, sz.x, sz.y], ""), im.get_width(), im.get_height(), "m" if im.has_mipmaps() else ""]
	print("[mem] font_atlas %.1f MB %s" % [font / 1048576.0, JSON.stringify(sizes)])


func _walk(v: Variant, seen: Dictionary, got: Dictionary, depth: int) -> void:
	if depth > 14 or (typeof(v) == TYPE_OBJECT and not is_instance_valid(v)):
		return
	if v is Array:
		for x in v:
			_walk(x, seen, got, depth + 1)
		return
	if v is Dictionary:
		for x in (v as Dictionary).values():
			_walk(x, seen, got, depth + 1)
		return
	if typeof(v) != TYPE_OBJECT or not is_instance_valid(v) or v is Script or v is Node:
		return
	var id := (v as Object).get_instance_id()
	if seen.has(id):
		return
	seen[id] = true
	if v is Texture2D and not (v is AtlasTexture) and not (v is ViewportTexture):
		got[id] = v
		return
	if not (v is Resource):
		return
	for p in (v as Object).get_property_list():
		if p["type"] in [TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY] and int(p["usage"]) & (PROPERTY_USAGE_STORAGE | PROPERTY_USAGE_SCRIPT_VARIABLE):
			_walk((v as Object).get(p["name"]), seen, got, depth + 1)


func _line(what: String, more: Dictionary) -> void:
	more["texture_mb"] = _mb(int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)))
	more["buffer_mb"] = _mb(int(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)))
	more["static_mb"] = _mb(int(Performance.get_monitor(Performance.MEMORY_STATIC)))
	var st := FileAccess.open("/proc/self/status", FileAccess.READ)
	if st:
		while not st.eof_reached():
			var l := st.get_line()
			if l == "":
				break
			if l.begins_with("RssAnon") or l.begins_with("VmSwap"):
				more[l.get_slice(":", 0)] = int(l.get_slice(":", 1).strip_edges().get_slice(" ", 0)) / 1024
	print("[mem] %s %s" % [what, JSON.stringify(more)])


## 그림 한 장이 GPU에서 차지하는 크기 (꼴·밉에서 셈). RGB8은 드라이버가 4바이트로 채우기도 한다 — 여기서는 3바이트.
func _tex(t: Texture2D) -> Dictionary:
	var img := t.get_image()
	if img == null:
		return {"bytes": t.get_width() * t.get_height() * 4, "w": t.get_width(), "h": t.get_height(), "fmt": "?", "mips": false}
	return {"bytes": img.get_data_size(), "w": img.get_width(), "h": img.get_height(), "fmt": _fmt(img), "mips": img.has_mipmaps()}


func _fmt(img: Image) -> String:
	return ("vram%d" if img.is_compressed() else "raw%d") % img.get_format()


func _group(p: String) -> String:
	return "/".join(p.trim_prefix("res://").split("/").slice(0, 3))


func _mb(b: int) -> float:
	return snappedf(b / 1048576.0, 0.1)


func _scan(dir: String) -> void:
	for f in DirAccess.get_files_at(dir):
		var ext := f.get_extension().to_lower()
		if ext in IMG:
			_paths["img"].append(dir.path_join(f))
		elif ext in OTHER:
			_paths["other"].append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_scan(dir.path_join(d))
