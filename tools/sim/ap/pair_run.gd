extends SceneTree
## 같은 씨앗 짝 (봇 22-사람, 12-26): 판마다 새 프로세스로 진짜 게임을 돌리고 (둘째 판부터는 짝이 어긋난다), 견줄 두세 갈래를 같은 기계에서 돌린다.
## env: HH_PAIR_ARMS=base.focus (점으로, 아래 ARMS), HH_PAIR_HAND=v20 (판 번호), HH_PAIR_BASE=11 (사람을 정하는 첫 씨앗), HH_PAIR_PER=3 (한 사람의 씨앗 수), HH_PAIR_JOBS=4 (함께 돌릴 판).
## 씨앗은 HH_AP_SEED_BASE·HH_AP_SEED_N (작업마다 ci_seeds.py가 나눔), 사람은 BotPersona.PANEL 여덟을 차례로. 나머지 HH_ 환경은 game_autopilot 그대로.
## HH_PAIR_WHO=21.24.20 이면 기준 여덟 대신 이 사람들 (실력 층).
## 줄: "[vs-game] <갈래> …" 처럼 표 바로 뒤에 갈래 이름. 읽기: tools/sim/pair_read.py

const ARMS := {
	"base": {},
	"again": {},  # base와 같은 설정: 같은 씨앗이면 같은 판인지 보는 갈래
	"focus": {"HH_BOT_FOCUS": "1"},
	"focus56": {"HH_BOT_FOCUS": "1", "HH_BOT_FOCUS_MAX": "0.56"},
	"each": {"HH_BOT_FOCUS": "1", "HH_BOT_FOCUS_ONE": "0"},
	"crowd": {"HH_BOT_TARGET": "crowd"},
	"strong": {"HH_BOT_TARGET": "strong"},
	"mix": {"HH_BOT_TARGET": "mix"},
	"b22": {"HH_BOT_ARROW": "1", "HH_BOT_TARGET": "mix"},  # 봇 22의 바탕
	"b22spread": {"HH_BOT_ARROW": "1", "HH_BOT_TARGET": "mix", "HH_BOT_SPREAD": "1"},
}
const TAGS := ["[vs-game]", "[bot]", "[hit-share]", "[vs-rec]", "[vs-surv]", "[vs-surv-lv]"]

var _wait: Array = []  # [갈래, 씨앗, 손]
var _run: Array = []  # [pid, 갈래, 씨앗, 기록 파일, 시작]
var _bad := 0


## 순수: 이 씨앗을 맡은 손 이름.
static func hand_for(ver: String, seed_no: int, base: int, per: int, who: Array = BotPersona.PANEL) -> String:
	@warning_ignore("integer_division")
	var k := (seed_no - base) / (7 * maxi(per, 1))
	return "%spersona%d" % [ver, int(who[posmod(k, who.size())])]


static func _env(key: String, other: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else other


func _initialize() -> void:
	var base := int(OS.get_environment("HH_AP_SEED_BASE"))
	for k in int(_env("HH_AP_SEED_N", "1")):
		var s := base + 7 * k
		for arm in _env("HH_PAIR_ARMS", "base.focus").split(".", false):
			if not ARMS.has(arm):
				push_error("[pair] 모르는 갈래: " + arm)
				quit(1)
				return
			_wait.append([arm, s, hand_for(_env("HH_PAIR_HAND", "v20"), s, int(_env("HH_PAIR_BASE", "11")), int(_env("HH_PAIR_PER", "3")), Array(_env("HH_PAIR_WHO", ".".join(BotPersona.PANEL.map(func(i: int) -> String: return str(i)))).split(".")))])


func _process(_dt: float) -> bool:
	for x: Array in _run.duplicate():
		if not OS.is_process_running(x[0]):
			_run.erase(x)
			_done(x)
	while _run.size() < int(_env("HH_PAIR_JOBS", "4")) and not _wait.is_empty():
		_run.append(_start(_wait.pop_front()))
	if _run.is_empty() and _wait.is_empty():
		print("[pair] 끝, 줄이 없거나 오류 난 판 %d" % _bad)
		quit(1 if _bad > 0 else 0)
		return true
	OS.delay_msec(200)
	return false


func _start(g: Array) -> Array:
	var file := OS.get_user_data_dir().path_join("pair_%s_%d.txt" % [g[0], g[1]])
	var env := {"HH_BOT_LIST": "", "HH_BOT": g[2], "HH_AP_SEED_BASE": str(g[1]), "HH_AP_SEED_N": "1",
		"XDG_DATA_HOME": OS.get_user_data_dir().path_join("home_%s_%d" % [g[0], g[1]])}  # 저장 파일이 판끼리 안 섞이게
	env.merge(ARMS[g[0]], true)
	var head := ""
	for k: String in env:
		head += "%s='%s' " % [k, env[k]]
	var fps := OS.get_environment("HH_FIXED_FPS")
	var cmd := "%s timeout -k 30s %sm '%s' --headless --path '%s' %s -s res://tools/sim/%s.gd > '%s' 2>&1" % [head, _env("HH_PAIR_MIN", "15"), OS.get_executable_path(),
		ProjectSettings.globalize_path("res://"), "--fixed-fps " + fps if fps != "" else "",
		"surv_sim" if OS.get_environment("HH_AP_STAGE") == "survival_field" else "game_autopilot", file]  # 끝없는 싸움은 버틴 시간 줄까지
	return [OS.create_process("bash", ["-c", cmd]), g[0], g[1], file, Time.get_ticks_msec()]


func _done(x: Array) -> void:
	var games := 0
	var errs := 0
	for l in FileAccess.get_file_as_string(x[3]).split("\n"):
		for t: String in TAGS:
			if l.begins_with(t):
				print("%s %s%s" % [t, x[1], l.trim_prefix(t)])
				games += 1 if t == "[vs-game]" and l.contains(": WIN ") or t == "[vs-game]" and l.contains(": LOSE ") else 0
		if l.contains("SCRIPT ERROR") or l.contains("Parse Error"):
			errs += 1
			print("[pair-err] %s seed %d: %s" % [x[1], x[2], l])
	_bad += 1 if games != 1 or errs > 0 else 0
	print("[pair] %s seed %d: 판 %d, 오류 %d, %d초" % [x[1], x[2], games, errs, (Time.get_ticks_msec() - int(x[4])) / 1000])
