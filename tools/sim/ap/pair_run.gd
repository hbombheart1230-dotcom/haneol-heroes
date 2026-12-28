extends SceneTree
## 같은 씨앗 짝 (봇 22-사람, 12-26): 판마다 새 프로세스로 진짜 게임을 돌리고 (둘째 판부터는 짝이 어긋난다), 견줄 두세 갈래를 같은 기계에서 돌린다.
## env: HH_PAIR_ARMS=base.focus (점으로, 아래 ARMS), HH_PAIR_HAND=v20 (판 번호), HH_PAIR_BASE=11 (사람을 정하는 첫 씨앗), HH_PAIR_PER=3 (한 사람의 씨앗 수), HH_PAIR_JOBS=4 (함께 돌릴 판), HH_PAIR_TURN=1 (칸마다 사람을 한 칸씩 돌려 앉힘: 같은 씨앗을 늘 같은 사람이 하지 않게. 옛 기록과 짝지을 때는 비운다).
## 씨앗은 HH_AP_SEED_BASE·HH_AP_SEED_N (작업마다 ci_seeds.py가 나눔), 사람은 BotPersona.PANEL 여덟을 차례로 (HH_PAIR_HAND=v25면 BotPeople.ALL 스물넷). 나머지 HH_ 환경은 game_autopilot 그대로.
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
	"bot23": {"ver": "v23"},  # 봇 23: 손과 눈 바로잡기 여덟 (BotVersion.AT_23)
	"bot24": {"ver": "v24"},  # 봇 24: 사람보다 빠르던 손 둘을 잰 값으로 (BotPace)
	"bot24b": {"ver": "v24", "HH_BOT_TAPSENSE": "1"},  # 제 손이 느린 줄 알고 고른다 (BotTapSense)
	"bot25": {"ver": "v25"},  # 봇 25: 손 버릇도 사람마다, 스물네 사람 (BotPeople)
	"both": {"ver": "v25", "HH_BOT_BOTH": "1"},  # 봇 25의 고장 하나 고침: 바닥 위험을 비키는 중에도 적의 예고를 본다 (BotBothEyes, 42절)
	"run": {"ver": "v25", "HH_BOT_BOTH": "1", "HH_BOT_RUN": "1"},  # both에 달려오는 돌진을 닿을 때까지 보기만 더함 (게임의 때리는 때가 바뀜, BotRun, 48절)
	"lateband": {"ver": "v25", "HH_BOT_LATEBAND": "1"},  # 봇 25에 줄이 친 뒤 남은 띠를 보기만 더함 (BotLateBand, 오시와케 어려움 짝)
	"tied": {"ver": "v25", "HH_BOT_TAPFLICK": "0"},  # 톡 뒤 튕기기 고침 앞의 봇 25 (36절·37절의 48판과 96판)
	"quick": {"ver": "v25", "HH_BOT_REACTX": "0.5"},  # 봇 25에서 알아채는 시간만 절반 (BotReactCut, 37절)
	"noflickgap": {"ver": "v24", "HH_BOT_FLICKGAP": "0"},  # 봇 24에서 하나씩 뺌
	"nowalktap": {"ver": "v24", "HH_BOT_WALKTAP": "0"},
	"lift": {"ver": "v221", "HH_BOT_LIFT": "1"},  # 봇 23 손 (BotLift): 모으던 손을 떼야 튕긴다
	"tap": {"ver": "v221", "HH_BOT_TAP": "1"},  # 톡이 모으기 시작을 늦춘다
	"redash": {"ver": "v221", "HH_BOT_REDASH": "1"},  # 못 나간 내닫기를 다시
	"hands": {"ver": "v221", "HH_BOT_LIFT": "1", "HH_BOT_TAP": "1", "HH_BOT_REDASH": "1"},
	"hands10": {"ver": "v221", "HH_BOT_LIFT": "1", "HH_BOT_TAP": "1", "HH_BOT_REDASH": "1", "HH_BOT_GAP": "0.10"},
	"hands20": {"ver": "v221", "HH_BOT_LIFT": "1", "HH_BOT_TAP": "1", "HH_BOT_REDASH": "1", "HH_BOT_GAP": "0.20"},
	"shown": {"HH_BOT_SHOWN": "1"},  # 다른 판에 그 고침만
	"resee": {"HH_BOT_RESEE": "1"},  # 봇 23 조각: 자세가 반격으로 바뀌면 새로 알아챔 (BotEyes.swapped)
	"hidden": {"HH_BOT_HIDDEN": "1"},  # 봇 23 눈: 숨은 정보가 비키기에 안 샘 (BotSight)
	"track": {"HH_BOT_TRACK": "1"},  # 겨눔을 늦게 따라가고 화면 밖은 모름 (BotSight)
	"hear": {"HH_BOT_HEAR": "1"},  # 난 소리만 들음 (BotHear)
	"eyes": {"HH_BOT_HIDDEN": "1", "HH_BOT_TRACK": "1", "HH_BOT_HEAR": "1", "HH_BOT_RESEE": "1"},  # 넷 다
	"walkhand": {"HH_BOT_WALKHAND": "1"},  # 걷는 손: 쥐는 시간·방향·끝 짐작 오차 (BotWalkHand)
	"finger": {"HH_BOT_FINGER": "1"},  # 손짓이 모두 진짜 TouchController를 거친다 (BotFinger)
	"nofinger": {"HH_BOT_FINGER": "0"},  # 봇 23에서 이것만 끔
	"f21": {"HH_BOT_FINGER": "1", "HH_BOT": "v23persona21"},  # 서툰·보통·능숙 (12-26 합격 시험)
	"f24": {"HH_BOT_FINGER": "1", "HH_BOT": "v23persona24"},
	"f20": {"HH_BOT_FINGER": "1", "HH_BOT": "v23persona20"},
	"two": {"HH_BOT_TWO": "1"},  # 대장 둘 (BotTwoBoss)
	"ally": {"HH_BOT_ALLY": "1"},  # 부르기 단추 둘 (BotAlly)
	"noally": {"HH_BOT_ALLY": "none"},
}
const TAGS := ["[vs-game]", "[bot]", "[vs-hits]", "[hit-share]", "[vs-rec]", "[hunt]", "[hunt-dmg]", "[vs-surv]", "[vs-surv-lv]", "[vs-surv-dmg]", "[vs-surv-round]", "[vs-waves]", "[bot-hop]", "[foe-space]", "[grunt-how]"]

const SCRIPTS := {"": "game_autopilot.gd", "surv": "surv_sim.gd", "hunt": "ap/hunt_run.gd"}

var _wait: Array = []  # [갈래, 씨앗, 손, 칸]
var _run: Array = []  # [pid, 갈래, 씨앗, 기록 파일, 칸, 시작, 손]
var _bad := 0


## 순수: 이 씨앗을 맡은 손 이름.
static func hand_for(ver: String, seed_no: int, base: int, per: int) -> String:
	@warning_ignore("integer_division")
	var k := (seed_no - base) / (7 * maxi(per, 1))
	var who := people(ver)
	return "%spersona%d" % [ver, who[posmod(k, who.size())]]


static func people(ver: String) -> Array[int]:
	return BotPeople.ALL if ver == "v25" else BotPersona.PANEL


## 순수: 이 칸에서 사람을 몇 자리 돌릴지 (칸 이름만으로 정해 나눠 돌려도 같다). 한 칸 안에서는 여전히 모두가 같은 판 수.
static func turn_of(cell: String, on: bool, ver := "") -> int:
	return posmod(cell.hash(), people(ver).size()) if on else 0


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
				if not _known(arm) or not SCRIPTS.has(OS.get_environment("HH_PAIR_SCRIPT")):
					push_error("[pair] 모르는 갈래나 도구: " + arm)
					quit(1)
					return
				var per := int(_env("HH_PAIR_PER", "3"))
				var ver := _env("HH_PAIR_HAND", "v20")
				var seat := s + 7 * per * turn_of(cell, OS.get_environment("HH_PAIR_TURN") == "1", ver)
				_wait.append([arm, s, hand_for(ver, seat, int(_env("HH_PAIR_BASE", "11")), per), cell])


func _process(_dt: float) -> bool:
	for x: Array in _run.duplicate():
		if not OS.is_process_running(x[0]):
			_run.erase(x)
			_done(x)
	while _run.size() < int(_env("HH_PAIR_JOBS", "4")) and not _wait.is_empty():
		_run.append(_start(_wait.pop_front()))
	if _run.is_empty() and _wait.is_empty():
		_finish()
		print("[pair] 끝, 줄이 없거나 오류 난 판 %d" % _bad)
		quit(1 if _bad > 0 else 0)
		return true
	OS.delay_msec(200)
	return false


## 갈래가 있나 · 갈래의 환경 · 다 끝나고 할 일 (blind_gate.gd가 바꾼다).
func _known(arm: String) -> bool:
	return ARMS.has(arm)


func _arm(arm: String, _seed_no: int, _cell: String) -> Dictionary:
	return ARMS[arm]


func _finish() -> void:
	pass


func _start(g: Array) -> Array:
	var file := OS.get_user_data_dir().path_join("pair_%s_%d_%s.txt" % [g[0], g[1], g[3]])
	var env := {"HH_BOT_LIST": "", "HH_BOT": g[2], "HH_AP_SEED_BASE": str(g[1]), "HH_AP_SEED_N": "1",
		"XDG_DATA_HOME": OS.get_user_data_dir().path_join("home_%s_%d_%s" % [g[0], g[1], g[3]]),
		"HH_AP_STAGE": (g[3] as String).get_slice("-", 0), "HH_AP_HERO": (g[3] as String).get_slice("-", 1)}  # 저장 파일이 판끼리 안 섞이게
	env.merge(_arm(g[0], g[1], g[3]), true)
	if env.has("ver"):
		env["HH_BOT"] = String(env["ver"]) + BotHands.base_of(g[2])
		env.erase("ver")
	var head := ""
	for k: String in env:
		head += "%s='%s' " % [k, env[k]]
	var fps := OS.get_environment("HH_FIXED_FPS")
	var cmd := "%s timeout -k 30s %sm '%s' --headless --path '%s' %s -s res://tools/sim/%s > '%s' 2>&1" % [head, _env("HH_PAIR_MIN", "15"), OS.get_executable_path(),
		ProjectSettings.globalize_path("res://"), "--fixed-fps " + fps if fps != "" else "", tool_for(OS.get_environment("HH_PAIR_SCRIPT"), g[3]), file]
	return [OS.create_process("bash", ["-c", cmd]), g[0], g[1], file, g[3], Time.get_ticks_msec(), env["HH_BOT"]]


## 순수: 이 [bot] 줄이 맡긴 사람의 판이고, 그 사람의 손이 정말 걸렸나 (봇 25: 줄의 lift.people).
static func seated(line: String, hand: String) -> bool:
	if not line.contains(" bot=%s " % hand):
		return false
	if not hand.begins_with("v25"):
		return true
	var d: Variant = JSON.parse_string(line.substr(line.find(" | {") + 3))
	var who: Dictionary = d["lift"].get("people", {}) if d is Dictionary and d.has("lift") else {}
	return bool(who.get("ok", false)) and int(who["who"]) == int(hand.trim_prefix("v25persona"))


## 순수: 걷고 싶은데 톡 때문에 이만큼(초) 넘게 이어서 섰으면 손이 굳은 판이다 (12-26 관문이 찾음). 자리 잡고 치는 것은 안 센다.
const FROZEN := 30.0


static func frozen(line: String) -> float:
	var d: Variant = JSON.parse_string(line.substr(line.find(" | {") + 3))
	var hand: Dictionary = d["lift"].get("hand", {}) if d is Dictionary and d.has("lift") else {}
	var s := float(hand.get("stand_max", 0)) / 60.0
	return s if s > FROZEN else 0.0


func _done(x: Array) -> void:
	var games := 0
	var errs := 0
	var seats := 0
	for l in FileAccess.get_file_as_string(x[3]).split("\n"):
		for t: String in TAGS:
			if l.begins_with(t):
				print("%s %s%s" % [t, x[1], l.trim_prefix(t)])
				games += 1 if t == "[vs-game]" and l.contains(": WIN ") or t == "[vs-game]" and l.contains(": LOSE ") or t in ["[hunt]", "[vs-surv]"] else 0
		if l.begins_with("[bot] ") and seated(l, x[6]):
			seats += 1
			if (x[6] as String).begins_with("v25") and frozen(l) > 0.0:
				errs += 1
				print("[pair-err] %s seed %d %s: 손이 굳음, 걷고 싶은데 %.0f초를 이어 섰다 (%s)" % [x[1], x[2], x[4], frozen(l), x[6]])
		if l.contains("SCRIPT ERROR") or l.contains("Parse Error"):
			errs += 1
			print("[pair-err] %s seed %d: %s" % [x[1], x[2], l])
	games = mini(games, 1) if tool_for(OS.get_environment("HH_PAIR_SCRIPT"), x[4]) != SCRIPTS[""] else games  # 끝없는 싸움·사냥은 한 판에 줄이 여럿
	if (x[6] as String).begins_with("v25") and tool_for(OS.get_environment("HH_PAIR_SCRIPT"), x[4]) == SCRIPTS[""] and seats != 1:
		errs += 1
		print("[pair-err] %s seed %d %s: 맡긴 사람의 손이 안 걸렸다 (%s)" % [x[1], x[2], x[4], x[6]])
	_bad += 1 if games != 1 or errs > 0 else 0
	print("[pair] %s seed %d %s: 판 %d, 오류 %d, %d초, CPU %s" % [x[1], x[2], x[4], games, errs, (Time.get_ticks_msec() - int(x[5])) / 1000, OS.get_processor_name()])
