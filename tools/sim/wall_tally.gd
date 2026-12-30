class_name WallTally
extends RefCounted
## 방패 벽 하나를 넘기는 데 걸린 시간 (12-29). 게임은 읽기만. 맞닿음 = 영웅이 벽의 방패에 NEAR px 안으로 처음 들어온 때.
## 끝 = 방패가 모두 무너지거나 쓰러짐(fell), 풀림(freed), 판·장면 끝까지 남음(left). passed = 영웅이 처음 줄 뒤로 돈 때까지의 초 (-1 = 안 돎).
## near = 그중 NEAR의 두 배 안에 있던 초, empty = 기술 넷이 모두 비어 있던(쿨타임) 초, ready = 맞닿을 때 쓸 수 있던 기술 수.

const NEAR := 130.0
const SLOTS := [SkillCaster.Slot.TAP, SkillCaster.Slot.DASH, SkillCaster.Slot.CHARGE, SkillCaster.Slot.COUNTER]
var t := 0
var open: Array[Dictionary] = []
var done: PackedStringArray = []
var pace := {}  # 벽 → [나아가는 중(MARCH)인 초, 그동안 줄 가운데가 간 px, 앞 틱의 가운데, 방패 수] (12-30: 벽이 정말 다가오나)


func tick(p: Player) -> void:
	t += 1
	if not is_instance_valid(p) or p.get_tree().paused:
		return
	var c := p.get_node("SkillCaster") as SkillCaster
	var ready := SLOTS.filter(func(s: int) -> bool: return c.is_ready(s)).size()
	for b: ShieldBand in ShieldBand.of.values():
		_pace(b)
		if b.wall and not b.shields.is_empty() and not open.any(func(w: Dictionary) -> bool: return w.b == b) and _far(b, p) < NEAR:
			open.append({"b": b, "crew": b.shields.duplicate(), "at": t, "near": 0, "empty": 0, "ready": ready, "passed": -1.0})
	for w: Dictionary in open.duplicate():
		var b: ShieldBand = w.b
		if b.shields.is_empty():
			_close(w, "fell" if w.crew.any(_broken) else "freed")
			continue
		w.near += int(_far(b, p) < NEAR * 2.0)
		w.empty += int(ready == 0)
		if w.passed < 0.0 and (p.global_position - b.at).dot(b.front) < -20.0:
			w.passed = (t - int(w.at)) / 60.0


func _pace(b: ShieldBand) -> void:
	if not b.wall or b.shields.is_empty():
		return
	if not pace.has(b):
		pace[b] = [0.0, 0.0, b.at, b.shields.size()]
	var w: Array = pace[b]
	if b.phase == ShieldMarch.Phase.MARCH:
		w[0] += 1.0 / 60.0
		w[1] += b.at.distance_to(w[2])
	w[2] = b.at
	w[3] = maxi(w[3], b.shields.size())


## 벽마다: 방패 수/나아가는 중인 초/간 px/초마다 px.
func pace_line(label: String) -> String:
	var out: PackedStringArray = []
	for w: Array in pace.values():
		if w[0] > 0.2:
			out.append("%d/%.1f/%.0f/%.0f" % [w[3], w[0], w[1], w[1] / w[0]])
	return "[wall-pace] %s | %s" % [label, " ".join(out)]


static func _broken(s: Variant) -> bool:
	return not is_instance_valid(s) or (s as Enemy).health.is_dead() or ShieldGrunt.is_down(s, EnemyAttack.now_sec())


static func _far(b: ShieldBand, p: Player) -> float:
	var d := INF
	for s in b.shields:
		if is_instance_valid(s):
			d = minf(d, s.global_position.distance_to(p.global_position))
	return d


func _close(w: Dictionary, how: String) -> void:
	open.erase(w)
	done.append("%s/%d/%.1f/%.1f/%.1f/%d/%.1f" % [how, w.crew.size(), (t - int(w.at)) / 60.0, w.near / 60.0, w.empty / 60.0, w.ready, w.passed])


## 벽마다: 끝/방패 수/걸린 초/가까이 있던 초/기술이 다 비었던 초/맞닿을 때 쓸 수 있던 기술 수/뒤로 돈 초.
func line(label: String) -> String:
	for w: Dictionary in open.duplicate():
		_close(w, "left")
	return "[wall] %s | %s" % [label, " ".join(done)]
