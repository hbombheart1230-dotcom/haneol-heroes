extends SceneTree
## 같은 씨앗 짝 (봇 22-사람, 12-26): 판마다 새 프로세스로 진짜 게임을 돌리고 (둘째 판부터는 짝이 어긋난다), 견줄 두세 갈래를 같은 기계에서 돌린다.
## env: HH_PAIR_ARMS=base.focus (점으로, 아래 ARMS), HH_PAIR_HAND=v20 (판 번호), HH_PAIR_BASE=11 (사람을 정하는 첫 씨앗), HH_PAIR_PER=3 (한 사람의 씨앗 수), HH_PAIR_JOBS=4 (함께 돌릴 판).
## 씨앗은 HH_AP_SEED_BASE·HH_AP_SEED_N (작업마다 ci_seeds.py가 나눔), 사람은 BotPersona.PANEL 여덟을 차례로. 나머지 HH_ 환경은 game_autopilot 그대로.
## HH_PAIR_CELLS=전장-영웅.전장-영웅 (비면 HH_AP_STAGE·HH_AP_HERO 하나), HH_PAIR_SCRIPT=surv|hunt (비면 game_autopilot, 끝없는 싸움 전장이면 surv; hunt의 전장 칸은 hunt).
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
	"arrow": {"HH_BOT_ARROW": "1"},
	"bot22": {"ver": "v22"},  # 같은 사람의 봇 22 (BotVersion)
	"bot221": {"ver": "v221"},  # 봇 22.1: 본 바닥을 잊지 않음 (BotFloorShown)
	"shown": {"HH_BOT_SHOWN": "1"},  # 다른 판에 그 고침만
	"two": {"HH_BOT_TWO": "1"},  # 대장 둘 (BotTwoBoss)
	"ally": {"HH_BOT_ALLY": "1"},  # 부르기 단추 둘 (BotAlly)
	"noally": {"HH_BOT_ALLY": "none"},
	"pull60": {"HH_PULL_FLOOR": "0.60"},  # 당겨진 뒤 타의 바닥 (재기 가지 전용)
	"pull50": {"HH_PULL_FLOOR": "0.50"},
	"waki60": {"HH_PULL_FLOOR": "0.60", "HH_PULL_ONLY": "부채바람 세 자락"},  # 와키자카의 세 자락만
	"waki50": {"HH_PULL_FLOOR": "0.50", "HH_PULL_ONLY": "부채바람 세 자락"},
	"spear60": {"HH_SPEAR_TELL": "0.60"},  # 사키노 3단 찌르기 2·3타 (재기 가지 전용)
	"spear50": {"HH_SPEAR_TELL": "0.50"},
	"storm": {"HH_BOT_STORM": "1"},  # 물결 정예에게 칼바람 (BotEliteStorm)
	"keg": {"HH_BOT_KEG": "1"},  # 붙은 통을 알아챈 뒤 비킴 (BotKegSee)
}
const TAGS := ["[vs-game]", "[bot]", "[vs-hits]", "[hit-share]", "[vs-rec]", "[hunt]", "[hunt-dmg]", "[vs-surv]", "[vs-surv-lv]", "[vs-waves]", "[bot-hop]"]

const SCRIPTS := {"": "game_autopilot.gd", "surv": "surv_sim.gd", "hunt": "ap/hunt_run.gd"}

var _wait: Array = []  # [갈래, 씨앗, 손, 칸]
var _run: Array = []  # [pid, 갈래, 씨앗, 기록 파일, 칸, 시작]
var _bad := 0


## 순수: 이 씨앗을 맡은 손 이름.
static func hand_for(ver: String, seed_no: int, base: int, per: int, who: Array = BotPersona.PANEL) -> String:
	@warning_ignore("integer_division")
	var k := (seed_no - base) / (7 * maxi(per, 1))
	return "%spersona%d" % [ver, int(who[posmod(k, who.size())])]


## 순수: 차례로 돌 사람들 (HH_PAIR_WHO=21.24.20 = 서툰·보통·능숙 층, 비면 기준 여덟).
static func who_of(ask: String) -> Array:
	return Array(ask.split(".", false)) if ask != "" else BotPersona.PANEL


static func _env(key: String, other: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else other


## 순수: 돌릴 칸들. 칸을 안 적었으면 전장 하나 × 영웅마다 (HH_AP_HERO는 '-'로 여럿, 비면 전장 주인).
static func cells_of(ask: String, stage: String, heroes: String) -> PackedStringArray:
	if ask != "":
		return ask.split(".", false)
	var out := PackedStringArray()
	for h in heroes.split("-", heroes == ""):
		out.append(stage + "-" + h)
	return out


## 순수: 이 칸을 돌릴 도구 (청한 것이 먼저, 끝없는 싸움 전장은 버틴 시간 줄까지 내는 surv).
static func tool_for(ask: String, cell: String) -> String:
	return SCRIPTS["surv" if ask == "" and cell.get_slice("-", 0) == "survival_field" else ask]


func _initialize() -> void:
	var base := int(OS.get_environment("HH_AP_SEED_BASE"))
	for k in int(_env("HH_AP_SEED_N", "1")):
		var s := base + 7 * k
		for cell in cells_of(OS.get_environment("HH_PAIR_CELLS"), OS.get_environment("HH_AP_STAGE"), OS.get_environment("HH_AP_HERO")):
			for arm in _env("HH_PAIR_ARMS", "base.focus").split(".", false):
				if not ARMS.has(arm) or not SCRIPTS.has(OS.get_environment("HH_PAIR_SCRIPT")):
					push_error("[pair] 모르는 갈래나 도구: " + arm)
					quit(1)
					return
				_wait.append([arm, s, hand_for(_env("HH_PAIR_HAND", "v20"), s, int(_env("HH_PAIR_BASE", "11")), int(_env("HH_PAIR_PER", "3")), who_of(OS.get_environment("HH_PAIR_WHO"))), cell])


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
	var file := OS.get_user_data_dir().path_join("pair_%s_%d_%s.txt" % [g[0], g[1], g[3]])
	var env := {"HH_BOT_LIST": "", "HH_BOT": g[2], "HH_AP_SEED_BASE": str(g[1]), "HH_AP_SEED_N": "1",
		"XDG_DATA_HOME": OS.get_user_data_dir().path_join("home_%s_%d_%s" % [g[0], g[1], g[3]]),
		"HH_AP_STAGE": (g[3] as String).get_slice("-", 0), "HH_AP_HERO": (g[3] as String).get_slice("-", 1)}  # 저장 파일이 판끼리 안 섞이게
	env.merge(ARMS[g[0]], true)
	if env.has("ver"):
		env["HH_BOT"] = String(env["ver"]) + BotHands.base_of(g[2])
		env.erase("ver")
	var head := ""
	for k: String in env:
		head += "%s='%s' " % [k, env[k]]
	var fps := OS.get_environment("HH_FIXED_FPS")
	var cmd := "%s timeout -k 30s %sm '%s' --headless --path '%s' %s -s res://tools/sim/%s > '%s' 2>&1" % [head, _env("HH_PAIR_MIN", "15"), OS.get_executable_path(),
		ProjectSettings.globalize_path("res://"), "--fixed-fps " + fps if fps != "" else "", tool_for(OS.get_environment("HH_PAIR_SCRIPT"), g[3]), file]
	return [OS.create_process("bash", ["-c", cmd]), g[0], g[1], file, g[3], Time.get_ticks_msec()]


func _done(x: Array) -> void:
	var games := 0
	var errs := 0
	for l in FileAccess.get_file_as_string(x[3]).split("\n"):
		for t: String in TAGS:
			if l.begins_with(t):
				print("%s %s%s" % [t, x[1], l.trim_prefix(t)])
				games += 1 if t == "[vs-game]" and l.contains(": WIN ") or t == "[vs-game]" and l.contains(": LOSE ") or t in ["[hunt]", "[vs-surv]"] else 0
		if l.contains("SCRIPT ERROR") or l.contains("Parse Error"):
			errs += 1
			print("[pair-err] %s seed %d: %s" % [x[1], x[2], l])
	games = mini(games, 1) if tool_for(OS.get_environment("HH_PAIR_SCRIPT"), x[4]) != SCRIPTS[""] else games  # 끝없는 싸움·사냥은 한 판에 줄이 여럿
	_bad += 1 if games != 1 or errs > 0 else 0
	print("[pair] %s seed %d: 판 %d, 오류 %d, %d초" % [x[1], x[2], games, errs, (Time.get_ticks_msec() - int(x[5])) / 1000])
