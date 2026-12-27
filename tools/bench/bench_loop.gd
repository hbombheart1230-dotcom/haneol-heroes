class_name BenchLoop
extends "res://tools/sim/game_autopilot.gd"
## 폰 끊김 측정용 자동 플레이: 진짜 게임 판을 봇(game_autopilot)이 실제 속도로 쉬지 않고 이어서 한다 (발열·클럭 하강이 잡히게).
## 측정용 앱(com.haneol.heroes.bench, tools/bench/bench_phone.py build)의 main_loop_type으로만 쓴다. 게임에는 들어가지 않는다.
## 설정: user://bench.cfg (줄마다 key=value) 또는 PC에서 `-- key=value`:
##   stages=hansan_1592,manchuria_395  difficulty=normal|hard|hell  runs=3 (전장 묶음을 몇 번)  limit=420 (판 최대 초)  miss=0.0
##   aura=0|1|2 (광폭 기운 끔·가벼운 길·다, FrenzyAuraFx.SWITCH — S20 견주기)
##   tog=oidang_fx/0;move_fx/1 (시험 스위치 id/차례, 저장 안 함 — 비용 나눠 재기)  split=1 (프레임 시간 나눠 재기, BenchSplit)
##   끝없는 싸움 (12-22): stages=survival_field@12,survival_field@16 … (@ 뒤 = 화면 상한 고정)  surv_recall=1|0 (뒤처진 졸병 되돌리기)
##   surv_god=1 (영웅 안 죽음). 판마다 <이름>_surv.csv (SurvBenchLog). limit=90이면 상한마다 90초.
##   surv_cards=1 (판 시작에 모든 패를 끝까지 — 곁 모드에서 가장 무거운 판, tools/sim/all_cards.gd, 12-23).
## 판마다 FrameLog 파일을 user://bench/NN_<전장>_<난이도>.csv로 옮겨 적고, 끝나면 user://bench/done을 만든다.

const CFG := "user://bench.cfg"
const BossEntryTrace := preload("res://tools/bench/boss_entry_trace.gd")
const BenchSeg := preload("res://tools/bench/bench_seg.gd")
const SurvBenchLog := preload("res://tools/bench/surv_bench_log.gd")
const OUT := "user://bench"
const DEFAULTS := {"stages": "hansan_1592,manchuria_395,gyeongbokgung_1433,chochungdo", "difficulty": "normal",
	"runs": "1", "limit": "420", "miss": "0.0", "tog": "", "split": "0", "fixed": "0", "aura": "",
	"tweak": "", "surv_recall": "1", "surv_god": "1", "surv_cards": "0"}

var _cfg: Dictionary = {}
var _trace: RefCounted  # 우두머리 등장 프레임 나눠 적기 (끊김 12-13)
var _seg: RefCounted  # 물결·우두머리 구간별 프레임 (초충도 끊김 12-14)
var _surv: Node  # 끝없는 싸움 프레임 줄 (12-22)
var _label := ""  # 판 이름 (전장 id, 끝없는 싸움이면 id@상한)


static func parse_cfg(text: String, args: PackedStringArray = []) -> Dictionary:
	var out := DEFAULTS.duplicate()
	var lines := text.split("\n")
	lines.append_array(args)  # PC에서 준 값이 파일보다 먼저
	for line in lines:
		var kv := line.strip_edges().split("=")
		if kv.size() == 2 and out.has(kv[0]) and kv[1] != "":
			out[kv[0]] = kv[1]
	return out


func plan() -> Dictionary:
	return {"difficulty": _cfg.get("difficulty", "normal")}


func _initialize() -> void:
	_cfg = parse_cfg(FileAccess.get_file_as_string(CFG), OS.get_cmdline_user_args())
	K = 1  # 실제 속도 (프레임 시간이 뜻이 있게)
	Engine.physics_ticks_per_second = 60
	if _cfg["fixed"] == "1":  # 측정 APK가 --fixed-fps 60 -- fixed=1로 켜짐 (bench_phone build): 프레임마다 게임 1/60초 = 같은 씨앗 같은 판 (12-21)
		Engine.max_fps = 60  # 120Hz 화면에서 판이 두 배 빠르게 돌지 않게 (프레임 시간은 FrameLog가 실제 시각으로 잰다)
	if _cfg["tweak"] != "":
		node_added.connect(_ev_node)
	node_added.connect(_on_node_added)  # 적 버릇 씨앗·생성기·흔들림 난수를 판 씨앗으로 (game_autopilot과 같이)
	_limit = float(_cfg["limit"])
	_trace = BossEntryTrace.new(self)  # 우두머리 등장 프레임 나눠 적기 (끊김 12-13)
	_seg = BenchSeg.new(self, _cfg["split"] == "1")
	_surv = SurvBenchLog.new()
	root.add_child(_surv)
	_run()


func _run() -> void:
	await _wait(10)  # 처음에 붙는 장면이 선 뒤
	for kv in String(_cfg["tog"]).split(";", false):
		var p := kv.split("/")
		if p.size() == 2:
			print("[bench] tog %s=%s %s" % [p[0], p[1], load("res://scripts/game/test_toggles.gd").call("force", StringName(p[0]), int(p[1]))])
	if _cfg["aura"] != "":
		_seg.set("frenzy_cut", true)
		ProjectSettings.set_setting("hh/fx/frenzy_aura", int(_cfg["aura"]))
		print("[bench] aura %s" % _cfg["aura"])
	if _cfg["tweak"] != "":
		_tweak_loop()
	DirAccess.make_dir_recursive_absolute(OUT)
	for old in DirAccess.get_files_at(OUT):
		DirAccess.remove_absolute(OUT.path_join(old))
	var stages: PackedStringArray = String(_cfg["stages"]).split(",", false)
	var miss := float(_cfg["miss"])
	var n := 0
	FrameLog.force = true  # 출시 엔진에서도 판 기록을 남긴다 (두 판을 같은 방법으로)
	print("[bench] start %s debug_build=%s" % [str(_cfg), OS.is_debug_build()])
	for round_i in maxi(int(_cfg["runs"]), 1):
		for stage in stages:
			var spec := stage.split("@")  # 끝없는 싸움: id@상한
			if spec[0] == "huntwalk":
				await _hunt_walk()
				continue
			var st := load("res://data/stages/%s.tres" % spec[0]) as StageTheme
			if st == null:
				print("[bench] 없는 전장: %s" % stage)
				continue
			n += 1
			_stage = spec[0]
			_label = stage
			SurvivalSpawn.bench_cap = int(spec[1]) if spec.size() > 1 else 0
			SurvivalSpawn.bench_recall = int(_cfg["surv_recall"]) if st.survival else -1
			SurvivalSpawn.bench_god = st.survival != null and _cfg["surv_god"] == "1"
			if st.survival and _cfg["surv_cards"] == "1" and root.get_node_or_null("AllCards") == null:  # 모든 패 끝까지 (가장 무거운 판)
				var ac: Node = load("res://tools/sim/all_cards.gd").new()
				ac.name = "AllCards"
				root.add_child(ac)
			_surv.call("reset")
			_trace.set("stage", stage)
			var started := Time.get_unix_time_from_system()
			var f0 := [Engine.get_physics_frames(), Engine.get_process_frames()]
			var r: Dictionary = await _one(st, StageSim.hero_of(st), 11 + 12 * round_i, miss)
			await _wait(2)  # 끝난 그 프레임(마무리·쓰러짐)까지 FrameLog가 적은 뒤 (process_frame은 노드 _process보다 먼저 온다)
			var kept := _keep_log(n, started, r)
			_seg.call("flush", n, stage, OUT.path_join("%02d_%s_%s" % [n, stage, _cfg["difficulty"]]))
			_surv.call("write", OUT.path_join("%02d_%s_%s" % [n, stage, _cfg["difficulty"]]))
			var lab := "%s/%s" % [stage, String(StageSim.hero_of(st)).get_file().get_basename()]  # 영웅도 (vs_compare 칸, 12-20)
			print("[bench] run %d %s → %s" % [n, kept, VsTally.line("game", lab, miss, 11 + 12 * round_i, r)])
			# 같은 씨앗 같은 판 확인용: 물리 틱 수 = 그리기 프레임 수면 --fixed-fps가 걸린 것 (틱 수가 같은 두 빌드 = 같은 판 길이)
			print("[bench-det] run %d %s ticks %d frames %d" % [n, stage, Engine.get_physics_frames() - f0[0], Engine.get_process_frames() - f0[1]])
	var done := FileAccess.open(OUT.path_join("done"), FileAccess.WRITE)
	done.store_string(str(n))
	done.close()
	print("[bench] done %d" % n)
	if current_scene:  # 장면을 먼저 내리고 끝낸다 (game_autopilot과 같이: 그대로 quit하면 double free)
		current_scene.queue_free()
	_clocks()
	await _wait(5)
	if OS.get_name() != "Android":  # 폰에서는 끝내지 않는다: PC가 done을 보고 force-stop (끝날 때 double free면 폰에 '중지됨' 창이 뜬다)
		quit(0)


## 사건 시각 표시 (재기 도구만): 새로 붙은 노드의 스크립트·이름에 아래 낱말이 있으면 1초마다 [ev] 한 줄에 개수로 묶어 적는다.
const EV_WORDS := ["frog_tongue", "hurt_cue", "summon_critter", "critter", "butterfly", "grunt", "oidang", "clod", "mud", "stomp", "land", "paw", "pile", "squad"]
var _ev_n := {}
var _ev_last := 0


func _ev_node(n: Node) -> void:
	var sc: Script = n.get_script()
	var key := String(sc.resource_path).get_file().get_basename() if sc else String(n.name)
	for w in EV_WORDS:
		if key.contains(w):
			_ev_n[key] = int(_ev_n.get(key, 0)) + 1
			break
	var now := Time.get_ticks_msec()
	if now - _ev_last >= 1000 and not _ev_n.is_empty():
		_ev_last = now
		var s := ""
		for k in _ev_n:
			s += " %s:%d" % [k, _ev_n[k]]
		_ev_n.clear()
		print("[ev] tick %d%s" % [Engine.get_process_frames(), s])


## 개구리 3D 하나씩 끄기 (S20 재기 12-26, 게임 코드는 안 건드림). 값은 쉼표로: vp3(그림 칸 224×3) nopass(재질 둘째 그리기) msaa0 shad0
## light0(빛 하나만) still(뼈 멈춤) half(두 프레임에 한 번) nofx(영웅 쪽 효과 숨김). 1초마다 다시 걸고 30초마다 확인 값을 찍는다.
func _tweak_loop() -> void:
	var toks := String(_cfg["tweak"]).split(",", false)
	var n := 0
	var flip := false
	if "fz29" in toks:  # 광폭 틀을 29 것으로 (재기 도구 안에서만)
		(load("res://shaders/frenzy_field.gdshader") as Shader).code = FileAccess.get_file_as_string("res://tools/bench/old/frenzy_field_29.txt")
	if "live32old" in toks:  # 이 가지 이전(test/32) 셰이더로 (같은 APK 안 앞뒤 견줌)
		(load("res://shaders/enemy_live.gdshader") as Shader).code = FileAccess.get_file_as_string("res://tools/bench/old/enemy_live_32base.txt")
	if "live29" in toks:  # 광폭 몸빛(fz_light)·살아있는 적 셰이더를 29 것으로
		(load("res://shaders/enemy_live.gdshader") as Shader).code = FileAccess.get_file_as_string("res://tools/bench/old/enemy_live_29.txt")
	var fz_prev := -1
	process_frame.connect(func() -> void:
		flip = not flip
		var vp := _frog_vp()
		if vp and "half" in toks:
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE if flip else SubViewport.UPDATE_DISABLED)
	while true:
		await create_timer(1.0).timeout
		n += 1
		var fzn := 0
		for nd in current_scene.find_children("*", "Node2D", true, false) if current_scene else []:
			var sc: Script = nd.get_script()
			fzn += int(sc != null and sc.resource_path.ends_with("frenzy_aura_fx.gd"))
		if fzn != fz_prev:
			fz_prev = fzn
			print("[fz] t=%d frenzy_aura nodes %d fps_frame %d" % [n, fzn, Engine.get_process_frames()])
		var vp := _frog_vp()
		if vp == null:
			continue
		var rig := vp.get_parent()
		if "vp3" in toks:
			var want := Vector2i(672, 672)
			if vp.size != want:
				vp.size = want
		if "msaa0" in toks:
			vp.msaa_3d = Viewport.MSAA_DISABLED
		if "shad0" in toks:
			vp.positional_shadow_atlas_size = 0
			for l: Node in vp.find_children("*", "Light3D", true, false):
				(l as Light3D).shadow_enabled = false
		if "light0" in toks:
			var ls := vp.find_children("*", "Light3D", true, false)
			for i in range(1, ls.size()):
				(ls[i] as Light3D).visible = false
		var passes := 0
		var surfs := 0
		for mi: Node in vp.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			for s in m.mesh.get_surface_count():
				surfs += 1
				var mat: Material = m.get_active_material(s)
				if mat and mat.next_pass:
					passes += 1
					if "nopass" in toks:
						mat.next_pass = null
		if "still" in toks:
			for at: Node in vp.find_children("*", "AnimationTree", true, false):
				(at as AnimationTree).active = false
			for ap: Node in vp.find_children("*", "AnimationPlayer", true, false):
				(ap as AnimationPlayer).pause()
		if "nofx" in toks:
			var pl := current_scene.get("player") as Node2D
			if pl:
				for c in pl.get_children():
					if c is CanvasItem and c.name != "Sprite" and not (c is AnimatedSprite2D) and not (c is Camera2D):
						(c as CanvasItem).visible = false
		if n % 30 == 1:
			print("[tweak] t=%d toks=%s vp=%s msaa=%d shadow_atlas=%d lights=%d surfaces=%d next_pass=%d update=%d draws=%d" % [n, ",".join(toks), str(vp.size), vp.msaa_3d, vp.positional_shadow_atlas_size, vp.find_children("*", "Light3D", true, false).size(), surfs, passes, vp.render_target_update_mode, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])


func _frog_vp() -> SubViewport:
	for e: Node in get_nodes_in_group("enemies"):
		var en := e as Enemy
		if en and en.data and String(en.data.id) == "cc_frog" and en.has_meta(&"live3d_rig"):
			var rig: Object = en.get_meta(&"live3d_rig")
			if rig and "viewport" in rig and is_instance_valid(rig.viewport):
				return rig.viewport
	return null


## 사냥 칸 넘김 시험 (오토파일럿 없음): 진짜 길로 시작해 5초마다 체력을 채우고 적에게 큰 피해만 준다. 칸마다 읽힌 그림 바이트·앞 칸에서 남은 큰 것을 적는다.
func _hunt_walk() -> void:
	var tmp := (load(MAIN) as PackedScene).instantiate()
	var hero: HeroData = tmp.heroes[0]
	var ok := SideMode.start(&"hunt", hero)
	if ok:  # 같은 칸 차례로 비교하려고 씨앗을 고정 (FoeHunt.start와 같은 일)
		var have: Array = tmp.stages.map(func(st: StageTheme) -> StringName: return st.id if st else &"")
		ok = FoeHunt.setup(hero, tmp.heroes, have, 20261226)
		FoeHunt.difficulty_id = RunPick.open_difficulty_id(tmp)
	tmp.free()
	var host := String(FoeHunt.rung(0).get("host", "")) if ok else ""
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.opening_seen = true
	GameSettings.title_seen = true
	GameSettings.hero_picked = true
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.stage_id = StringName(host)
	GameSettings.stage_picked = true
	GameSettings.want_stage_list = false
	GameSettings.story_enabled = false
	GameSettings.tutorial_enabled = false
	GameSettings.tutorial_done = true
	change_scene_to_file(MAIN)
	var t0 := Time.get_ticks_msec()
	var last := -1
	var prev := {}
	while (Time.get_ticks_msec() - t0) / 1000.0 < float(_cfg["limit"]):
		await create_timer(5.0).timeout
		var m := current_scene
		if m == null or not m.is_inside_tree() or not ("player" in m):
			continue
		if m.player and m.player.health:
			m.player.health.fill()
		if m.is_choosing():
			BotCardPick.pick(m.seal_choice, {}, "")
		for e: Node in get_nodes_in_group("enemies"):
			var en := e as Enemy
			if en and en.data and en.health and en.health.is_alive():
				en.health.damage(maxi(int(en.health.max * (0.35 if en.data.is_boss else 1.0)), 50))
		if FoeHunt.stage_index != last:
			last = FoeHunt.stage_index
			await create_timer(3.0).timeout
			prev = _walk_report(last, prev)
			if last >= 0:
				_clear_probe(last)


## 쥔 자 찾기: 후보 정적 모음을 하나씩 비우며 (누적) 살아있는 적 밖의 적 자료 수·읽힌 그림 MB가 얼마나 떨어지는지.
func _held_stats() -> Array:
	var alive := {}
	for e: Node in get_nodes_in_group("enemies"):
		if (e as Enemy) and (e as Enemy).data:
			alive[(e as Enemy).data.resource_path] = true
	var nh := 0
	for dir in ["res://data/enemies", "res://data/enemies/patch"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".tres") and ResourceLoader.has_cached(dir.path_join(f)) and not alive.has(dir.path_join(f)):
				nh += 1
	var tot := 0
	for path in _walk_paths:
		if ResourceLoader.has_cached(path):
			var tx := load(path) as Texture2D
			if tx:
				tot += tx.get_width() * tx.get_height() * 4
	return [nh, tot / 1048576]


func _clear_probe(rung: int) -> void:
	var steps: Array = [
		["FxWarmup._keep", func() -> void: FxWarmup._keep.clear()],
		["EnemyLook._cache", func() -> void: EnemyLook._cache.clear()],
		["Live3DLibrary._cache", func() -> void: (load("res://scripts/art/live3d/live3d_library.gd") as GDScript).get("_cache").clear()],
		["Live3DWarmRig._pool", func() -> void: (load("res://scripts/art/live3d/live3d_warm_rig.gd") as GDScript).get("_pool").clear()],
		["EnemySprite3D._keep", func() -> void: EnemySprite3D._keep.clear()],
		["EnemySprite3D._hires", func() -> void: EnemySprite3D._hires.clear()],
		["FoeHuntAhead._held", func() -> void: FoeHuntAhead._held.clear()],
		["SheetPreload._live", func() -> void: SheetPreload._live.clear()],
		["SpriteSheetSet._cache", func() -> void: SpriteSheetSet._cache.clear()],
		["VfxSheets._cache", func() -> void: VfxSheets._cache.clear()],
		["StageShelf._held", func() -> void: StageShelf._held = null],
	]
	var s0 := _held_stats()
	var line := "[probe] 칸 %d 시작 적자료 %d 그림 %dMB" % [rung, s0[0], s0[1]]
	var prev_s := s0
	for st in steps:
		(st[1] as Callable).call()
		var s := _held_stats()
		line += " | %s → %d / %dMB" % [st[0], s[0], s[1]]
		prev_s = s
	print(line)


func _walk_report(rung: int, prev: Dictionary) -> Dictionary:
	if _walk_paths.is_empty():
		var todo: Array[String] = ["res://assets"]
		while not todo.is_empty():
			var d: String = todo.pop_back()
			for f in DirAccess.get_files_at(d):
				if f.ends_with(".png.import") or f.ends_with(".jpg.import") or f.ends_with(".webp.import"):
					_walk_paths.append(d.path_join(f.trim_suffix(".import")))
			for sub in DirAccess.get_directories_at(d):
				todo.append(d.path_join(sub))
	var now := {}
	var cat := {}
	var tot := 0
	for path in _walk_paths:
		if ResourceLoader.has_cached(path):
			var tx := load(path) as Texture2D
			if tx:
				var b := tx.get_width() * tx.get_height() * 4
				now[path] = b
				tot += b
				var parts := path.split("/")
				var key := "/".join(parts.slice(2, mini(parts.size() - 1, 4)))
				cat[key] = int(cat.get(key, 0)) + b
	var kept: Array = []
	for pth in now:
		if prev.has(pth) and int(now[pth]) >= 4 * 1048576:
			kept.append([int(now[pth]), pth])
	kept.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	var kl := ""
	for q in kept.slice(0, 12):
		kl += " %s(%dMB)" % [String(q[1]).trim_prefix("res://assets/"), q[0] / 1048576]
	var ck := cat.keys()
	ck.sort_custom(func(x: String, y: String) -> bool: return cat[x] > cat[y])
	var cl := ""
	for k in ck.slice(0, 8):
		cl += " %s=%dMB" % [k, cat[k] / 1048576]
	print("[walk] 칸 %d 읽힌 그림 %dMB 분류:%s" % [rung, tot / 1048576, cl])
	var alive := {}
	for e: Node in get_nodes_in_group("enemies"):
		if (e as Enemy) and (e as Enemy).data:
			alive[(e as Enemy).data.resource_path] = true
	var held := ""
	var nh := 0
	for dir in ["res://data/enemies", "res://data/enemies/patch"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".tres"):
				var rp: String = dir.path_join(f)
				if ResourceLoader.has_cached(rp) and not alive.has(rp):
					var r := load(rp)
					nh += 1
					if nh <= 14:
						held += " %s(rc%d)" % [f.trim_suffix(".tres"), (r as RefCounted).get_reference_count() - 1]
	print("[walk-held] 칸 %d 살아있는 적 밖인데 캐시에 있는 적 자료 %d개:%s" % [rung, nh, held])
	print("[walk-kept] 칸 %d 앞 칸에서 이어진 4MB+ 그림 %d장:%s" % [rung, kept.size(), kl])
	return now


var _walk_paths: Array[String] = []


## 이 판의 FrameLog 파일을 판 이름으로 옮겨 적는다 (FrameLog는 최근 것만 남기므로). 반환: 파일 이름 ("" = 기록 없음).
func _keep_log(n: int, started: float, r: Dictionary) -> String:
	var log := current_scene.get_node_or_null("FrameLog") as FrameLog if current_scene else null
	if log == null:
		return ""
	log.write()  # 시간 초과로 끝난 판도 남게
	if log.path == "":
		return ""
	var name := "%02d_%s_%s.csv" % [n, _label, _cfg["difficulty"]]
	var f := FileAccess.open(OUT.path_join(name), FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string("# bench start_unix=%d end_unix=%d stage=%s run=%d end=%s\n" % [int(started),
		int(Time.get_unix_time_from_system()), _label, n, r.get("result", "?")])
	f.store_string(FileAccess.get_file_as_string(log.path))
	f.close()
	return name
