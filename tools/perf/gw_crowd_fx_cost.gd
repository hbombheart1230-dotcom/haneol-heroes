extends SceneTree
## 광개토 새 효과의 무리 속 비용 (12-18 S20 벤치: 만주 적 20+에서 20.12 새 효과가 50ms+ 프레임 2배).
## 만주에서 영웅 둘레 적 N마리(안 죽음)를 두고 탭 연타(4타마다 뇌진격) + 내닫기·반격·기 모으기를 섞어 쓰며,
## 스위치 조합마다 프레임별 그리기 호출과 효과 노드 수·덮는 넓이(화면 비율)·동시 겹침을 센다.
## godot --path . --resolution 720x1280 -s res://tools/perf/gw_crowd_fx_cost.gd [-- 적수=24 단계=0,9 프레임=600]
## 줄: GWCROWD <조합> lv <n> draws avg/p95/max | flip alive avg/max area avg/max | top: <스크립트>=<평균>/<최대> ...
##     GWFLIP <조합> lv <n> <여러 장 이름> 동시 최대 <n> 넓이 최대 <화면 비율>

const STAGE := &"manchuria_395"
const ENEMIES := ["res://data/enemies/yodong_soldier.tres", "res://data/enemies/jurchen_horn.tres"]
## [이름, {스위치 id: 차례}] — 차례 0 = 새로, 1 = 지금 (여러 장 효과 · 광개토 효과).
const COMBOS := [
	["v2012", {&"fx_flipbook": 0, &"gw_fx": 0, &"gw_seal": 2}],  # 20.12처럼 옥쇄 여러 장도 켬
	["new_all", {&"fx_flipbook": 0, &"gw_fx": 0}],
	["flip_off", {&"fx_flipbook": 1, &"gw_fx": 0}],
	["gwfx_now", {&"fx_flipbook": 0, &"gw_fx": 1}],
	["all_now", {&"fx_flipbook": 1, &"gw_fx": 1}],
]

var main: Node
var player: Player
var caster: SkillCaster
var spawner: EnemySpawner
var screen_area := 720.0 * 1280.0


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var count := int(args[0]) if args.size() > 0 else 24
	var levels := (args[1] if args.size() > 1 else "0,9").split(",")
	var frames := int(args[2]) if args.size() > 2 else 600
	var only := args[3].split(",") if args.size() > 3 else PackedStringArray()
	GameSettings.settings_path = OS.get_user_data_dir() + "/gw_crowd_settings.cfg"
	GameSettings.hero_stages = {}
	ShotStage.skip_menus(STAGE, &"gwanggaeto")
	GameSettings.save_settings(GameSettings.settings_path)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	main = await ShotStage.open(self, STAGE, &"gwanggaeto")
	player = main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	caster = player.get_node("SkillCaster") as SkillCaster
	spawner = main.get_node("EnemySpawner") as EnemySpawner
	spawner.max_alive = 999
	spawner.waves.phase = WaveRunner.Phase.BOSS
	RenderingServer.viewport_set_measure_render_time(root.get_viewport().get_viewport_rid(), true)
	screen_area = float(root.get_visible_rect().size.x * root.get_visible_rect().size.y)
	SkillGrowthData.top_open = true
	await _physics(120)
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 200)
	for lv_s in levels:
		for combo in COMBOS:
			if not only.is_empty() and not only.has(combo[0]):
				continue
			for id in combo[1]:
				TestToggles.force(id, combo[1][id])
			for s in [SkillCaster.Slot.TAP, SkillCaster.Slot.DASH, SkillCaster.Slot.CHARGE, SkillCaster.Slot.COUNTER]:
				var d := caster.def_of(s)
				if d:
					d.vfx_level = int(lv_s)
			ShotStage.move_hero(main, spot)
			_crowd(spot, count)
			await _physics(60)
			await _measure(String(combo[0]), int(lv_s), frames)
			GameTime.reset()
			for c in spawner.get_children():
				if c is Enemy:
					c.queue_free()
			await _physics(150)
	TestToggles.restore_all()
	quit()


func _measure(name: String, lv: int, frames: int) -> void:
	var draws := PackedInt32Array()
	var cpu := PackedFloat32Array()
	var gpu := PackedFloat32Array()
	var fill := {}  # 스크립트 이름 -> 덮는 넓이 합 (Sprite2D 몸, 화면 비율)
	var flip_n := PackedInt32Array()
	var flip_a := PackedFloat32Array()
	var by_script := {}  # 스크립트 이름 -> [합, 최대]
	var by_flip := {}  # 여러 장 이름 -> [동시 최대, 넓이 최대]
	var tap := 0.0
	var i := 0
	while i < frames:
		tap -= 1.0 / 60.0
		if tap <= 0.0:
			tap = 0.22
			caster.combo_tap()
		if i % 150 == 75:  # 내닫기·반격·기 모으기도 무리 속에서 섞어 쓴다
			for s in [SkillCaster.Slot.DASH, SkillCaster.Slot.COUNTER, SkillCaster.Slot.CHARGE]:
				caster.reset_cooldown(s)
			caster.cast([SkillCaster.Slot.DASH, SkillCaster.Slot.COUNTER, SkillCaster.Slot.CHARGE][(i / 150) % 3], 0.0)
		await process_frame
		i += 1
		draws.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport().get_viewport_rid()))
		cpu.append(float((Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0))
		var census := _census()
		for k in census[4]:
			fill[k] = fill.get(k, 0.0) + census[4][k]
		flip_n.append(census[0])
		flip_a.append(census[1])
		for k in census[2]:
			var row: Array = by_script.get(k, [0, 0])
			row[0] += census[2][k]
			row[1] = maxi(row[1], census[2][k])
			by_script[k] = row
		for k in census[3]:
			var fr: Array = by_flip.get(k, [0, 0.0])
			fr[0] = maxi(fr[0], census[3][k][0])
			fr[1] = maxf(fr[1], census[3][k][1])
			by_flip[k] = fr
	var sd := Array(draws)
	sd.sort()
	var keys := by_script.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return by_script[a][0] > by_script[b][0])
	var top := ""
	for k in keys.slice(0, 12):
		top += " %s=%.1f/%d" % [k, float(by_script[k][0]) / frames, by_script[k][1]]
	var sc := Array(cpu)
	sc.sort()
	var fk := fill.keys()
	fk.sort_custom(func(a: String, b: String) -> bool: return fill[a] > fill[b])
	var ftop := ""
	for k in fk.slice(0, 8):
		ftop += " %s=%.3f" % [k, fill[k] / frames]
	var sg := Array(gpu)
	sg.sort()
	print("GWFILL %s lv %d cpu_ms %.2f/%.2f gpu_ms %.3f/%.3f/%.3f | 평균 덮는 넓이(화면 비율):%s" % [name, lv, _avgf(cpu), sc[int(frames * 0.95)], _avgf(gpu), sg[int(frames * 0.95)], sg[-1], ftop])
	print("GWCROWD %s lv %d draws %.1f/%d/%d | flip alive %.2f/%d area %.3f/%.3f | top:%s" % [name, lv, _avg(draws),
		sd[int(frames * 0.95)], sd[-1], _avg(flip_n), Array(flip_n).max(), _avgf(flip_a), Array(flip_a).max(), top])
	for k in by_flip:
		print("GWFLIP %s lv %d %s 동시최대 %d 넓이최대 %.3f" % [name, lv, k, by_flip[k][0], by_flip[k][1]])


## [여러 장 수, 여러 장 덮는 넓이 합(화면 비율), {스크립트: 보이는 수}, {여러 장 이름: [수, 넓이]}, {스크립트: Sprite2D 덮는 넓이}]
func _census() -> Array:
	var n := 0
	var area := 0.0
	var scripts := {}
	var flips := {}
	var fills := {}
	var xf := root.get_viewport().get_canvas_transform()
	var stack: Array[Node] = [main]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is Enemy or node is Player:
			continue  # 몸 그림은 같으니 효과만
		if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
			continue
		for c in node.get_children():
			stack.append(c)
		var sc := node.get_script() as Script
		if sc == null or not node is CanvasItem:
			continue
		var key := sc.resource_path.get_file().get_basename()
		scripts[key] = scripts.get(key, 0) + 1
		if node is Sprite2D and (node as Sprite2D).texture:
			var r := (node as Sprite2D).get_rect().size * (node as Node2D).global_scale.abs() * xf.get_scale().abs()
			fills[key] = fills.get(key, 0.0) + r.x * r.y / screen_area
		elif node is GPUParticles2D:
			var vr := (node as GPUParticles2D).visibility_rect.size * (node as Node2D).global_scale.abs() * xf.get_scale().abs()
			fills[key + "(vis)"] = fills.get(key + "(vis)", 0.0) + vr.x * vr.y / screen_area
		if node is FlipbookFx:
			var f := node as FlipbookFx
			var cell := f.get_rect().size * f.global_scale.abs() * xf.get_scale().abs()
			var a := cell.x * cell.y / screen_area
			n += 1
			area += a
			var fname := f.data.resource_name.get_slice(" ", 0) + ":" + f.data.resource_path.get_file().get_basename() if f.data else "?"
			var row: Array = flips.get(fname, [0, 0.0])
			row[0] += 1
			row[1] += a
			flips[fname] = row
	var dec: VfxDecals = Feedback.instance.decals if Feedback.instance else null
	if dec:  # 그림 층 (고리·갈라짐·도장): 그림 몸 + 더하기 빛
		var k := xf.get_scale().x * xf.get_scale().y / screen_area
		for it in dec._items:
			var d: SkillVfxData = it["data"]
			var sh := dec._shape(it)
			var key := "decal:" + d.resource_path.get_file().get_basename()
			fills[key] = fills.get(key, 0.0) + sh.y * sh.y * k
			if float(it["glow"]) > 0.0:
				var gs := sh.y * float(it.get("glow_k", d.glow_size))
				fills[key + "+glow"] = fills.get(key + "+glow", 0.0) + gs * gs * k
	return [n, area, scripts, flips, fills]


func _avg(a: PackedInt32Array) -> float:
	var s := 0
	for v in a:
		s += v
	return float(s) / maxi(a.size(), 1)


func _avgf(a: PackedFloat32Array) -> float:
	var s := 0.0
	for v in a:
		s += v
	return s / maxi(a.size(), 1)


func _crowd(spot: Vector2, count: int) -> void:
	for i in count:
		var d := load(ENEMIES[i % ENEMIES.size()]).duplicate() as EnemyData
		d.xp = 0
		var e := spawner.spawn_at(d, spot + Vector2.RIGHT.rotated(TAU * i / float(count)) * (110.0 + (i % 4) * 55.0))
		e.health.max = 999999
		e.health.current = 999999


func _physics(n: int) -> void:
	for i in n:
		await physics_frame
