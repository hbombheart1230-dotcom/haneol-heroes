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
##   surv_caps=0.8_1_1.3_1.7 (바퀴마다 상한 비율, 마지막 값에 머묾 — @ 없이 바퀴째로 잴 때)  surv_edge=10_30_30 (등장 거리 min_max_흩어짐)  surv_rush=1.5
##   surv_cards=1 (판 시작에 모든 패를 끝까지 — 곁 모드에서 가장 무거운 판, tools/sim/all_cards.gd, 12-23).
## 판마다 FrameLog 파일을 user://bench/NN_<전장>_<난이도>.csv로 옮겨 적고, 끝나면 user://bench/done을 만든다.

const CFG := "user://bench.cfg"
const BossEntryTrace := preload("res://tools/bench/boss_entry_trace.gd")
const BenchSeg := preload("res://tools/bench/bench_seg.gd")
const SurvBenchLog := preload("res://tools/bench/surv_bench_log.gd")
const OUT := "user://bench"
const DEFAULTS := {"stages": "hansan_1592,manchuria_395,gyeongbokgung_1433,chochungdo", "difficulty": "normal",
	"runs": "1", "limit": "420", "miss": "0.0", "tog": "", "split": "0", "fixed": "0", "aura": "",
	"surv_recall": "1", "surv_god": "1", "surv_cards": "0", "surv_caps": "", "surv_edge": "", "surv_rush": ""}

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
			var st := load("res://data/stages/%s.tres" % spec[0]) as StageTheme
			if st == null:
				print("[bench] 없는 전장: %s" % stage)
				continue
			n += 1
			_stage = spec[0]
			_label = stage
			SurvivalSpawn.bench_cap = int(spec[1]) if spec.size() > 1 else 0
			SurvivalSpawn.bench_recall = int(_cfg["surv_recall"]) if st.survival else -1
			_surv_variant(st.survival)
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


## 끝없는 싸움 변형 (12-24 화면 안 수 재기): 바퀴마다 상한 비율 · 등장 거리 · 들어올 때 빠르기. 빈 값은 데이터 그대로.
func _surv_variant(d: SurvivalData) -> void:
	if d == null:
		return
	if _cfg["surv_caps"] != "":
		d.early_cap = PackedFloat32Array(Array(String(_cfg["surv_caps"]).split("_")).map(func(x: String) -> float: return float(x)))
		d.cap_holds = true
	if _cfg["surv_edge"] != "":
		var e := String(_cfg["surv_edge"]).split("_")
		d.edge_min = float(e[0])
		d.edge_max = float(e[1])
		d.pack_spread = float(e[2])
	if _cfg["surv_rush"] != "":
		d.rush_in = float(_cfg["surv_rush"])
