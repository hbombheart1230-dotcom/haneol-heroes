class_name BotAlly
extends RefCounted
## 봇이 부르기 단추 둘을 스스로 누른다 (12-26 넓히기, HH_BOT_ALLY=1): 함께 싸우기(HomeSummonButton, 원정·사냥)와 아군 장면(AllyCallButton).
## 그 전 봇: 함께 싸우기는 한 번도 안 불렀고, 아군 장면은 게임이 시뮬 시계를 보고 찬 그 틱에 저절로 눌렀다 (AllyCallButton._physics_process) — 사람 손이 아니다.
##  HH_BOT_ALLY=1 켬 · none 둘 다 안 부름 (견줌용) · 비움 = 예전 그대로.
## 무엇을 보나: 단추가 켜졌나, 화면 안의 적 수, 화면 안의 적장(중장·대장), 제 체력, 마지막 물결인가 — 모두 화면에 있는 것.
## 언제: 단추를 알아본 뒤 (al_eye), LOOK초쯤마다 한 번씩 때를 매겨 문턱(al_bar)을 넘으면. 오래 들고 있을수록 문턱이 가까워진다 (al_wait).
##   잘하는 사람은 매김이 덜 흔들리고(al_noise), 대장 앞에서 다시 차는 것을 안다(al_know): 마지막 물결에 아끼지 않는다.
## 어떻게: 한 엄지 — 피할 일·답·모으기가 없을 때만 손을 떼어 누르고, 그동안 (al_press초) 걷기·내닫기·치기를 못 한다. 게임의 누름 길 (handle_touch) 그대로.
## 값은 모두 [약함]: 사람 자료가 아니라 폭만 정한 것이고, 이김 수나 누구의 기록에도 맞추지 않았다.

## [낮은 끝, 높은 끝, g 부하, s 부하, 치우침 k] (BotPersona.AXES와 같은 꼴).
const AXES := {
	"al_eye": [0.4, 1.0, 0.5, 0.0, 1.0],     # 켜진 단추를 알아보는 몫 (AGAIN초마다 다시)
	"al_bar": [0.7, 1.2, 0.0, -0.4, 1.0],    # 이 점수를 넘으면 부른다. 욕심 많은 사람은 일찍
	"al_noise": [0.05, 0.6, -0.5, 0.0, 1.0], # 때를 잘못 재는 폭
	"al_low": [0.2, 0.6, 0.0, -0.3, 1.0],    # 이 체력 아래면 급하다
	"al_wait": [20.0, 150.0, -0.3, 0.0, 1.0],# 이만큼 들고 있으면 그냥 쓴다 (초)
	"al_know": [0.0, 1.0, 0.5, 0.0, 1.0],    # 0.5 위 = 대장이 나타나면 다시 차는 것을 안다
	"al_press": [0.25, 0.6, -0.5, 0.0, 1.0], # 엄지를 옮겨 누르고 돌아오는 시간 (초)
}
const LOOK := 1.0
const AGAIN := 12.0
const FINGER := 9
const CROWD := 10.0  ## 화면 안 적이 이만큼이면 무리만으로 문턱 1
const TOUCH := 0.08  ## 단추에 닿아 있는 시간 (게임 tap_max_time 0.45 안)

static var MODE: String = OS.get_environment("HH_BOT_ALLY")
static var c := {}
## 단추 이름 → {"lit": 켜진 때, "n": 몇 번째 켜짐, "eye": 알아본 때(INF = 아직), "k": 다시 본 번째, "look": 다음에 때를 잴 때, "l": 잰 번째}
static var _b := {}
static var _busy_until := -INF
static var _down_at := INF
static var _up_at := INF
static var _press: Control
static var _why := {}


static func on() -> bool:
	return MODE == "1" and BotHands.ON


static func reset() -> void:
	c = {"calls": [], "lit": {"summon": 0, "scene": 0}, "failed": 0, "press_hits": 0}
	_b = {}
	_busy_until = -INF
	_down_at = INF
	_up_at = INF
	_press = null
	_why = {}


## 판의 단추가 생길 때 (game_autopilot): 시뮬에서 저절로 누르는 틱을 끈다. 충전은 tick이 대신 굴린다.
static func on_node(n: Node) -> void:
	if MODE in ["1", "none"] and n is AllyCallButton:
		n.ready.connect(n.set_physics_process.bind(false), CONNECT_ONE_SHOT)


static func add_axes(p: Dictionary, who: int) -> void:
	if MODE == "1":
		for k: String in AXES:
			p[k] = snappedf(BotPersona.axis_of(who, k, AXES[k]), 0.001)


## 순수: 지금 부를 만한가 (1 = 보통 문턱). scene = 아군 장면 (대장에게는 피해 0, 중장 절반이라 무리에만 값지다).
static func worth(scene: bool, foes: int, captain: bool, boss: bool, low: bool) -> float:
	var s := foes / CROWD
	if boss:
		s += 0.0 if scene else 1.0
	elif captain:
		s += 0.3 if scene else 0.8
	return s + (0.6 if low else 0.0)


## 순수: 부를까. waited = 켜진 뒤 들고 있은 초, spare = 마지막 물결이고 다시 차는 것을 안다. 아무도 없으면 안 부른다.
static func calls(p: Dictionary, score: float, waited: float, spare: bool, foes: int, z: float) -> bool:
	if foes <= 0:
		return false
	return score + float(p["al_noise"]) * z + waited / maxf(float(p["al_wait"]), 1.0) + (0.5 if spare else 0.0) >= float(p["al_bar"])


## 엄지가 단추에 가 있나 (BotDecision 맨 앞): 누르고 떼는 일을 여기서 한다. true면 이 틱의 손은 없다.
static func pressing(now: float) -> bool:
	if not on() or now >= _busy_until:
		return false
	if is_instance_valid(_press):
		if now >= _down_at:
			_down_at = INF
			BotSwap.real(Callable(_press, &"handle_touch").bind(FINGER, _press.call(&"center"), true, now))
		elif now >= _up_at:
			_up_at = INF
			var before := _left(_press)
			BotSwap.real(Callable(_press, &"handle_touch").bind(FINGER, _press.call(&"center"), false, now))
			if _left(_press) < before:
				c["calls"].append(_why)
			else:
				c["failed"] += 1
	return true


## 때 재기 (피할 일이 없는 틱에만 부른다). 누르러 가기 시작했으면 true.
static func consider(bot: StageSim, list: Array, wave: String, now: float) -> bool:
	if not on():
		return false
	if c.is_empty():
		reset()
	var p := bot.player
	var m := p.get_tree().current_scene if p.is_inside_tree() else null
	var hud: Node = m.get(&"hud") if m else null
	if hud == null or p.health == null or p.is_dead():
		return false
	var see := {}
	for kind: String in ["summon", "scene"]:
		var b := _button(hud, kind)
		if b == null or not bool(b.call(&"shown")):
			continue
		if not _ready_now(b):
			_b.erase(kind)  # 다 썼다: 다시 켜지면 새로 알아봐야 한다
			continue
		if _noticed(kind, now):
			see[kind] = b
	if see.is_empty():
		return false
	var view := BotHeal.view_of(p)
	var foes := 0
	var boss := false
	var captain := false
	for e: Enemy in list:
		if e.data and view.has_point(BotSight.at(e)):
			foes += 1
			boss = boss or e.data.is_boss
			captain = captain or e.data.boss_feel != null
	var ratio := float(p.health.current) / maxf(float(p.health.max), 1.0)
	var low := ratio <= BotHands.f("al_low")
	var w: WaveRunner = bot.spawner.waves if bot.spawner else null
	var spare := BotHands.f("al_know") > 0.5 and wave != "boss" and w != null and w.is_last()
	for kind: String in see:
		var st: Dictionary = _b[kind]
		if now < float(st["look"]):
			continue
		st["l"] += 1
		st["look"] = now + LOOK * BotRng.range_f(&"al_look", [kind.hash(), st["n"], st["l"]], 0.6, 1.4)
		var s := worth(kind == "scene", foes, captain, boss, low)
		if not calls(BotHands.P, s, now - float(st["lit"]), spare, foes, BotRng.n(&"al_noise", [kind.hash(), st["n"], st["l"]])):
			continue
		_press = see[kind]
		var t := BotHands.f("al_press")
		_down_at = now + t * 0.5
		_up_at = _down_at + TOUCH
		_busy_until = now + maxf(t, t * 0.5 + TOUCH + 0.05)
		_why = {"k": kind, "t": snappedf(float(m.state.elapsed), 0.1), "w": wave, "foes": foes, "cap": captain, "boss": boss, "hp": snappedf(ratio, 0.01),
			"held": snappedf(now - float(st["lit"]), 0.1), "s": snappedf(s, 0.01)}
		return true
	return false


## 켜진 단추를 알아봤나. 켜질 때마다 한 번 굴리고, 못 봤으면 AGAIN초마다 다시. 알아채는 데는 제 반응만큼 걸린다.
static func _noticed(kind: String, now: float) -> bool:
	if not _b.has(kind):
		c["lit"][kind] += 1
		_b[kind] = {"lit": now, "n": c["lit"][kind], "eye": INF, "k": 0, "next": now, "look": now, "l": 0}
	var st: Dictionary = _b[kind]
	if float(st["eye"]) == INF and now >= float(st["next"]):
		st["k"] += 1
		st["next"] = now + AGAIN
		if BotRng.f(&"al_eye", [kind.hash(), st["n"], st["k"]]) < BotHands.f("al_eye"):
			var re: Array = BotHands.P["react"]
			st["eye"] = now + BotRng.range_f(&"al_react", [kind.hash(), st["n"]], float(re[0]), float(re[1]))
			st["look"] = st["eye"]
	return now >= float(st["eye"])


static func _button(hud: Node, kind: String) -> Control:
	if kind == "summon":
		return hud.get(&"summon_button") as Control
	for n in hud.get_children():
		if n is AllyCallButton:
			return n
	return null


## 누를 수 있게 켜진 모습인가 (흐리지 않음). 시계 충전 규칙이면 여기서 굴린다 (저절로 누르는 틱을 껐으므로).
static func _ready_now(b: Control) -> bool:
	if b is AllyCallButton:
		(b as AllyCallButton).rules.tick(BotDecision.DT)
		return (b as AllyCallButton).rules.ready()
	return not (b as HomeSummonButton).spent() and (b as HomeSummonButton).rules.can_use()


static func _left(b: Control) -> int:
	return (b as AllyCallButton).rules.left() if b is AllyCallButton else (b as HomeSummonButton).rules.charges


## 맞음 (BotMetrics): 누르러 간 사이 맞은 수.
static func on_hit(now: float) -> void:
	if on() and not c.is_empty() and now < _busy_until:
		c["press_hits"] += 1
