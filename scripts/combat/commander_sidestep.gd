class_name CommanderSidestep
extends RefCounted
## 적장 비켜서기 (메인 12-10, 19.2, 어려움부터): 영웅 큰 기술 자리(HeroThreat) 안이면 사람 반응 시간 뒤 한 걸음 바깥으로.
## 기술 한 번에 한 번, 짧게 (sidestep_time초) — 오래 도망치지 않는다. 보통은 비켜서지 않는다 (치는 맛이 이 놀이의 얼굴).
## 정해진 값만: 반응 시간·놓침은 CommanderBrain.roll(ai_seed, 기술 쓴 시각).

const STEP := &"sidestep_step"  # [끝 시각, 속도]
const USED := &"sidestep_used"  # 마지막으로 본 기술 쓴 시각
const NEXT := &"sidestep_next"  # 다시 비켜설 수 있는 시각


static func steer(e: Enemy, p: Player, chase: Vector2, d: CommanderBrainData) -> Vector2:
	if not d.sidestep_on or e.difficulty_mode < d.sidestep_from_mode or CommanderMoves.on():  # 새로: 적장 행동 A가 맡음
		return chase
	var now := FightSense.now()
	if e.has_meta(STEP):
		var s: Array = e.get_meta(STEP)
		if now < float(s[0]):
			return s[1]
		e.remove_meta(STEP)
	var area := HeroThreat.area(p)
	if area.is_empty():
		return chase
	var at: float = area[0]
	if float(e.get_meta(USED, -1.0)) == at or now > float(area[3]) or now < float(e.get_meta(NEXT, -1.0)):
		return chase
	var n := int(at * 100.0)
	if now - at < CommanderBrain.react_time(e._seed_id(), n, d):
		return chase  # 아직 못 봄
	e.set_meta(USED, at)  # 이 기술은 여기서 끝 (비켜서든 놓치든)
	var dir := step_dir(e.global_position, area[1], area[2] + d.sidestep_margin, p.global_position)
	if dir == Vector2.ZERO or CommanderBrain.misses(e._seed_id(), n, EnemyAttack.active_windups, d):
		return chase
	var v := dir * (d.sidestep_px / maxf(d.sidestep_time, 0.05))
	e.set_meta(STEP, [now + d.sidestep_time, v])
	e.set_meta(NEXT, now + d.sidestep_cooldown)
	return v


## 순수: 기술 자리(center, reach) 안이면 바깥으로 나갈 방향 (영웅 반대쪽), 밖이면 ZERO.
static func step_dir(me: Vector2, center: Vector2, reach: float, hero: Vector2) -> Vector2:
	if me.distance_to(center) > reach:
		return Vector2.ZERO
	var away := me - hero if me.distance_squared_to(hero) > 1.0 else me - center
	if away.length_squared() < 1.0:
		away = Vector2.RIGHT
	return away.normalized()
