class_name BotLate
extends RefCounted
## 예고를 알아채기 전에 맞은 까닭 (12-26, BotHitWhy의 late를 더 가른다). 읽기만 한다 — 움직임도 난수도 안 바꾼다. [bot] 줄 late.
## 맞을 자리의 예고마다 (threat) 그리고 알아채기 전 맞음마다 (late [수, 피해]) 같은 표시를 센다. 맞은 쪽 몫이 더 커야 까닭이다.
##  둘레: off 화면 밖에서 시작 · cover 다른 적이나 영웅 그림에 가림 · multi 다른 예고도 보임 · behind 등 뒤 · swing 치던 중(느림·걷기 막힘) · charge 모으던 중 · hurt 맞은 직후
##    봇의 눈은 cover·behind·swing·charge를 모른다 (늦어지지 않는다). 그래도 세는 까닭: 사람이라면 늦을 자리가 얼마나 되는지.
##  봇이 늦은 몫: relook 놓쳤다가 다시 봄 · pose 바닥이 안 보여 몸짓으로 · slow 이번 반응이 제 평균보다 느림
##  short 예고가 뜬 때부터 맞을 때까지가 제 평균 반응보다 짧음 (다른 까닭이 없어도 못 알아챔)
##  before 그 예고가 아직 안 끝났는데 맞음 = 앞서 떠난 화살이나 앞 타에 맞은 것을 새 예고에 잘못 붙인 셈. 까닭을 가르지 않고 따로 둔다 (BotHitWhy의 late에는 들어 있다).
##  who = {공격: [맞음, 피해, 그 가운데 short]}
##  fix = 그 몫 하나만 없었으면 맞기 전에 알아챘을 수 (알아채는 것까지만이고, 피했을지는 모른다). 여럿에 함께 들 수 있다. alone = 어느 하나로도 안 되고 short도 아님.

const MARKS := ["off", "cover", "multi", "behind", "swing", "charge", "hurt", "relook", "pose", "slow", "short"]

const EARLY := 0.05  ## 예고가 이만큼 넘게 남았으면 그 예고의 타가 아니다 (초)

static var c := {}
static var _open := {}


static func reset() -> void:
	c = {"threat": {"n": 0}, "late": {"n": [0, 0]}, "fix": {}, "alone": [0, 0], "gap_s": 0.0, "span_s": 0.0, "before": {}, "who": {}}
	_open = {}


## 매 틱, 화면 밖 예고도: 언제 떴나.
static func open(a: EnemyAttack, now: float) -> void:
	var x: Array = _open.get(a, [])
	if x.is_empty() or int(x[0]) != a.windup_serial:
		_open[a] = [a.windup_serial, now]


## 처음 본 순간 (BotEyes가 알아챌 때를 다 정한 뒤). delay = 이번 반응 (꼬리·상태까지), tells = 보이는 예고 수.
static func seen(inf: Dictionary, a: EnemyAttack, p: Player, list: Array, delay: float, tells: int, now: float) -> void:
	if c.is_empty():
		reset()
	if bool(inf.get("misread", false)):
		return
	var e: Enemy = inf["e"]
	var to := e.global_position - p.global_position
	var caster := p.get_node_or_null("SkillCaster") as SkillCaster
	inf["lt"] = {"t0": float((_open.get(a, [0, now]) as Array)[1]), "slow": delay - mean(), "pose": maxf(float(inf["notice"]) - now - delay - float(inf.get("fo_wait", 0.0) if BotFocus.ON else 0.0), 0.0),
		"cover": HitRecord.hidden(e, p, list), "multi": tells >= 2, "behind": to.length() > 1.0 and p.facing.normalized().dot(to.normalized()) < -0.5,
		"swing": p.walk_locked or (p._swing_left > 0.0 and p._swing_mult < 0.95), "charge": caster != null and caster.is_charging(), "hurt": now - BotMood._hit_at < BotMood.HIT_REACT_S}
	if not SimDodge.sees(a, p.global_position):
		return
	c["threat"]["n"] += 1
	for k: String in marks(inf["lt"], float(inf["seen"]), bool(inf["missed"]), float(inf["seen"]) + a.windup_left(), mean()):
		c["threat"][k] = int(c["threat"].get(k, 0)) + 1


static func mean() -> float:
	return BotSpread.stats(BotHands.P["react"], float(BotHands.P.get("react_tail", 0.0))).x


## 순수: 붙는 표시들. end = 맞을(맞은) 때.
static func marks(lt: Dictionary, seen_at: float, again: bool, end: float, m: float) -> PackedStringArray:
	var out := PackedStringArray()
	for k: String in ["cover", "multi", "behind", "swing", "charge", "hurt"]:
		if bool(lt[k]):
			out.append(k)
	if seen_at - float(lt["t0"]) > 0.05:
		out.append("off")
	if again:
		out.append("relook")
	if float(lt["pose"]) > 0.0:
		out.append("pose")
	if float(lt["slow"]) > 0.0:
		out.append("slow")
	if end - float(lt["t0"]) < m:
		out.append("short")
	return out


## 순수: 이 몫 하나만 없었으면 알아챘을 까닭들. gap = 알아챌 때 − 맞은 때.
static func fixes(lt: Dictionary, seen_at: float, relook: float, gap: float) -> PackedStringArray:
	var out := PackedStringArray()
	var save := {"off": seen_at - float(lt["t0"]), "relook": relook, "pose": float(lt["pose"]), "slow": float(lt["slow"])}
	for k: String in save:
		if float(save[k]) > 0.0 and float(save[k]) >= gap:
			out.append(k)
	return out


## 알아채기 전에 맞았다 (BotHitWhy).
static func on_late(inf: Dictionary, amount: int, at: float, cause := "") -> void:
	if c.is_empty() or not inf.has("lt"):
		return
	var a: EnemyAttack = (inf["e"] as Enemy).attack if is_instance_valid(inf["e"]) else null
	if not inf.has("end_pos") and a and a.state == EnemyAttack.State.WINDUP and a.windup_left() > EARLY:
		_add(c["before"], cause, amount)
		return
	var lt: Dictionary = inf["lt"]
	var gap := float(inf["notice"]) - at
	var again := bool(inf.get("late", false))
	var got := marks(lt, float(inf["seen"]), again, at, mean())
	var fix := fixes(lt, float(inf["seen"]), float(inf["notice"]) - float(inf["seen"]) - float(inf["delay"]) if again else 0.0, gap)
	c["gap_s"] += gap
	c["span_s"] += at - float(lt["t0"])
	_add(c["late"], "n", amount)
	for k in got:
		_add(c["late"], k, amount)
	for k in fix:
		_add(c["fix"], k, amount)
	var w: Array = (c["who"] as Dictionary).get_or_add(String(inf["name"]), [0, 0, 0])
	w[0] += 1
	w[1] += amount
	w[2] += 1 if got.has("short") else 0
	if fix.is_empty() and not got.has("short"):
		_add(c, "alone", amount)


static func _add(d: Dictionary, k: String, amount: int) -> void:
	var x: Array = d.get_or_add(k, [0, 0])
	x[0] += 1
	x[1] += amount
