class_name StiffRope
extends VerletRope
## 뻣뻣한 줄: 휘지 않은 막대(밑 → 끝) 자리로 당기며 따라간다 — 큰 움직임은 막대가, 휨과 떨림은 줄이 맡는다 (죽림공 대나무 12-23에서 나눔).

## 점마다 막대 자리로 당기는 힘: 밑동 → 끝 (작을수록 더 휘고 오래 떨린다).
var stiff := Vector2(0.95, 0.12)


static func make(a: Vector2, b: Vector2, joints: int, stiff_v: Vector2) -> StiffRope:
	var r := StiffRope.new()
	r.gravity = Vector2.ZERO
	r.damping = 0.93
	r.stiff = stiff_v
	r.reset(a, b, joints)
	return r


## 한 걸음 (늘 같은 delta로 부른다).
func follow(delta: float, a: Vector2, b: Vector2) -> void:
	set_length(a.distance_to(b))
	step(delta, a, b)
	var n := points.size() - 1
	for i in n + 1:
		var u := float(i) / n
		points[i] = points[i].lerp(a.lerp(b, u), lerpf(stiff.x, stiff.y, u))


## 끝으로 갈수록 크게 한 번 친다 (박힘·닿음).
func jolt(offset: Vector2) -> void:
	var n := points.size() - 1
	for i in range(1, n + 1):
		push(i, offset * float(i) / n)
