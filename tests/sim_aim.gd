class_name SimAim
extends RefCounted
## BossSim의 겨냥·붙박이 판정 (BossSim에서 옮김 12-28, 400줄 규칙): 규칙·주석·순서는 그대로, 상태는 sim이 쥔다.


## 쫓을 상대를 바꾸는 거리 배율 (예전 BossSim.AIM_SWITCH).
const AIM_SWITCH := 0.75


## 부하로 세지 않는 붙박이: 움직이지 않으면서 깃발(aura)이거나 공격이 없는 것 (경복궁 목책 — 6초 뒤 사라지는 벽, 12-04).
## 깃발·붙박이·세운 벽(경복궁 목책: 움직이지 않고 자동 공격 과녁 아님, 수명 있는 것)은 부하가 아니다 —
## 2026-12-04 목책을 평타가 안 부수게 하자 오래 서서 부하 상한 16을 넘겨 셈 (v05 시마즈 널판과 같은 까닭, 메인 OK).
static func fixture(d: EnemyData) -> bool:
	return d.move_speed <= 0.0 and (d.aura or (d.attack == null and d.patterns.is_empty()) or d.lifetime > 0.0 or d.get("auto_target") == false)


## 쫓을 상대: 혼자 싸우면 boss. 무리면 살아 있는 우두머리 중 가장 가까운 하나 — 사람은 눈앞의 적을 친다.
## 지금 상대보다 0.75배 넘게 가까울 때만 바꿔 흔들리지 않게 (AIM_SWITCH).
static func pick(sim: BossSim) -> Enemy:
	if sim.group.is_empty():
		return sim.boss
	var p := sim.player.global_position
	var best: Enemy = sim.aim if is_instance_valid(sim.aim) and not sim.aim.health.is_dead() else null
	var best_d := p.distance_to(best.global_position) * AIM_SWITCH if best else INF
	for e in [sim.boss] + sim.group:
		if is_instance_valid(e) and not (e as Enemy).health.is_dead() and p.distance_to((e as Enemy).global_position) < best_d:
			best = e
			best_d = p.distance_to(best.global_position)
	return best if best else sim.boss


## 무리 가운데 아직 살아 있는 다음 우두머리 (없으면 null).
static func next_alive(group: Array) -> Enemy:
	for e in group:
		if is_instance_valid(e) and not (e as Enemy).health.is_dead():
			return e
	return null
