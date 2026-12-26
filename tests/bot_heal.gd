class_name BotHeal
extends RefCounted
## 봇 13 (12-24, '봇은 대장전에서 회복을 못 챙긴다'): 탕약·항아리를 사람처럼 챙긴다. BotPotion(봇 11·12)의 짐작값 넷 (LOW 0.6 · NEAR 420 · GO_MAX 4 · REST 8)을
## 게임 규칙과 사람 손 한계에서 나온 것으로 바꾼다 — 사람 기록에 맞춘 값은 없다.
##  무엇을 아나: 화면에 보였던 것만 (카메라 화면 = 게임이 보여 주는 만큼). 처음 보이고 손의 react만큼 지나야 알고, 안 챙기는 사람은 못 본 척 지나친다 (heal_eye, 항아리마다 한 번, LOOK초마다 다시).
##    한 번 본 항아리는 자리를 기억한다 (화면 하나 거리까지만 간다). 화면에 들어왔는데 없으면 잊는다.
##  언제 가나: 항아리 = 잃은 체력이 보통 탕약(가장 흔한 등급, 최대의 25%)만큼 될 때부터가 가장 이른 때 (넘쳐 버리지 않는 가장 이른 때 — 잘 챙기는 끝),
##    가장 늦은 끝 = 게임이 화면 가장자리를 붉게 알릴 때 (HeroHpViewData.low_below). 사람은 그 사이 (heal_at).
##    떨어져 있는 탕약은 크기가 보이니 (작은·보통·큰) 넘치지 않으면 늘, 문턱 아래면 넘쳐도.
##  어떻게 가나: 피할 것이 먼저다 (걷기·내닫기로 피하는 틱·장판·답 풀이 중이면 안 간다). '끝 무렵에 내닫으려 서서 치던' 틱과 '피한 뒤 밖에서 기다리던' 틱은 그동안 간다 —
##    갈 쪽 한 걸음 앞이 알아챈 예고·표시·장판 안이면 옆으로 돌고, 돌 곳도 없으면 하던 대로. 광폭 외침 동안 (대장 무적, 고리 밖에서 기다림)도 고리에 안 들어가면 간다.
##    막혀서 못 가면 (STUCK초 동안 안 가까워짐) 그 자리는 SKIP초 잊는다. 정해진 쉼은 없다 — 체력이 차거나 보이는 것이 없으면 저절로 싸운다.
##  물결 사이 (구역을 넘기 전 기다림)에도 같은 규칙 (game_autopilot): 기다려 주는 때이고 아무도 안 친다.

const AXES := {
	"heal_at": [0.0, 1.0, 0.5, -0.3, 1.0],    # 0 = 붉은 가장자리까지 버팀, 1 = 보통 탕약이 안 넘칠 때부터 (욕심 많은 사람은 늦게) [부하는 약함]
	"heal_eye": [0.5, 1.0, 0.5, 0.0, 1.0],    # 보인 항아리·탕약을 챙길 것으로 알아보는 몫 [약함]
}
const LOOK := 2.0  ## 지나친 것을 다시 볼 때까지 (초) [약함]
const AHEAD := 60.0  ## 갈 쪽으로 이만큼 앞을 본다 (BotFloorSee.AHEAD와 같음)
const TURNS: Array[float] = [0.0, 40.0, 80.0]
const DASH_IN := 150.0  ## 이 안이면 내닫아 깬다 (내닫기 거리 220~260 안)
const STUCK := 0.8
const SKIP := 10.0

static var c := {}
static var _mem := {}  # 자리 → {"see": 알아챌 때, "ok": 챙길 것으로 봄, "k": 본 번째, "pot": 탕약인가}
static var _n := 0
static var _to := Vector2.INF
static var _best := INF
static var _best_at := 0.0
static var _skip := {}
static var _last := Vector2.INF


static func reset() -> void:
	c = {"go_s": 0.0, "hold_s": 0.0, "ring_s": 0.0, "wait_s": 0.0, "dash": 0, "stuck": 0, "turned": 0.0, "blocked": 0.0}
	_mem = {}
	_n = 0
	_to = Vector2.INF
	_skip = {}
	_last = Vector2.INF


static func on() -> bool:
	return BotHands.P.has("heal_at")


## 순수: 이 사람이 항아리를 찾기 시작하는 체력 비율. common = 가장 흔한 탕약의 몫, red = 화면이 붉어지는 체력.
static func start_at(u: float, common: float, red: float) -> float:
	return lerpf(red, 1.0 - common, clampf(u, 0.0, 1.0))


## 순수: 떨어진 탕약을 지금 먹나 — 넘치지 않거나, 문턱 아래거나.
static func takes(missing: int, heals: int, ratio: float, at: float) -> bool:
	return missing > 0 and (missing >= heals or ratio <= at)


## 가장 흔한 등급의 회복 몫 (자료에서).
static func common_heal(d: BreakableData) -> float:
	var best := -1
	for i in d.heal_weights.size():
		if best < 0 or d.heal_weights[i] > d.heal_weights[best]:
			best = i
	return d.heal_fraction_of(best) if best >= 0 else 0.25


static func view_of(p: Player) -> Rect2:
	var cam := p.get_viewport().get_camera_2d() if p.is_inside_tree() else null
	if cam == null:
		return Rect2(p.global_position - Vector2(330, 587), Vector2(660, 1174))
	var half := p.get_viewport().get_visible_rect().size / cam.zoom * 0.5
	return Rect2(cam.get_screen_center_position() - half, half * 2.0)


## 보이는 것을 기억에 넣고, 보이는 자리인데 없어진 것은 잊는다.
static func _look(f: Object, view: Rect2, now: float, boss: Enemy = null, from: Vector2 = Vector2.ZERO) -> void:
	var real := {}
	for j: Vector2 in f.get(&"jars"):
		real[j] = false
	for d: Dictionary in f.get(&"potions"):
		real[d["pos"]] = true
	var re: Array = BotHands.P["react"]
	for at: Vector2 in real:
		if not view.has_point(at) or (boss != null and BotHints.on() and not BotFloorOut.sees(boss, from, at)):
			continue
		if not _mem.has(at) or bool(_mem[at]["pot"]) != bool(real[at]):  # 항아리가 깨져 그 자리에 탕약이 나온 것도 새로 본 것
			_n += 1
			var mine := _mem.has(at) and bool(_mem[at]["ok"])  # 챙기러 가던 항아리에서 나온 탕약: 이미 보고 있던 자리라 빨리 안다
			_mem[at] = {"see": now + (float(re[0]) if mine else BotRng.range_f(&"heal_react", [_n], float(re[0]), float(re[1]))),
				"ok": mine or BotRng.f(&"heal_eye", [_n]) < BotHands.f("heal_eye"),
				"k": 1, "id": _n, "pot": real[at]}
		elif not bool(_mem[at]["ok"]) and now > float(_mem[at]["see"]) + LOOK * int(_mem[at]["k"]):
			_mem[at]["k"] += 1
			_mem[at]["ok"] = BotRng.f(&"heal_eye", [_mem[at]["id"], _mem[at]["k"]]) < BotHands.f("heal_eye")
	for at: Vector2 in _mem.keys():
		if view.has_point(at) and not real.has(at):
			_mem.erase(at)


## 갈 자리 (없으면 INF): 먹을 탕약이 먼저, 다음이 항아리. 가까운 것부터, 화면 하나 높이 안.
static func _pick(f: Object, p: Player, view: Rect2, now: float) -> Vector2:
	var h := p.health
	var d := f.get(&"data") as BreakableData
	var ratio := float(h.current) / maxf(float(h.max), 1.0)
	var at := start_at(BotHands.f("heal_at"), common_heal(d), HeroHpViewData.get_default().low_below)
	var tier := {}
	for q: Dictionary in f.get(&"potions"):
		tier[q["pos"]] = int(q.get("tier", 0))
	var pots: Array = []
	var jars: Array = []
	for k: Vector2 in _mem:
		if not bool(_mem[k]["ok"]) or now < float(_mem[k]["see"]) or now < float(_skip.get(k, -INF)):
			continue
		if bool(_mem[k]["pot"]):
			if takes(h.max - h.current, ceili(h.max * d.heal_fraction_of(int(tier.get(k, 0)))), ratio, at):
				pots.append(k)
		elif ratio <= at:
			jars.append(k)
	var to := BotPotion.nearest(p.global_position, pots, view.size.y)
	return to if to != Vector2.INF else BotPotion.nearest(p.global_position, jars, view.size.y)


## 이 틱 움직임을 맡았으면 true. act = 피하기 판단 (BotDecision._dodge), seen = 알아챈 예고들. boss 없으면 물결·물결 사이.
static func tick(bot: BossSim, p: Player, seen: Array, boss: Enemy, act: String, now: float) -> bool:
	if c.is_empty():
		reset()
	if p.health == null or p.is_dead() or act not in ["", "hold"]:
		return false
	var f := BotPotion._field(bot, p)
	if f == null or f.get(&"data") == null:
		return false
	if _last != Vector2.INF and _last.distance_to(p.global_position) > 400.0:
		_mem = {}  # 구역을 넘었다: 앞 구역의 자리는 잊는다
	_last = p.global_position
	var view := view_of(p)
	_look(f, view, now, boss, p.global_position)
	var to := _pick(f, p, view, now)
	if to == Vector2.INF:
		_to = Vector2.INF
		return false
	var pos := p.global_position
	var dist := pos.distance_to(to)
	var jar := not bool(_mem[to]["pot"])
	if to != _to or dist < _best - 5.0 or (jar and dist <= DASH_IN and not p.dash.can_consume()):  # 항아리 앞에서 내닫기가 차기를 기다리는 것은 막힌 것이 아니다
		_to = to
		_best = dist
		_best_at = now
	elif now - _best_at > STUCK:
		_skip[to] = now + SKIP
		_to = Vector2.INF
		c["stuck"] += 1
		return false
	var dir := (to - pos).normalized()
	var free := Vector2.ZERO
	for deg in TURNS:
		for s: float in ([1.0] if deg == 0.0 else [1.0, -1.0]):
			var v := dir.rotated(deg_to_rad(deg) * s)
			if free == Vector2.ZERO and _clear(bot, p, seen, boss, pos + v * minf(AHEAD, maxf(dist, 1.0))):
				free = v
	if free == Vector2.ZERO:
		c["blocked"] += BotDecision.DT
		_best_at += BotDecision.DT
		return false
	c["turned"] += 0.0 if free == dir else BotDecision.DT
	c["go_s"] += BotDecision.DT
	c["hold_s"] += BotDecision.DT if act == "hold" else 0.0
	c["ring_s"] += BotDecision.DT if BotFloorSee.keep_out else 0.0
	p.set_move_input(free)
	if jar and free == dir and dist <= DASH_IN and act == "" and not p.is_dashing() and p.dash.can_consume() and BotLift.dash(p, dir):
		c["dash"] += 1
	return true


## 한 걸음 앞 q가 알아챈 예고·표시·장판·타는 고리 밖인가 (이미 안에 서 있는 예고는 막지 않는다 — 때가 되면 내닫기가 피한다).
static func _clear(bot: BossSim, p: Player, seen: Array, boss: Enemy, q: Vector2) -> bool:
	var pos := p.global_position
	for inf: Dictionary in seen:
		var a: EnemyAttack = inf["a"]
		if BotPose.guessing(inf, EnemyAttack.now_sec()):
			if BotPose.covers(inf, q) and not BotPose.covers(inf, pos):
				return false
		elif a.contains(q) and not a.contains(pos):
			return false
		if is_instance_valid(inf["e"]):
			var mk := SimDodge._marks_of(bot, inf["e"])
			if SimDodge._in_marks(mk, q) and not SimDodge._in_marks(mk, pos):
				return false
	if BotFloorSee.keep_out and boss != null and q.distance_to(boss.global_position) < BotRingLeave.safe + BotRingLeave.NEAR:
		return false
	return not SimFloor.danger(p.get_tree(), q, p.body_radius) and SimFloor.walkable(p, q)


## 구역을 넘기 전 기다림 (game_autopilot, 예고 없음): 챙길 것이 있으면 먼저 간다.
static func between(bot: BossSim, p: Player, now: float) -> bool:
	if not on() or p.is_dashing() or not tick(bot, p, [], null, "", now):
		return false
	c["wait_s"] += BotDecision.DT
	return true
