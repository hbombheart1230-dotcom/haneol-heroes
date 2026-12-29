class_name HideTally
extends RefCounted
## 방패 뒤에 숨은 적이 있는 시간의 몫 (12-29 방패 무리 전/후). 게임은 읽기만. 틱 EVERY번마다 화면 안에 산 방패병이 있는 때만 센다 (대장전은 따로).
## 숨음 = 영웅에서 방패병을 지나 그 뒤 DEEP px 안, 옆으로 WIDE px 안에 선 졸병·활. one = 하나라도, two = 둘 이상, up = 방패를 세운(막는 자세) 때.

const EVERY := 15
const DEEP := 190.0
const WIDE := 60.0
var t := 0
var sums := {"wave": [0, 0, 0, 0], "boss": [0, 0, 0, 0]}


func tick(tree: SceneTree, p: Player) -> void:
	t += 1
	if t % EVERY != 0 or tree.paused or not is_instance_valid(p):
		return
	var cam := p.get_viewport().get_camera_2d()
	var half := p.get_viewport().get_visible_rect().size / cam.zoom * 0.5 if cam else Vector2(330, 587)
	var hero := p.global_position
	var live: Array[Enemy] = []
	var key := "wave"
	for x in tree.get_nodes_in_group(Enemy.GROUP):
		var e := x as Enemy
		if e and e.data and e.health and not e.health.is_dead():
			live.append(e)
			key = "boss" if e.data.is_boss else key
	var shields := live.filter(func(e: Enemy) -> bool:
		var off := (e.global_position - hero).abs()
		return e.data.behaviour and e.data.behaviour.blocks_dash and off.x < half.x and off.y < half.y)
	if shields.is_empty():
		return
	var best := 0
	var up := false
	for s: Enemy in shields:
		var way := (s.global_position - hero).normalized()
		var far := s.global_position.distance_to(hero)
		best = maxi(best, live.filter(func(o: Enemy) -> bool:
			var rel := o.global_position - hero
			return not shields.has(o) and not o.data.is_boss and rel.dot(way) > far + 20.0 and rel.dot(way) < far + DEEP and absf(rel.cross(way)) < WIDE).size())
		var pose: Array = s.get_meta(&"pose", [])
		up = up or (pose.size() == 2 and String(pose[0]) == "guard")
	var a: Array = sums[key]
	a[0] += 1
	a[1] += int(best >= 1)
	a[2] += int(best >= 2)
	a[3] += int(up)


func line(label: String) -> String:
	var out := "[hide] " + label
	for key: String in sums:
		var a: Array = sums[key]
		var n := maxf(a[0], 1.0)
		out += " | %s %.0fs one %.3f two %.3f up %.3f" % [key, a[0] * EVERY / 60.0, a[1] / n, a[2] / n, a[3] / n]
	return out
