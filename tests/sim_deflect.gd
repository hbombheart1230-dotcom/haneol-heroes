class_name SimDeflect
extends RefCounted
## 봇이 가끔 화살 쪽으로 내닫아 튕겨낸다 (원거리 리듬 12-09 A — 사람은 내닫기 먼저: 화살 줄로 뛰어든다).
## HH_BOT_DEFLECT=p (0~1, 기본 0 = 꺼짐, 예전 봇 그대로): 맞을 쏘기 예고를 알아챘을 때 p 확률로 옆으로 피하지 않고 기다렸다가,
## 날아온 탄이 닿기 LEAD_MIN~LEAD_MAX초 전에 쏜 적 쪽으로 내닫는다 (늦거나 이르면 그냥 맞거나 빗나감 — 사람처럼).
## 내닫기 칸이 없으면 기다리지 않고 예전처럼 피한다.

const LEAD_MIN := 0.03
const LEAD_MAX := 0.12
## 겨눈 뒤 이 시간(초) 안에 탄이 안 오면 뜻을 버림.
const INTENT_TTL := 1.5

static var P: float = clampf(float(OS.get_environment("HH_BOT_DEFLECT")), 0.0, 1.0) if OS.get_environment("HH_BOT_DEFLECT") != "" else 0.0
## 쏜 적 id → [뜻 있음, 정한 때(봇 시각), 이번 탄 내닫기 앞섬]
static var _intent := {}
static var tries := 0


static func reset() -> void:
	_intent.clear()
	tries = 0


## SimDodge: 맞을 쏘기 예고를 알아챈 순간. true면 피하지 말고 기다림.
static func wants(sim: BossSim, e: Enemy) -> bool:
	if P <= 0.0 or e == null or sim.player.dash == null or not sim.player.dash.can_consume():
		return false
	var id := e.get_instance_id()
	if not _intent.has(id) or sim._t - float(_intent[id][1]) > INTENT_TTL:
		_intent[id] = [FightRng.f() < P, sim._t, FightRng.range_f(LEAD_MIN, LEAD_MAX)]
	return bool(_intent[id][0])


## 피하기 맨 앞 (SimDodge.dodge, 봇 시각 sim._t). 내닫았으면 true.
static func tick(sim: BossSim) -> bool:
	if P <= 0.0 or _intent.is_empty():
		return false
	var p := sim.player
	if p.is_dashing() or p.dash == null or not p.dash.can_consume():
		return false
	var at := p.global_position
	for e in _intent.keys():
		var it: Array = _intent[e]
		if not bool(it[0]) or sim._t - float(it[1]) > INTENT_TTL:
			continue
		var shooter := instance_from_id(e) as Enemy
		if shooter == null or not is_instance_valid(shooter) or shooter.get_parent() == null:
			continue
		for c in shooter.get_parent().get_children():
			var a := c as EnemyArrow
			if a == null or a.evaded or a.target != p or a.shooter != shooter:
				continue
			var rel := at - a.global_position
			var along := rel.dot(a.direction)
			if along <= 0.0 or absf(rel.dot(a.direction.orthogonal())) > a.radius + a.player_radius:
				continue  # 이 탄은 안 맞음
			if along / maxf(a.speed, 1.0) <= float(it[2]):
				_intent.erase(e)
				tries += 1
				p.request_dash((-a.direction).normalized())  # 탄을 뚫고 쏜 적 쪽으로
				return true
	return false
