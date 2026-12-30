class_name BotHitWhy
extends RefCounted
## 봇이 왜 맞았나 · 여러 중장 사이에서 어디 서 있나 (12-25, 셋째 물결에서 많이 지는 까닭 찾기). 읽기만 한다 — 움직임도 난수도 안 바꾸므로 앞 봇의 판도 그대로다.
## 맞은 순간 그 적의 예고를 봇이 어떻게 알고 있었는지로 가른다 (BotEyes의 정보 사전). [bot] 줄 why = {물결: {까닭: [수, 피해]}}.
##  none 예고 정보 없음 (화면 밖·장판·몸통) · misread 처음 보는 수를 잘못 짚음 · missed 놓침 · late 알아채기 전
##  calm = 안 맞을 줄 앎: calm_in 끝날 때 사실은 범위 안 · 끝날 때는 밖이었는데 calm_dash 제 내닫기로 들어감, calm_walk 걸어 들어감, calm_still 거의 그 자리 (탄·따라오는 몸)
##  wait 끝 무렵에 내닫으려 기다리다 · empty 내닫을 칸 없음 · dashed 내닫았는데 맞음 · walk 걸어 나가다
## crowd = {물결: [중장(정예)이 둘 넘게 산 초, 그 가운데 둘 넘게 CLOSE 안인 초, 노리는 적을 바꾼 수, 내닫기 수, 중장들 가운데 쪽으로 (45도 안), 바깥쪽으로, 옆으로, 가장 가까운 중장 거리 합 ×초]}

const KEEP := 1.5  ## 끝난 예고를 이만큼 더 둔다 (초, 날아가는 탄)
const CLOSE := 250.0  ## 중장의 한 걸음 공격이 닿는 거리쯤 [짐작]

static var wave := ""
static var c := {}
static var crowd := {}
static var _past := {}
static var _aim := 0
static var _was_dash := false


static func reset() -> void:
	c = {}
	crowd = {}
	_past = {}
	wave = ""
	_aim = 0
	_was_dash = false


## 끝난 예고를 적어 둔다 (BotEyes가 지우기 바로 전).
static func ended(inf: Dictionary, pos: Vector2, now: float) -> void:
	if is_instance_valid(inf["e"]):
		var a: EnemyAttack = (inf["e"] as Enemy).attack
		inf["end_pos"] = pos
		inf["end_in"] = a != null and not a.is_shoot() and a.contains(pos)
		_past[(inf["e"] as Enemy).get_instance_id()] = [now, inf]


## 순수: 까닭 하나. inf가 비면 none.
static func why(inf: Dictionary, now: float) -> String:
	if inf.is_empty():
		return "none"
	if bool(inf["missed"]):
		return "misread" if bool(inf.get("misread", false)) else "missed"
	if float(inf["notice"]) > now:
		return "late"
	if bool(inf.get("no_dash", false)):
		return "held" if bool(inf.get("nd_full", false)) else "empty"
	match String(inf["plan"]):
		"dashed":
			return "dashed"
		"walk", "now":
			return "walk"
		"dash":
			return "wait"
	return "calm"


## 순수: calm을 더 가른다. inside = 예고가 끝날 때 범위 안, dash = 마지막 내닫기 뒤 흐른 시간, moved = 끝난 뒤 움직인 거리.
static func calm(inside: bool, dash: float, moved: float) -> String:
	if inside:
		return "calm_in"
	return "calm_dash" if dash < 0.4 else ("calm_walk" if moved > 30.0 else "calm_still")


## 셈만 (12-28, calm_in이 봇의 눈 탓인가): 알아챘고 맞을 자리 안인데 아직 아무 일도 안 정한 예고마다, 이 틱에 피하기 판단을 했나 (봄) 무엇에 밀려 걸렀나.
static func skip(seen: Array, p: Player, what: String, dt: float) -> void:
	for inf: Dictionary in seen:
		var a: EnemyAttack = inf["a"]
		if a.state == EnemyAttack.State.WINDUP and not a.is_shoot() and String(inf["plan"]) in ["", "calm"] and a.contains(p.global_position):
			var s: Dictionary = inf.get_or_add("skip", {})
			s[what] = snappedf(float(s.get(what, 0.0)) + dt, 0.001)


static func on_hit(p: Player, src: Variant, cause: String, amount: int, now: float) -> void:
	var inf := {}
	var at := now
	if cause in ["attack", "arrow", "mark"] and is_instance_valid(src) and src is Enemy:
		var e := src as Enemy
		var id := e.get_instance_id()
		if BotEyes._info.has(e.attack):
			inf = BotEyes._info[e.attack]
		elif _past.has(id) and now - float(_past[id][0]) <= KEEP:
			at = float(_past[id][0])
			inf = _past[id][1]
	var k := why(inf, at)
	if k == "calm":
		var e := inf["e"] as Enemy
		var live := not inf.has("end_pos")  # 예고가 막 끝난 틱에 맞음: 지금 자리로 본다
		k = calm((not e.attack.is_shoot() and e.attack.contains(p.global_position)) if live else bool(inf["end_in"]), p._since_dash_start, 0.0 if live else p.global_position.distance_to(inf["end_pos"]))
	elif k == "late":
		BotFocus.on_late(inf, amount, at)
	elif k == "none" and cause != "attack":
		k = "none_" + cause
		if cause == "mark":
			inf = {"name": BotMarkOwner.name_of(BotMetrics._struck_mark(p.global_position))}  # 셈만: 줄의 이름 칸
	BotWindow.on_hit(p, wave, inf, k, cause in ["attack", "arrow", "mark"], amount, at)
	var w: Dictionary = c.get_or_add(wave, {})
	var x: Array = w.get_or_add(k, [0, 0])
	x[0] += 1
	x[1] += amount


## 순수: 가운데를 볼 때 내닫는 쪽 — 4 가운데로, 5 바깥으로, 6 옆으로 (crowd 칸 번호).
static func side(dir: Vector2, to_mid: Vector2) -> int:
	var d := dir.normalized().dot(to_mid.normalized())
	return 4 if d > 0.707 else (5 if d < -0.707 else 6)


## 매 틱 (BotDecision 앞쪽): 정예가 둘 넘게 살아 있는 동안만.
static func watch(p: Player, list: Array, dt: float) -> void:
	var dashing := p.is_dashing()
	var started := dashing and not _was_dash
	_was_dash = dashing
	var pos := p.global_position
	var mid := Vector2.ZERO
	var n := 0
	var close := 0
	var low := INF
	var id := 0
	for e: Enemy in list:
		if e.data == null or not e.data.is_elite or e.data.is_boss:
			continue
		var d := e.global_position.distance_to(pos)  # 참자리: 셈만
		n += 1
		mid += e.global_position  # 참자리: 셈만
		close += 1 if d <= CLOSE else 0
		if d < low:
			low = d
			id = e.get_instance_id()
	if n < 2:
		return
	var x: Array = crowd.get_or_add(wave, [0.0, 0.0, 0, 0, 0, 0, 0, 0.0])
	x[0] += dt
	x[1] += dt if close >= 2 else 0.0
	x[2] += 1 if id != _aim and _aim != 0 else 0
	x[7] += low * dt
	_aim = id
	if started:
		x[3] += 1
		x[side(p._dash_dir, mid / n - pos)] += 1
