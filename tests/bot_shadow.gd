class_name BotShadow
extends RefCounted
## 봇 20 (12-25): 그림자 사본 (ShadowMirror) — 제 내닫기가 끝난 자리를 사본이 조금 늦게 되풀이해 친다. 앞 봇은 이 규칙을 몰라 그 자리에 서서 맞았다.
## 사람처럼: 몇 번 맞아 본 뒤에야 안다 (처음부터 아는 손 ~ 끝까지 못 배우는 손). 알고 나면 내닫고 한 걸음 비키되 늘 그러지는 않고,
## 잊었을 때는 사본이 치켜드는 것을 제 반응 시간으로 보고 비킨다 (대개 늦는다). 사본이 화면에 보일 때만. 걷기만 쓴다. 난수는 BotRng만.
## 셈(watch·on_hit)은 봇 18에서도 돌지만 읽기만 한다.

const AXES := {
	"sh_need": [0.0, 1.0, -0.8, 0.0, 1.0],  # 알기까지 맞아 본 수 (need가 0 · 1~MOST · 못 배움으로) [짐작]
	"sh_plan": [0.3, 1.0, 0.5, 0.0, 1.0],   # 알고 난 뒤 내닫기마다 미리 비킬 작정을 하는 몫 [짐작]
	"sh_lag": [0.0, 0.3, -0.5, 0.0, 1.0],   # 작정했을 때 내닫기 끝에서 걸음을 떼기까지 (초) [짐작]
}
const NEVER := 9999
const MOST := 6  ## 못 배우는 손 바로 앞 손이 맞아 보는 수
const STEP := Vector2(0.85, 1.6)  ## 비키는 거리 (맞는 반지름의 몇 배) — 반지름을 눈으로 아는 만큼만: 덜 비켜 맞기도 한다
const TURNS: Array[float] = [0.0, 45.0, -45.0, 90.0, -90.0, 135.0, -135.0, 180.0]

static var c := {}
static var _mirror: ShadowMirror
static var _id := 0
static var _since := 0.0
static var _spots: Array = []  # [자리, 끝난 때 (사본의 시계 — 멈칫·느린 시간에 함께 느려진다), 걸음 뗄 때, 비킬 거리, 방향, 번호, 치켜듦을 봤나]
static var _was := false
static var _last := Vector2.ZERO
static var _dash_t := INF
static var _n := 0


static func reset() -> void:
	c = {"alive_s": 0.0, "hits": 0, "dashes": 0, "plan": 0, "cue": 0, "out": 0}
	_mirror = null
	_id = 0
	_spots = []
	_was = false
	_dash_t = INF
	_n = 0


static func on() -> bool:
	return BotHands.P.has("sh_need")


## 순수: 몇 번 맞아 봐야 아나. 아래 5분의 1은 처음부터 알고, 위 5분의 1은 끝까지 모른다.
static func need(u: float) -> int:
	return 0 if u < 0.2 else (NEVER if u > 0.8 else 1 + roundi((u - 0.2) / 0.6 * (MOST - 1)))


static func knows() -> bool:
	return on() and int(c["hits"]) >= need(BotHands.f("sh_need"))


## 매 틱 (읽기만): 살아 있는 사본을 찾고 제 내닫기가 끝난 자리를 기억한다.
static func watch(p: Player, list: Array, now: float) -> void:
	if c.is_empty():
		reset()
	_mirror = null
	for e: Enemy in list:
		var m := e.get_node_or_null(NodePath(String(ShadowMirror.NODE))) as ShadowMirror
		if m and not (e.health and e.health.is_dead()):
			_mirror = m
			break
	var id := _mirror.get_instance_id() if _mirror else 0
	if id != _id:
		_id = id
		_since = now
		_spots = []
	var ended := _was and (not p.is_dashing() or p._since_dash_start < _dash_t)
	if _mirror:
		c["alive_s"] += BotDecision.DT
		var at := p.global_position if not p.is_dashing() else _last
		if ended and _mirror.will_repeat(at):  # 보통은 그의 공격 뒤 첫 내닫기만 되풀이된다 (칠 자리 그림자가 뜬 것만 본다)
			_note(at, now)
		while not _spots.is_empty() and _mirror._t > float(_spots[0][1]) + _mirror.data.delay + 0.05:
			_spots.pop_front()
	_was = p.is_dashing()
	_dash_t = p._since_dash_start
	_last = p.global_position


static func _note(at: Vector2, now: float) -> void:
	_n += 1
	c["dashes"] += 1
	var go := INF
	if knows() and BotRng.f(&"sh_plan", [_n]) < BotHands.f("sh_plan"):
		go = now + BotHands.f("sh_lag") * BotRng.range_f(&"sh_lag", [_n], 0.6, 1.4)
		c["plan"] += 1
	_spots.append([at, _mirror._t, go, _mirror.data.hit_radius * BotRng.range_f(&"sh_step", [_n], STEP.x, STEP.y), Vector2.ZERO, _n, false])


## 사본에 맞았나 (기록에는 그림자 중장이 그때 하던 공격 이름으로 적힌다): 제가 내닫은 자리가 되풀이될 때 사본의 피해까지 (버팀으로 줄 수 있다).
static func on_hit(src: Variant, amount: int) -> void:
	if _mirror == null or not is_instance_valid(_mirror) or not is_instance_valid(src) or src != _mirror.enemy or amount > _mirror.data.damage:
		return
	for s: Array in _spots:
		if absf(_mirror._t - float(s[1]) - _mirror.data.delay) < 0.06:
			c["hits"] += 1
			return


## 한 틱 (피하기를 정한 뒤, 붙기 전): "walk" 비키는 중, "hold" 비켜서 그 자리가 지나가기를 기다리며 치는 중, "" 할 일 없음.
static func tick(bot: StageSim, near: Enemy, boss: Enemy, seen: Array, act: String, free: bool, now: float) -> String:
	var p := bot.player
	if _mirror == null or not is_instance_valid(_mirror) or not free or act != "" or p.is_dashing() or p.walk_locked or not knows():
		return ""
	var wait := false
	for s: Array in _spots:  # 아직 밟고 있는 자리가 하나라도 있으면 그것이 먼저
		var at: Vector2 = s[0]
		if now - _since < _mirror.data.delay or FightSense.on_screen(bot.spawner, at) == 0:
			continue  # 사본이 아직 안 나왔거나 화면 밖
		if not bool(s[6]) and _mirror._cue > 0.0 and _mirror._t - float(s[1]) >= _mirror.data.delay - _mirror.data.cue_lead:
			s[6] = true
			if float(s[2]) == INF:  # 작정하지 않았다: 치켜드는 것을 보고
				var re: Array = BotHands.P["react"]
				s[2] = now + BotRng.range_f(&"sh_react", [s[5]], float(re[0]), float(re[1]))
				c["cue"] += 1
		if now < float(s[2]):
			continue
		if p.global_position.distance_to(at) >= float(s[3]):
			if near and near.global_position.distance_to(p.global_position) <= bot.tap_range:
				wait = true
			continue
		if s[4] == Vector2.ZERO:
			s[4] = _way(bot, p, near, boss, seen, at, float(s[3]), int(s[5]))
			c["out"] += 1 if s[4] != Vector2.ZERO else 0
		if s[4] != Vector2.ZERO:
			p.set_move_input(s[4])
			return "walk"
	return "hold" if wait else ""


## 비킬 쪽: 이미 벗어난 쪽으로 더, 거의 그 자리면 적의 옆으로 (치던 거리를 지킴). 막혔으면 돌려 보고, 다 막혔으면 ZERO.
static func _way(bot: StageSim, p: Player, near: Enemy, boss: Enemy, seen: Array, at: Vector2, far: float, n: int) -> Vector2:
	var v := p.global_position - at
	if v.length() < 20.0:
		v = (near.global_position - p.global_position).orthogonal() if near else Vector2.RIGHT
		v *= -1.0 if BotRng.f(&"sh_side", [n]) < 0.5 else 1.0
	v = v.normalized() if v != Vector2.ZERO else Vector2.RIGHT
	for deg in TURNS:
		var w := v.rotated(deg_to_rad(deg))
		var q := p.global_position + w * far
		if q.distance_to(at) > p.global_position.distance_to(at) and BotHeal._clear(bot, p, seen, boss, q):
			return w
	return Vector2.ZERO
