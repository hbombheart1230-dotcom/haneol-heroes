class_name BotEyes
extends RefCounted
## 손 봇의 눈 (HH_BOT, 12-22): SimHuman과 같은 규칙을 봇 난수(BotRng)로 — 게임 난수를 안 건드린다.
##  - 화면 밖 예고는 못 본다 (처음 화면에 보인 순간이 '본 때').
##  - 본 때 + 반응 지연(BotHands.REACT_MIN~MAX) = 알아챈 때. 그 전엔 아무 행동도 바꾸지 않는다 (astra 2.5: 미인지 정지 없앰).
##  - 바닥 예고가 없으면 영역 끝을 ±EDGE_ERR 틀리게 짐작 (SimHuman 5번과 같은 규칙). 바닥이 늦게 뜨면 뜬 뒤 반응 지연만큼 지나야 앎.
##  - 꺾임(지옥 방향 틀기) 다시 반응은 아직 없음 — 보통 판엔 없음 (열린 문제).
## 예고 하나 = 일련번호 [적 등장 차례 ai_seed, 그 적의 예고 차례] — 봇 난수 열쇠.

## EnemyAttack → 정보 사전 {e, serial, name, seen, notice, delay, edge, plan, ...}
static var _info := {}
## ai_seed → 그 적이 본 예고 수
static var _count := {}


static func reset() -> void:
	_info.clear()
	_count.clear()


static func name_of(e: Enemy, a: EnemyAttack) -> String:
	var n := a.data.move_name if a.data and a.data.move_name != "" else (a.data.resource_path.get_file().get_basename() if a.data else "?")
	return "%s:%s" % [String(e.data.id) if e.data else "?", n]


## 한 틱: 새로 보인 예고를 적고, 끝난 예고는 지운다 (지우기 전에 걷기 결과를 센다). 반환 = 알아챈 예고들의 정보 (남은 예고 짧은 차례).
static func update(sim: BossSim, list: Array, now: float) -> Array:
	var p := sim.player.global_position
	for a: EnemyAttack in _info.keys():
		var inf: Dictionary = _info[a]
		if a.state != EnemyAttack.State.WINDUP or not is_instance_valid(inf["e"]):
			BotMetrics.telegraph_end(inf, a, p)
			_info.erase(a)
	var out: Array = []
	for e: Enemy in list:
		var a: EnemyAttack = e.attack
		if a == null or a.state != EnemyAttack.State.WINDUP:
			continue
		if not _info.has(a):
			if not SimHuman.visible(sim, e):
				continue
			var n := int(_count.get(e.ai_seed, 0))
			_count[e.ai_seed] = n + 1
			var serial := [e.ai_seed, n]
			var d := BotRng.range_f(&"react", serial, BotHands.REACT_MIN, BotHands.REACT_MAX)
			if BotHands.PAD:  # 난수 분리 시험: 봇 주사위만 더 굴림 (값은 안 씀)
				for k in 5:
					BotRng.f(&"pad", serial + [k])
			_info[a] = {"e": e, "serial": serial, "name": name_of(e, a), "seen": now, "notice": now + d, "delay": d,
				"edge": BotRng.range_f(&"edge", serial, 1.0 - BotHands.EDGE_ERR, 1.0 + BotHands.EDGE_ERR), "plan": "", "slack": -INF}
			BotMetrics.seen(_info[a]["name"])
		var inf: Dictionary = _info[a]
		if now >= float(inf["notice"]):
			inf["a"] = a
			out.append(inf)
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return (x["a"] as EnemyAttack).windup_left() < (y["a"] as EnemyAttack).windup_left())
	return out


## 사람이 보기에 맞을지: 쏘기 = 겨눈 줄 띠 (SimDodge.sees), 바닥을 알면 실제 영역, 모르면 짐작한 끝.
static func believes_hit(inf: Dictionary, p: Vector2, now: float) -> bool:
	var a: EnemyAttack = inf["a"]
	if a.is_shoot() or floor_known(inf, now):
		return SimDodge.sees(a, p)
	var c := a.target_point if a.data.kind == EnemyAttackData.Kind.SLAM else a.aim_origin
	var off := p - c
	if off.length_squared() < 1.0:
		return true
	return off.length() <= SimHuman.edge(a, c, off.normalized()) * float(inf["edge"])


## 바닥을 아는가 (SimHuman.floor_known과 같은 규칙, 반응 지연은 이 손 값).
static func floor_known(inf: Dictionary, now: float) -> bool:
	var a: EnemyAttack = inf["a"]
	var ts := TellShowData.get_default()
	match ts.mode_for(a.tell_level):
		TellShowData.Mode.NONE:
			return ts.keeps_floor(a.data)
		TellShowData.Mode.LATE:
			return ts.keeps_floor(a.data) or ts.late_window - a.windup_left() >= float(inf["delay"])
	return true


## 내닫기 방향 + 오차 (예고마다 하나).
static func aim(inf: Dictionary, dir: Vector2) -> Vector2:
	return dir.rotated(deg_to_rad(BotRng.range_f(&"aim", inf["serial"], -BotHands.AIM_ERR_DEG, BotHands.AIM_ERR_DEG)))
