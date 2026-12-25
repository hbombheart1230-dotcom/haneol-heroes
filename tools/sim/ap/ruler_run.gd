extends SceneTree
## 재기 가지 전용 — 절대 합치지 않는다. 판마다 새 프로세스 (㉰의 tools/sim/ap/pair_run.gd와 같은 방식)로 전장 × 씨앗 × 손 × 갈래를 돌린다.
## env: HH_AP_STAGES (점으로), HH_RR_ARMS (점으로, 아래 ARMS), HH_RR_HANDS = panel (씨앗 셋마다 기준 여덟 가운데 한 사람) 또는 persona21.persona24 (씨앗마다 모두),
##   HH_AP_SEED_BASE·N (작업마다 ci_seeds.py가 나눔), HH_RR_BASE (panel의 첫 씨앗), HH_RR_JOBS (기본 4). 줄 = "[vs-game] <갈래>-<손> …" (panel이면 갈래만)

const RULER := {"base": {}, "wind080": {"HH_RULER_WINDUP": "0.8"}, "dmg115": {"HH_RULER_DMG": "1.15"}, "cap140": {"HH_RULER_CAP": "1.4"}, "cap070": {"HH_RULER_CAP": "0.7"},
	"nudge": {"HH_RULER_NUDGE": "1"}, "again": {}}
const TAGS := ["[vs-game]", "[bot]", "[vs-hits]", "[hit-share]", "[ruler]"]

var _wait: Array = []
var _run: Array = []
var _bad := 0


func _env(k: String, other: String) -> String:
	return OS.get_environment(k) if OS.get_environment(k) != "" else other


func _initialize() -> void:
	var base := int(OS.get_environment("HH_AP_SEED_BASE"))
	var hands := _env("HH_RR_HANDS", "panel")
	for k in int(_env("HH_AP_SEED_N", "1")):
		var s := base + 7 * k
		@warning_ignore("integer_division")
		var who: Array = ["persona%d" % BotPersona.PANEL[posmod((s - int(_env("HH_RR_BASE", "11"))) / 21, 8)]] if hands == "panel" else Array(hands.split(".", false))
		for st in OS.get_environment("HH_AP_STAGES").split(".", false):
			for arm in _env("HH_RR_ARMS", "base").split(".", false):  # 앞에 손: 221- 봇 22.1 · 22- 봇 22 · 20s- 봇 20 + 바닥 고침(HH_BOT_SHOWN) · 없으면 봇 20
				var who_is := (arm + "-").get_slice("-", 0) if arm.contains("-") else "20"
				var key := arm.trim_prefix(who_is + "-")
				if not RULER.has(key) or not who_is in ["20", "20s", "22", "221"]:
					push_error("[rr] 모르는 갈래: " + arm)
					quit(1)
					return
				for h: String in who:
					_wait.append([arm if hands == "panel" else "%s-%s" % [arm, h], st, s, h, RULER[key], who_is])


func _process(_dt: float) -> bool:
	for x: Array in _run.duplicate():
		if not OS.is_process_running(x[0]):
			_run.erase(x)
			_done(x)
	while _run.size() < int(_env("HH_RR_JOBS", "4")) and not _wait.is_empty():
		_run.append(_start(_wait.pop_front()))
	if _run.is_empty() and _wait.is_empty():
		print("[rr] 끝, 줄이 없거나 오류 난 판 %d" % _bad)
		quit(1 if _bad > 0 else 0)
		return true
	OS.delay_msec(200)
	return false


func _start(g: Array) -> Array:
	var name := "%s_%s_%d" % [g[0], g[1], g[2]]
	var file := OS.get_user_data_dir().path_join("rr_%s.txt" % name)
	var env := {"HH_BOT_LIST": "", "HH_BOT": "v" + String(g[5]).trim_suffix("s") + g[3], "HH_BOT_SHOWN": "1" if g[5] == "20s" else "", "HH_AP_STAGE": g[1], "HH_AP_SEED_BASE": str(g[2]), "HH_AP_SEED_N": "1",
		"XDG_DATA_HOME": OS.get_user_data_dir().path_join("home_" + name)}
	env.merge(g[4], true)
	var head := ""
	for k: String in env:
		head += "%s='%s' " % [k, env[k]]
	var fps := OS.get_environment("HH_FIXED_FPS")
	var cmd := "%s timeout -k 30s 15m '%s' --headless --path '%s' %s -s res://tools/sim/game_autopilot.gd > '%s' 2>&1" % [head, OS.get_executable_path(),
		ProjectSettings.globalize_path("res://"), "--fixed-fps " + fps if fps != "" else "", file]
	return [OS.create_process("bash", ["-c", cmd]), g[0], g[1], g[2], file, Time.get_ticks_msec()]


func _done(x: Array) -> void:
	var games := 0
	var errs := 0
	for l in FileAccess.get_file_as_string(x[4]).split("\n"):
		for t: String in TAGS:
			if l.begins_with(t):
				print("%s %s%s" % [t, x[1], l.trim_prefix(t) if t != "[ruler]" else " %s%s" % [x[2], l.trim_prefix(t)]])
				games += 1 if t == "[vs-game]" and (l.contains(": WIN ") or l.contains(": LOSE ")) else 0
		if l.contains("SCRIPT ERROR") or l.contains("Parse Error"):
			errs += 1
			print("[rr-err] %s %s seed %d: %s" % [x[1], x[2], x[3], l])
	_bad += 1 if games != 1 or errs > 0 else 0
	print("[rr] %s %s seed %d: 판 %d, 오류 %d, %d초" % [x[1], x[2], x[3], games, errs, (Time.get_ticks_msec() - int(x[5])) / 1000])
	DirAccess.remove_absolute(x[4])
