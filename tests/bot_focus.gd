class_name BotFocus
extends RefCounted
## 봇 22-사람 후보 1 (12-26): 한 번에 하나씩 판단한다 (HH_BOT_FOCUS=1, 끄면 셈만 하고 판은 봇 20 그대로).
## 앞 봇은 예고 여럿을 저마다의 반응 시간으로 동시에 알아챘다. 사람은 어떻게 할지 고르는 일이 한 줄이라, 하나를 고르는 동안 뜬 다음 것은 그만큼 밀린다.
##  맞을 자리의 예고만 줄에 선다. 앞 판단이 끝날 때까지 기다린 만큼 늦게 알아챈다 (간격이 벌어진 만큼 덜 밀림 = 한 줄 모형의 표준 셈).
##  앞 예고를 피해 내닫을 자리가 새 예고도 벗어나면 한 판단이다: 밀리지도, 줄을 늘리지도 않는다.
##  대장은 그 공격을 본 수만큼 (BotPose.known, 그 손의 pose_learn) LOW 쪽으로 줄어든다. 놓친 예고는 줄에 서지 않는다.
## 폭 [짐작 — 두 끝만 연구에서 빌림]: 두 과제를 36번 익힌 여섯 사람의 밀림이 0.35초에서 0.04초로 줄었다 (Van Selst 1999, 초록).
##  소리에 말하기 + 그림에 누르기라는 다른 과제이고, 여기서는 둘 다 피하기다. 이 게임의 사람에게서 잰 값이 아니다.
##  견주기: HH_BOT_FOCUS_MAX=0.56 = 서로 다른 두 누르기를 동시에 (Klaffehn 2018, 859명).

const LOW := 0.04
const HIGH := 0.35

static var ON: bool = OS.get_environment("HH_BOT_FOCUS") == "1"
static var TOP: float = float(OS.get_environment("HH_BOT_FOCUS_MAX")) if OS.get_environment("HH_BOT_FOCUS_MAX") != "" else HIGH
static var c := {}
static var ONE: bool = OS.get_environment("HH_BOT_FOCUS_ONE") != "0"  ## 0 = 함께 피할 것도 따로 판단 (견주기: 가장 크게 밀리는 끝)
static var _k := HIGH
static var _live: Array = []  # 아직 안 끝난 맞을 예고: [공격, 판단이 끝나는 때, 피해 내닫을 자리]
static var _met := {}


## 셈: threat 맞을 예고 · over 다른 맞을 예고가 떠 있을 때 뜬 것 · open 그 가운데 앞 판단이 아직 안 끝난 것 = one 한 번에 함께 피할 것 + queued 밀린 것 (끈 봇에서는 밀렸을 것)
## first_n = 첫 밀림까지 적힌 맞은 기록 줄 수 (두 갈래가 그 앞까지 같은지 보는 데)
## late = 알아채기 전 맞음 [모두, 겹쳐 뜬 것, 그 가운데 한 판단, 밀린 것, 밀리지 않았으면 알아챘을 것]
static func reset() -> void:
	c = {"on": ON, "k": 0.0, "threat": 0, "over": 0, "open": 0, "one": 0, "queued": 0, "wait_s": 0.0, "first_n": -1, "late": [0, 0, 0, 0, 0], "late_dmg": [0, 0, 0, 0, 0]}
	_live = []
	_met = {}
	_k = BotPersona.axis_of(BotPersona.index_of(BotHands.NAME), "fo_k", [LOW, TOP, -0.5, 0.0, 1.0])
	c["k"] = snappedf(_k, 0.001)


## 순수: 판단 하나에 드는 시간. m = 익숙함 0~1.
static func cost(k: float, m: float) -> float:
	return lerpf(k, minf(LOW, k), clampf(m, 0.0, 1.0))


## 이 공격을 얼마나 익혔나 (대장만, 앞 난이도에서 본 수는 BotPose와 같게).
static func _known(e: Enemy, d: EnemyAttackData, name: String) -> float:
	if e == null or e.data == null or not e.data.is_boss or not BotHands.P.has("pose_learn"):
		return 0.0
	var before := BotPose.SEEN_BOSS * maxi(e.difficulty_mode, 0) if d.draw_name == "" and not BotPose.ZERO else 0
	var seen := int(_met.get(name, before))
	_met[name] = seen + 1
	return BotPose.known(BotHands.f("pose_learn"), seen)


## 피해 내닫으면 설 자리.
static func landing(a: EnemyAttack, pos: Vector2, dash_px: float) -> Vector2:
	return pos + (SimDodge.side(a.aim_dir, pos - a.aim_origin) if a.is_shoot() else SimDodge.escape_dir(a, pos)) * dash_px


## 새로 볼 예고 하나 (BotEyes, 놓치지 않은 것만): 앞 판단 때문에 더 기다릴 시간 (초). 끄면 셈만 하고 0.
## 아직 안 드러난 떨어질 자리는 짚은 자리로 본다 (HH_BOT_HIDDEN).
static func meet(info: Dictionary, a: EnemyAttack, pos: Vector2, dash_px: float, now: float) -> float:
	var n := BotSwap.mark()
	if BotSight.HIDE and info.get("e") != null and BotSight.unseen_spot(a):
		BotSwap.put(a, &"target_point", BotSight.guess_center(a.data, BotSight.at(info["e"]), pos))
	var wait := _meet(info, a, pos, dash_px, now)
	BotSwap.back_to(n)
	return wait


static func _meet(info: Dictionary, a: EnemyAttack, pos: Vector2, dash_px: float, now: float) -> float:
	if c.is_empty():
		reset()
	if bool(info["missed"]) or not SimDodge.sees(a, pos):
		return 0.0
	c["threat"] += 1
	_live = _live.filter(func(x: Array) -> bool: return (x[0] as EnemyAttack).state == EnemyAttack.State.WINDUP and x[0] != a)
	var e: Enemy = info.get("e")
	var need := cost(_k, _known(e, a.data, String(info["name"])))
	info["fo_over"] = not _live.is_empty()
	c["over"] += 1 if info["fo_over"] else 0
	var open := _live.filter(func(x: Array) -> bool: return float(x[1]) > now)
	c["open"] += 1 if not open.is_empty() else 0
	if ONE and open.any(func(x: Array) -> bool: return not SimDodge.sees(a, x[2])):
		c["one"] += 1
		info["fo_one"] = true
		return 0.0
	var free := now
	for x: Array in open:
		free = maxf(free, float(x[1]))
	var wait := free - now
	_live.append([a, free + need, landing(a, pos, dash_px)])
	if wait <= 0.0:
		return 0.0
	info["fo_wait"] = wait
	c["queued"] += 1
	c["wait_s"] += wait
	if int(c["first_n"]) < 0:
		c["first_n"] = _records()
	if not ON:
		return 0.0
	if info.has("sound_at"):  # 소리·번쩍으로 먼저 알아채는 길도 같은 줄이다
		info["sound_at"] = float(info["sound_at"]) + wait
		info["flash_react"] = float(info["flash_react"]) + wait
	return wait


static func _records() -> int:
	var tree := Engine.get_main_loop() as SceneTree
	var log := tree.current_scene.get_node_or_null("HitRecordLog") as HitRecordLog if tree and tree.current_scene else null
	return log.header().size() + log.lines.size() if log else 0


## 알아채기 전에 맞았다 (BotHitWhy의 late): 겹침 때문인가.
static func on_late(info: Dictionary, amount: int, at: float) -> void:
	if c.is_empty():
		return
	var wait := float(info.get("fo_wait", 0.0))
	var is_so: Array[bool] = [true, bool(info.get("fo_over", false)), bool(info.get("fo_one", false)), wait > 0.0, ON and wait > 0.0 and at >= float(info["notice"]) - wait]
	for i in is_so.size():
		if is_so[i]:
			c["late"][i] += 1
			c["late_dmg"][i] += amount
