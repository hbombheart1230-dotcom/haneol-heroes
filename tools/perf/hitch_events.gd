extends SceneTree
## 끊김 근본 원인 잡기: ms가 아니라 '사건'을 센다 (기기와 상관없이 PC·클라우드가 같게 나온다).
## 실제 main 한 판 (물결 + 우두머리)을 봇이 굴리며 프레임마다 한 줄 적는다. 봇: 평타 연타 + 기술 네 개를 돌려 쓰기
## + 적이 나오면 0.8초 뒤 처치 + 주기적으로 한꺼번에 처치 (--mass).
## godot --path . --resolution 720x1280 -s res://tools/perf/hitch_events.gd -- <무대 id> <영웅 id> [--mass=초] [--max=초]
## 결과 줄 (싸우기 시작한 뒤만 판 안 사건으로 센다):
##   HERO <영웅 id> STAGE <무대 id>
##   F <프레임> <ms> draw <그리기 호출> prim <도형 수> nodes <노드 수> add <새 노드> rem <지운 노드> proc <ms> phys <ms> ev <사건;...>
##   사건: L:<경로> = 판 시작 때 없던 자원을 새로 불러옴 (load), B:<경로> = 뒤(스레드)에서 미리 읽은 것 (멈칫 아님, 상한에 안 센다), S:<셰이더 또는 혼합> = 처음 쓰이는 셰이더·혼합 방식 (짐작: 파이프라인 첫 컴파일)
##   EVENT_PHASE <이름> <프레임>: 물결·우두머리 등 장면 표시
##   --speed=<배>: 한 판을 빨리 (Engine.time_scale; 사건 세기용이라 ms는 의미 없음. 클라우드에서 우두머리까지 닿게 3~4)
##   --attr=<호출 수>: 그리기 호출이 그 수 이상인 프레임에서 트리를 멈추고 묶음(위 자식·효과 층·클래스)을 하나씩 숨겨 어느 묶음이 몇 호출을 내는지 ATTR 줄로 (최대 4번)
## 분석: python tools/perf/hitch_events_report.py <로그>

const LOAD_DIRS := ["res://assets", "res://data", "res://scenes", "res://scripts", "res://shaders"]
const LOAD_EXT := ["gd", "tscn", "scn", "tres", "res", "png", "webp", "jpg", "ogg", "wav", "mp3", "ttf", "otf", "gdshader", "svg"]
const SLOTS := [SkillCaster.Slot.DASH, SkillCaster.Slot.CHARGE, SkillCaster.Slot.COUNTER, SkillCaster.Slot.TAP]

var main: Node
var _paths: Array[String] = []
var _seen_shader := {}
var _adds := 0
var _rems := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := Array(OS.get_cmdline_user_args())
	var pos := args.filter(func(a: String) -> bool: return not a.begins_with("--"))
	var stage := StringName(pos[0] if pos.size() > 0 else "hansan_1592")
	var hero := StringName(pos[1] if pos.size() > 1 else "yi_sun_sin")
	var mass_every := _opt(args, "--mass=", 12.0)
	var attr_thr := int(_opt(args, "--attr=", 0.0))
	var speed := _opt(args, "--speed=", 1.0)
	var last_attr := -9999
	var attr_n := 0
	var max_sec := _opt(args, "--max=", 420.0)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	ShotStage.skip_menus(stage, hero)
	GameSettings.save_settings(GameSettings.settings_path)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_scan_materials()  # 예열 층(FxWarmupLayer)의 재질 갈래는 처음 두어 프레임만 그려서 곧바로 보아야 데운 셰이더를 '이미 씀'으로 센다
	node_added.connect(func(_n: Node) -> void: _adds += 1)
	node_removed.connect(func(_n: Node) -> void: _rems += 1)
	for i in 10:
		await process_frame
		_scan_materials()  # 예열(begin_run)은 몇 프레임 뒤에 돌고 재질 갈래는 두어 프레임만 그린다 (글 묶음은 더 오래)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	print("HERO %s STAGE %s" % [player.hero.id if player.get("hero") and player.hero else "?", stage])
	var boss_t := -1.0
	sp.boss_spawned.connect(func(_b: Enemy) -> void:
		boss_t = _now()
		print("EVENT_PHASE boss %d" % _frame_no))
	sp.wave_announce.connect(func(i: int, elite: bool) -> void: print("EVENT_PHASE wave%d%s %d" % [i + 1, "e" if elite else "", _frame_no]))
	sp.child_entered_tree.connect(func(n: Node) -> void:
		if n is Enemy:
			var id := n.get_instance_id()
			create_timer(0.8, false).timeout.connect(func() -> void:
				var en := instance_from_id(id) as Enemy
				if en and en.health and not en.health.is_dead() and not (en.data and en.data.is_boss):
					en.health.kill()))
	await _wait(3.2)
	player.grant_invulnerability(9999.0)
	print("WARMUP ms %.1f lazy_ms %.1f %s lazy %d" % [FxWarmup.last_ms, FxWarmup.lazy_ms, FxWarmup.last_counts, FxWarmup.lazy_paths().size()])
	_collect_paths()
	_snapshot_cache()  # 여기까지 불러온 것은 기준선, 그 뒤 새로 불러오는 것이 '판 안 load'
	_scan_materials()
	print("EVENT_PHASE fight_start %d paths %d shaders %d" % [_frame_no, _paths.size(), _seen_shader.size()])
	Engine.time_scale = speed
	var hops: Array = main.find_children("*", "Node", false, false).filter(func(n: Node) -> bool: return n is ZoneHop)
	var zh: ZoneHop = hops.front() if not hops.is_empty() else null
	_zh = zh
	var zstate := -1
	var await_t := 0.0
	var dashed := false
	var tap := 0.0
	var skill := 0.0
	var si := 0
	var mass := mass_every
	var t0 := _now()
	var last := Time.get_ticks_usec()
	while _now() - t0 < max_sec:
		await process_frame
		var nowu := Time.get_ticks_usec()
		var ms := (nowu - last) / 1000.0
		last = nowu
		_frame_no += 1
		var sc = main.get("seal_choice")
		if sc and sc.is_open():
			sc.pick(0)
		tap -= 1.0 / 60.0
		skill -= 1.0 / 60.0
		mass -= 1.0 / 60.0
		if tap <= 0.0:
			tap = 0.25
			if not zh or zh.state == ZoneHop.State.FIGHT:
				caster.combo_tap()
		if skill <= 0.0 and (not zh or zh.state == ZoneHop.State.FIGHT):
			skill = 1.4
			var slot: SkillCaster.Slot = SLOTS[si % SLOTS.size()]
			si += 1
			caster.reset_cooldown(slot)
			caster.aim.active = true
			caster.aim.dir = player.facing if player.facing != Vector2.ZERO else Vector2.UP
			caster.cast(slot, 1.0)
		if mass <= 0.0 and mass_every > 0.0:
			mass = mass_every
			var killed := 0
			for c in sp.get_children():
				if c is Enemy and (c as Enemy).health and not (c as Enemy).health.is_dead() and not ((c as Enemy).data and (c as Enemy).data.is_boss):
					(c as Enemy).health.kill()
					killed += 1
			print("EVENT_PHASE masskill %d n %d" % [_frame_no, killed])
		if zh:  # 구역 넘기: 화살이 뜨면 1.6초 뒤 그쪽(난간 자리)으로 내닫는다 (zone_hop_shot과 같은 봇)
			if zh.state != zstate:
				zstate = zh.state
				print("EVENT_PHASE hop_%s %d" % [ZoneHop.State.keys()[zstate], _frame_no])
				await_t = _now()
				dashed = false
			if zstate == ZoneHop.State.AWAIT and not dashed and not main.is_choosing() and _now() - await_t > 1.6:
				var rail := zh.plan.nearest_exit(player.global_position)
				if rail != Vector2.INF:
					ShotStage.move_hero(main, rail - zh.plan.zone().exit_dir * 240.0)
				dashed = player.request_dash((rail - player.global_position).normalized() if rail != Vector2.INF else zh.plan.zone().exit_dir)
		var ev: Array[String] = _events()
		print("F %d %.1f draw %d prim %d nodes %d add %d rem %d proc %.1f phys %.1f ts %.2f ev %s" % [_frame_no, ms,
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
			int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), _adds, _rems,
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Engine.time_scale,
			";".join(ev) if not ev.is_empty() else "-"])
		_adds = 0
		_rems = 0
		var dnow := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		if attr_thr > 0 and dnow >= attr_thr and _frame_no - last_attr > 400 and attr_n < 4:
			last_attr = _frame_no
			attr_n += 1
			await _attribute(dnow)
			last = Time.get_ticks_usec()  # 멈춰 가른 시간이 다음 프레임 ms에 섞이지 않게
		if boss_t > 0.0 and _now() - boss_t > 45.0:
			break
	print("END frames %d" % _frame_no)
	quit()


var _frame_no := 0
var _zh: ZoneHop
const CLASSES := ["CPUParticles2D", "GPUParticles2D", "Line2D", "Polygon2D", "Label", "Sprite2D", "AnimatedSprite2D", "MeshInstance2D", "TextureRect", "Control"]


func _draws() -> int:
	return int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))


func _two() -> void:
	await process_frame
	await process_frame


## 트리를 멈추고 묶음을 하나씩 숨겨 두 프레임 뒤 줄어든 호출 수 = 그 묶음이 낸 호출 수.
func _attribute(now: int) -> void:
	paused = true
	await _two()
	var full := _draws()
	var line := "ATTR frame %d now %d full %d |" % [_frame_no, now, full]
	for c in main.get_children():
		line += await _probe([c], "top:" + c.name, full)
		for cc in c.get_children():
			if cc.get_child_count() > 8:
				line += await _probe([cc], "sub:%s/%s(%d)" % [c.name, cc.name, cc.get_child_count()], full)
	var fx := main.get_node_or_null("FxLayer")
	if fx:
		for c in fx.get_children():
			line += await _probe([c], "fx:%s(%d)" % [c.name, c.get_child_count()], full)
	for cls in CLASSES:
		var arr: Array = []
		for nd in main.find_children("*", cls, true, false):
			if (nd as CanvasItem).visible:
				arr.append(nd)
		if not arr.is_empty():
			line += await _probe(arr, "%s(%d)" % [cls, arr.size()], full)
	var groups := {}
	for nd in main.find_children("*", "CanvasItem", true, false):
		var sc: Script = nd.get_script()
		var k: String = String(sc.get_global_name()) if sc else ""
		if k != "" and (nd as CanvasItem).visible:
			if not groups.has(k):
				groups[k] = []
			groups[k].append(nd)
	for k in groups:
		if (groups[k] as Array).size() >= 2:
			line += await _probe(groups[k], "cls:%s(%d)" % [k, (groups[k] as Array).size()], full)
	print(line)
	paused = false


func _probe(nodes: Array, label: String, full: int) -> String:
	var was: Array[bool] = []
	for n in nodes:
		was.append((n as CanvasItem).visible if n is CanvasItem else false)
		if n is CanvasItem:
			(n as CanvasItem).visible = false
	await _two()
	var d := _draws()
	for i in nodes.size():
		if nodes[i] is CanvasItem:
			(nodes[i] as CanvasItem).visible = was[i]
	return "" if full - d < 4 else " %s=%d" % [label, full - d]


func _opt(args: Array, key: String, d: float) -> float:
	for a in args:
		if String(a).begins_with(key):
			return float(String(a).trim_prefix(key))
	return d


## 판 안에서 새로 일어난 사건: 처음 불러온 자원, 처음 쓰이는 셰이더·혼합.
func _events() -> Array[String]:
	var out: Array[String] = []
	var still: Array[String] = []
	for p in _paths:
		if ResourceLoader.has_cached(p):
			var bg: bool = (_zh != null and _zh.preload_tex.pending().has(p)) or EnemySprite3D.warmed().has(p)
			out.append(("B:" if bg else "L:") + p)
		else:
			still.append(p)
	if out.size() > 0:
		_paths = still
	for k in _scan_materials():
		out.append("S:" + k)
	return out


func _scan_materials() -> Array[String]:
	var fresh: Array[String] = []
	for n in root.find_children("*", "CanvasItem", true, false):
		var m: Material = (n as CanvasItem).material
		if m == null:
			continue
		var k := ""
		if m is ShaderMaterial and (m as ShaderMaterial).shader:
			var sh := (m as ShaderMaterial).shader
			k = sh.resource_path if sh.resource_path != "" else "shader#%d" % sh.get_rid().get_id()
		elif m is CanvasItemMaterial:
			k = "blend%d" % (m as CanvasItemMaterial).blend_mode
		if k != "" and not _seen_shader.has(k):
			_seen_shader[k] = true
			fresh.append(k)
	return fresh


func _snapshot_cache() -> void:
	var rest: Array[String] = []
	for p in _paths:
		if not ResourceLoader.has_cached(p):
			rest.append(p)
	_paths = rest


func _collect_paths() -> void:
	_paths.clear()
	for d in LOAD_DIRS:
		_walk(d)


func _walk(dir: String) -> void:
	for f in DirAccess.get_files_at(dir):
		if LOAD_EXT.has(f.get_extension()):
			_paths.append(dir.path_join(f))
	for sub in DirAccess.get_directories_at(dir):
		_walk(dir.path_join(sub))


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _wait(sec: float) -> void:
	var t := 0.0
	while t < sec:
		await process_frame
		_scan_materials()  # 판 시작 예열이 쓰는 셰이더도 '이미 쓴 것'으로 센다 (예열이 막는 것이 맞는지 보려고)
		t += 1.0 / 60.0
