class_name BotSight
extends RefCounted
## 봇 23 눈 (12-26, astra 검토 3·4번): 화면에 드러난 것만 보고 정한다. 스위치 둘 (기본 꺼짐):
##  HH_BOT_HIDDEN=1 숨은 정보가 안 샌다: 위협은 '느낀' 남은 시간 차례로, 바닥이 안 보이는 공격의 넓이는 어디서나 몸짓 어림으로,
##    안 보이는 내려치기의 가운데는 처음 봤을 때 내가 서 있던 자리로 (제 발밑·중간을 치는 공격은 그 규칙대로). 떨어지는 추·뛰기 그림자가 있는 것은 자리가 보인다 → 그대로.
##  HH_BOT_TRACK=1 겨눔은 눈-손 늦음(LAG초) 앞의 것을 알고, 화면 밖으로 나가면 마지막 본 겨눔에 멈춘다. 번쩍도 화면 안에서만. 갈 적도 보이는 것 가운데서
##    (아무도 안 보이면 앞 봇처럼 가장 가까운 적: 찾아 헤매는 일은 아직 없다).
## 늦음은 이것 하나다: 처음 알아채기(react)는 그대로고, 안 움직이는 겨눔은 늦게 봐도 같은 값이라 더 늦어지지 않는다.
## 예고의 자리 값(aim_origin·aim_dir·target_point)을 판단하는 동안만 '본 값'으로 바꿔 두고(put) 곧바로 되돌린다(back). 내닫는 순간에는 진짜 값이다. 난수를 안 쓴다.

const EDGE := 30.0  ## 화면 밖 적은 화면 끝에서 이만큼 바깥에 있는 것으로 안다 (몸 반 치수쯤) [짐작]
const TURN := 5.0  ## 그쪽 방향은 이 각도(도)로 뭉뚱그려 안다 [짐작]
const LAG := Vector2(0.1, 0.2)  ## 눈-손 늦음 (초): 반응이 가장 빠른 사람 · 가장 느린 사람 [메인이 준 범위]

static var HIDE: bool = BotVersion.ask("HH_BOT_HIDDEN") == "1"
static var TRACK: bool = BotVersion.ask("HH_BOT_TRACK") == "1"
## 실제로 일한 수: HIDDEN = order 차례가 바뀐 틱 · center 안 보이는 가운데를 짚어 쓴 판단 · cover 화살 비킬 자리를 어림 넓이로 본 수.
## TRACK = lag 늦은 겨눔을 쓴 판단 · frozen 화면 밖이라 멈춘 틱 · far 안 보이는 적 대신 보이는 적을 고른 틱 · flash 못 본 번쩍(틱) · veil 화면 밖 적의 거리를 모르고 정한 틱.
static var c := {}
static var _bot: StageSim = null  ## 지금 판단하는 봇 (판단 밖에서는 null: at은 진짜 자리)
static var _spot := {}  ## 이 틱에 아는 자리: 물체 번호 → 자리
static var _last := {}  ## 마지막에 본 자리: 물체 번호 → [자리, 때]
static var _seen: Array = []
static var _now := 0.0
static var _now_at := 0.0
static var _real: Array = []  # [공격, 출발점, 방향, 떨어질 자리]


static func reset() -> void:
	back()
	_seen = []
	_bot = null
	_spot = {}
	_last = {}
	c = {"order": 0, "center": 0, "cover": 0, "lag": 0, "frozen": 0, "far": 0, "flash": 0, "veil": 0}


static func on() -> bool:
	return HIDE or TRACK


static func did(key: String) -> void:
	c[key] = int(c.get(key, 0)) + 1


## 순수: 이 손의 눈-손 늦음. react = 손의 반응 [이른 끝, 늦은 끝]. 끝을 안 틀리는 손(기계)은 0.
static func lag_of(react: Array, edge_err: float) -> float:
	if edge_err <= 0.0:
		return 0.0
	var span: Array = BotPersona.AXES["react_mu"]
	return lerpf(LAG.x, LAG.y, clampf(inverse_lerp(float(span[0]), float(span[1]), (float(react[0]) + float(react[1])) * 0.5), 0.0, 1.0))


## 매 틱, 보고 있는 예고마다 (BotEyes.update): 화면 안이면 겨눔을 눈에 담는다.
static func note(sim: BossSim, e: Enemy, a: EnemyAttack, inf: Dictionary, now: float) -> void:
	if not on():
		return
	if c.is_empty():
		reset()
	if not inf.has("me"):
		inf["me"] = sim.player.global_position
		inf["body"] = at(e)
	keep(inf, a, BotHands.b("offscreen") or SimHuman.visible(sim, e), now)


static func keep(inf: Dictionary, a: EnemyAttack, eye: bool, now: float) -> void:
	inf["eye"] = eye
	var h: Array = inf.get_or_add("hist", [])
	if eye or h.is_empty():
		h.append([now, a.aim_origin, a.aim_dir, guess_center(a.data, inf["body"], inf["me"]) if HIDE and inf.has("me") and unseen_spot(a) else a.target_point])
	else:
		did("frozen")
	while h.size() > 1 and float(h[1][0]) <= now - LAG.y - 0.05:
		h.pop_front()


## 지금 아는 겨눔 [출발점, 방향, 떨어질 자리].
static func view(inf: Dictionary, now: float) -> Array:
	var a: EnemyAttack = inf["a"]
	var out := [a.aim_origin, a.aim_dir, a.target_point]
	var h: Array = inf.get("hist", [])
	if TRACK and not h.is_empty():
		var at := now - lag_of(BotHands.P["react"], BotHands.f("edge_err")) + 0.0001
		var got: Array = h[0]
		for s: Array in h:
			if float(s[0]) > at:
				break
			got = s
		out = got.slice(1)
	if HIDE and inf.has("me") and blind_slam(a) and BotPose.guessing(inf, now):
		out[2] = guess_center(a.data, inf["body"], inf["me"])
	return out


## 순수: 떨어질 자리가 화면 어디에도 안 드러나는 내려치기인가 (추·뛰기 그림자가 없는 것. 바닥이 보이면 guessing이 거짓).
static func blind_slam(a: EnemyAttack) -> bool:
	return a.data.kind == EnemyAttackData.Kind.SLAM and a.data.drop_weight == null and not a.data.leap


## 이 틱에 떨어질 자리가 아직 안 드러났나. 눈에 담을 때도 본다: 막 뜬 바닥을 늦게(LAG) 보면 뜨기 앞의 숨은 자리를 읽었다 (12-26 셋째 관문).
static func unseen_spot(a: EnemyAttack) -> bool:
	return a.state == EnemyAttack.State.WINDUP and BotPose.hidden(a) and blind_slam(a) and not TellShowData.get_default().floor_visible(a, a.tell_level)


## 순수: 그 공격의 버릇으로 짚은 자리: 나를 겨눈다 / 제 발밑 / 그 사이.
static func guess_center(d: EnemyAttackData, body: Vector2, me: Vector2) -> Vector2:
	return body.lerp(me, 0.0 if d.strike_at_self else d.aim_frac)


## 판단을 시작한다: 알아챈 예고들을 본 값으로 바꿔 둔다.
static func put(seen: Array, now: float) -> void:
	if not on():
		return
	back()
	_seen = seen
	_now = now
	for inf: Dictionary in seen:
		var a: EnemyAttack = inf["a"]
		if a.state != EnemyAttack.State.WINDUP:
			continue
		var v := view(inf, now)
		if v[0] == a.aim_origin and v[1] == a.aim_dir and v[2] == a.target_point:
			continue
		_real.append([a, a.aim_origin, a.aim_dir, a.target_point])
		a.aim_origin = v[0]
		a.aim_dir = v[1]
		a.target_point = v[2]
		did("center" if HIDE and inf.has("me") and blind_slam(a) and BotPose.guessing(inf, now) else "lag")


static func back() -> void:
	for r: Array in _real:
		(r[0] as EnemyAttack).aim_origin = r[1]
		(r[0] as EnemyAttack).aim_dir = r[2]
		(r[0] as EnemyAttack).target_point = r[3]
	_real.clear()


## 진짜 값으로 되돌린 채 한 가지를 한다 (내닫기: 게임이 그 순간 예고 영역으로 회피를 본다 · 어림이 맞았나 셈).
static func truth(what: Callable) -> Variant:
	if _real.is_empty():
		return what.call()
	back()
	var r: Variant = what.call()
	put(_seen, _now)
	return r


static func dash(p: Player, dir: Vector2) -> bool:
	return bool(truth(BotLift.dash.bind(p, dir)))


## 알아챈 예고 하나의 영역 안으로 보이나. plain = 넓이는 앞 봇처럼 진짜 (HIDDEN이 꺼졌을 때의 화살 비키기).
static func inside(inf: Dictionary, q: Vector2, now: float, plain := false) -> bool:
	put([inf], now)
	var r := (inf["a"] as EnemyAttack).contains(q) if plain or not BotPose.guessing(inf, now) else BotPose.covers(inf, q)
	back()
	return r


## 느낀 남은 시간 (BotDecision._dodge가 쓰는 값과 같다).
static func felt_left(inf: Dictionary, now: float) -> float:
	var left := (inf["a"] as EnemyAttack).windup_left()
	return BotPose.left_of(inf, left, now) if BotPose.guessing(inf, now) else BotThumb.left_of(inf, left)


## 알아챈 예고의 차례: 느낀 남은 시간이 짧은 것부터.
static func sort(out: Array, now: float) -> void:
	for inf: Dictionary in out:
		inf["felt"] = felt_left(inf, now)
	var first: Variant = null if out.is_empty() else out.reduce(func(x: Dictionary, y: Dictionary) -> Dictionary: return y if (y["a"] as EnemyAttack).windup_left() < (x["a"] as EnemyAttack).windup_left() else x)
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["felt"]) < float(y["felt"]))
	if first != null and not is_same(first, out[0]):
		did("order")


## 봇이 아는 자리: 봇 코드가 적·화살의 자리를 읽는 단 하나의 길 (12-26, test_bot_reads가 다른 길을 막는다).
## 보이면 (대장은 광폭 고리의 선만 보여도) 지금 자리. 안 보이면 마지막에 본 자리. 그 자리가 지금 화면 안인데 거기 없거나 한 번도 못 봤으면
## 그쪽 화면 끝 바로 바깥 (대략의 방향은 안다고 둔다: 정해 둔 가정). 끄거나 판단하는 동안이 아니면 진짜 자리.
static func at(n: Node2D) -> Vector2:
	if _bot == null:
		return n.global_position  # 참자리: 봇의 눈이 꺼졌거나 판단 밖
	var id := n.get_instance_id()
	if not _spot.has(id):
		_spot[id] = _know(n, id)
	return _spot[id]


## 안 본 지 (초). 보이면 0, 한 번도 못 봤으면 INF.
static func unseen_for(n: Node2D) -> float:
	at(n)
	return _now_at - float(_last[n.get_instance_id()][1]) if _last.has(n.get_instance_id()) else INF


static func _know(n: Node2D, id: int) -> Vector2:
	if FightSense.on_screen(_bot.spawner, n.global_position) != 0 or (n is Enemy and ring_seen(_bot, n as Enemy)):  # 참자리: 보이나 가리는 곳
		_last[id] = [n.global_position, _now_at]  # 참자리: 보인다
		return n.global_position  # 참자리: 보인다
	if _last.has(id) and FightSense.on_screen(_bot.spawner, _last[id][0]) == 0:
		return _last[id][0]
	_last.erase(id)
	var cam := _bot.spawner.get_viewport().get_camera_2d()
	return edge_spot(_bot.player.global_position, n.global_position, CameraView.center(cam), _bot.spawner.view_half())  # 참자리: 방향만 쓴다


## 판단을 시작한다 (BotDecision): 이 틱의 화면으로 모두 다시 본다.
static func look(bot: StageSim, list: Array, now: float) -> void:
	_spot = {}
	_bot = bot if TRACK and not BotHands.b("offscreen") else null
	_now_at = now
	for e: Enemy in list:
		at(e)


## 판단이 끝났다.
static func close() -> void:
	_bot = null


## 게임의 도움 함수를 거쳐 읽는 것까지 막는다: 판단하는 동안 화면 밖 적을 통째로 '아는 자리'에 놓아 둔다. 되돌리기는 BotDecision.tick이,
## 손이 게임을 건드리는 순간의 진짜 값은 BotSwap.real이.
static func veil(bot: StageSim, list: Array) -> void:
	if _bot == null:
		return
	var n := BotSwap.mark()
	for e: Enemy in list:
		if not SimHuman.visible(bot, e):
			BotSwap.move(e, at(e))
	if BotSwap.mark() > n:
		did("veil")


## 순수: me에서 at 쪽 (TURN도로 뭉뚱그림)으로 화면(가운데 mid, 반 half)을 막 벗어난 자리.
static func edge_spot(me: Vector2, at: Vector2, mid: Vector2, half: Vector2) -> Vector2:
	var dir := Vector2.from_angle(snappedf((at - me).angle(), deg_to_rad(TURN)))
	var t := INF
	for k in 2:
		if absf(dir[k]) > 0.0001:
			t = minf(t, (mid[k] + signf(dir[k]) * half[k] - me[k]) / dir[k])
	return me + dir * (maxf(t, 0.0) + EDGE)


## 화면에 보이는 적들 (아무도 안 보이면 받은 그대로). 꺼졌으면 받은 그대로.
static func shown(bot: StageSim, list: Array) -> Array:
	if not TRACK or BotHands.b("offscreen"):
		return list
	var out := list.filter(func(e: Enemy) -> bool: return SimHuman.visible(bot, e))
	if out.is_empty():
		return list
	if out.size() < list.size() and not out.has(bot._nearest(list)):
		did("far")
	return out


## 광폭 고리의 선이 지금 화면 안에 그려져 있는 대장: 휜 선이 가운데를 알려 주므로 대장이 화면 밖이라도 숨은 자리가 아니다. 선도 화면 밖이면 숨은 자리다. (고리와 고리 사이 0.06초 빈 틈은 보던 것으로 친다)
static func ring_seen(bot: BossSim, e: Enemy) -> bool:
	var m: Variant = e.get_meta(FrenzyRing.META) if e.has_meta(FrenzyRing.META) else null
	var ring: FrenzyRing = m as FrenzyRing if is_instance_valid(m) else null
	var half: Vector2 = bot.spawner.view_half() if bot.spawner and bot.spawner.is_inside_tree() else Vector2.INF
	var cam := bot.spawner.get_viewport().get_camera_2d() if half != Vector2.INF else null
	if ring == null or cam == null:
		return false
	var view := Rect2(CameraView.center(cam) - half, half * 2.0)
	return ring.pulses.any(func(q: Dictionary) -> bool:
		return float(q["t"]) < maxf(ring.data.art_time(), ring.data.every) and line_in(view, q["c"], FrenzyRing.radius_at(float(q["r"]), float(q["t"]), ring.data)))


## 순수: 가운데 c, 반지름 r인 원의 선이 이 네모 안을 지나나 (가장 가까운 점은 선 안쪽, 가장 먼 모서리는 바깥쪽).
static func line_in(view: Rect2, c: Vector2, r: float) -> bool:
	var near := c.clamp(view.position, view.end)
	var far := Vector2(maxf(absf(view.position.x - c.x), absf(view.end.x - c.x)), maxf(absf(view.position.y - c.y), absf(view.end.y - c.y)))
	return c.distance_to(near) <= r and far.length() >= r
