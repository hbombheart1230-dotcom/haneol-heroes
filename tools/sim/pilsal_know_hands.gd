extends RefCounted
## 답을 아는 손 (HH_ACC_HAND=know) 가운데 답 물체 목록이 비어 있는 답 넷: 오이당 LOB · 묵포공 VINE · 죽림공 LURE · 이만주 TRAP.
## 사람처럼: 답이 보이고 NOTICE 프레임 뒤에 움직이기 시작, 걷기만 (오이당은 되받는 내닫기 하나). 답하는 동안 치지 않는다.

const NOTICE := 36  # 0.6초


## 갈 곳이 있으면 움직이고 true. seen = 답 id → 처음 본 프레임.
static func go(e: Enemy, p: Player, f: int, seen: Dictionary) -> bool:
	var lob := PilsalLobAnswer.of(e)
	var vine := PilsalVineAnswer.of(e)
	var lure := PilsalLureAnswer.of(e)
	var trap := PilsalTrapAnswer.of(e)
	if trap:
		return _trap(trap, p, f, seen)
	var run: RefCounted = lob if lob else (vine if vine else lure)
	if run == null:
		return false
	var id := run.get_instance_id()
	if not seen.has(id):
		seen[id] = f
	if f - int(seen[id]) < NOTICE:
		return false
	if lure and lure.caught >= 0:  # 낫이 박혔다: 0.4초 뒤 대숲을 한 번 친다
		p.set_move_input(Vector2.ZERO)
		if lure.bitten and lure.cut_at == INF and EnemyAttack.now_sec() - lure.bite_at > 0.4:
			(p.get_node("SkillCaster") as SkillCaster).combo_tap()
		return true
	if lob:
		return _lob(lob, e, p)
	var at := _vine(vine, p) if vine else _lure(lure, p)
	var off := at - p.global_position
	p.set_move_input(off.normalized() if off.length() > 10.0 else Vector2.ZERO)
	return true


## 이만주: 가장 가까운 덫 곁으로 걸어가 서 있다가, 뛰어들면 0.25초 뒤 트인 쪽으로 내닫는다 (움찔에는 안 속는다).
static func _trap(a: PilsalTrapAnswer, p: Player, f: int, seen: Dictionary) -> bool:
	var id := "%d_%d_%s" % [a.get_instance_id(), a.tries, a.leaping()]
	if not seen.has(id):
		seen[id] = f
	var since := f - int(seen[id])
	if a.leaping():
		p.set_move_input(Vector2.ZERO)
		if since == 15:
			p.request_dash(a.escape(p.global_position))
		return true
	if a.tries == 0 and since < NOTICE:
		return false
	var off := a.lure_spot(p.global_position) - p.global_position
	p.set_move_input(off.normalized() if off.length() > 40.0 else Vector2.ZERO)
	return true


## 아직 안 떨어진 첫 침의 자리로 가서, 떨어지기 0.3초 전에 대장 쪽으로 내닫는다.
static func _lob(a: PilsalLobAnswer, e: Enemy, p: Player) -> bool:
	for g in a.globs:
		if g["done"]:
			continue
		var at: Vector2 = g["spot"]
		var off := at - p.global_position
		p.set_move_input(off.normalized() if off.length() > 15.0 else Vector2.ZERO)
		if off.length() < 60.0 and float(g["land"]) - EnemyAttack.now_sec() < 0.3 and not p.is_dashing():
			p.request_dash((e.global_position - at).normalized())
		return true
	return true


## 덩굴: 가까운 끝에서 시작해 아직 안 찬 가장 가까운 마디로 걷는다 (끊겨도 가까운 데부터 이어짐).
static func _vine(a: PilsalVineAnswer, p: Player) -> Vector2:
	if a.filled == 0:
		return a.cells[0]
	var best := -1
	for i in a.cells.size():
		if not a.inked[i] and (best < 0 or p.global_position.distance_to(a.cells[i]) < p.global_position.distance_to(a.cells[best])):
			best = i
	return a.cells[best] if best >= 0 else p.global_position


## 가까운 대숲 뒤 (대장 반대쪽). 대숲보다 대장 쪽에 있으면 대숲 옆을 지나 돌아간다.
static func _lure(a: PilsalLureAnswer, p: Player) -> Vector2:
	var best := a.spots[0]
	for s in a.spots:
		if p.global_position.distance_to(s) < p.global_position.distance_to(best):
			best = s
	var way := (best - a.home).normalized()
	var rel := p.global_position - a.home
	var side := way.orthogonal()
	var lateral := rel.dot(side)
	var gap := best.distance_to(a.home)
	if rel.dot(way) < gap - 5.0 and absf(lateral) < a.data.lure_px + 17.0:
		var by := side * (a.data.lure_px + 37.0) * (1.0 if lateral >= 0.0 else -1.0)
		for at: Vector2 in [best + by, best - by]:
			if WalkArea.contains(a.area, at):  # 옆길이 전장 밖이면 거기 걸려 서 있었다 (12-24 영상) → 반대 옆, 둘 다 밖이면 대숲을 질러 곧장
				return at
	return best + way * a.data.lure_behind * 0.5


## 갈로한이 던진 돌 (33): 붉은 원 앞에서 멈칫, 이미 안이면 그대로 걸어 나간다. 멈췄으면 true.
static func wait_stone(a: Object, p: Player, along: Vector2) -> bool:
	var throws: Object = a.get("throws")
	if throws == null or not bool(throws.get("up")) or not is_instance_valid(throws.get("mark")):
		return false
	var m := throws.get("mark") as BossMark
	if m.contains(p.global_position) or not (m.contains(p.global_position + along * 34.0) or m.contains(p.global_position + along * 14.0)):
		return false
	p.set_move_input(Vector2.ZERO)
	return true
