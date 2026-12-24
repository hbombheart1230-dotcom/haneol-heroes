class_name DragRope
extends VerletRope
## 땅에 끌리는 밧줄 (12-23 갈로한 올가미): 처지다 땅 줄에 닿으면 눕고, 닿은 점은 흙에 쓸려 늦게 따라온다.

var touching := PackedInt32Array()  # 이번 걸음에 땅에 닿은 점
var floors := PackedFloat32Array()  # 점마다 발밑 높이 (그림자 띠가 읽는다, RopeStrand.cast)


static func make(a: Vector2, b: Vector2, joints: int) -> DragRope:
	var r := DragRope.new()
	r.gravity = Vector2(0, 620.0)
	r.damping = 0.94
	r.iterations = 6
	r.pin_tail = true
	r.reset(a, b, joints)
	return r


## 한 걸음. ground_a·ground_b = 두 끝의 발밑, grip = 닿은 점이 덜 움직이는 몫 (0~1).
func drag(delta: float, a: Vector2, b: Vector2, ground_a: Vector2, ground_b: Vector2, grip: float) -> void:
	step(delta, a, b)
	touching.clear()
	var n := points.size() - 1
	floors.resize(n + 1)
	for i in n + 1:
		floors[i] = lerpf(ground_a.y, ground_b.y, float(i) / n)
		if (i == 0 and pin_head) or (i == n and pin_tail):
			continue
		var floor_y := floors[i]
		if points[i].y >= floor_y:
			points[i].y = floor_y
			_prev[i] = Vector2(lerpf(_prev[i].x, points[i].x, grip), floor_y)
			touching.append(i)
