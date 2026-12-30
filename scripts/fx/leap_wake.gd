class_name LeapWake
extends RefCounted
## 땅굴로 지나는 적의 앞머리 (38): 누가 어디로 오는지 읽히게, 그 벌의 붓 획이 나아가는 쪽 앞에서 양옆 뒤로 갈라진다
## (뱃머리 물살 꼴). 잿빛 그늘만으로는 누구인지 몰랐다. 그림만 — 자리·때·판정은 EnemyLeap 그대로. 붓 그림뿐, 빨강 없음.

## 갈래: 뒤로 벌어지는 각(도), 길이·굵기의 배, 앞머리에서 물러난 몫 (반지름의 배).
const ARMS: Array[Vector3] = [Vector3(152.0, 1.0, -0.75), Vector3(124.0, 0.7, -0.35)]
const SQUASH := 0.62  ## 바닥에 납작하게


## 이 벌에 땅굴 획이 있으면 긋고 true.
static func draw(ci: CanvasItem, b: EliteBrushData, way: Vector2, r: float, t: float) -> bool:
	if b == null or b.burrow_tex == null:
		return false
	var tx := b.burrow_tex.get_size()
	for q: Array in arms(way, r, t):
		var long: float = r * b.burrow_size.x * q[2]
		var wide: float = r * b.burrow_size.y * q[2]
		ci.draw_set_transform_matrix(Transform2D(q[1], Vector2(1.0, SQUASH * q[3]), 0.0, q[0]))
		ci.draw_texture_rect_region(b.burrow_tex, Rect2(0.0, -wide * 0.5, long, wide), Rect2(0.0, 0.0, tx.x * b.burrow_tex_end, tx.y))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	return true


## 갈래마다 [뿌리 자리, 각, 크기 배, 위아래 (-1 = 뒤집음)] (순수): 좌우 짝, 숨 쉬듯 조금 벌어졌다 모인다.
static func arms(way: Vector2, r: float, t: float) -> Array:
	var out: Array = []
	var dir := way.normalized() if way != Vector2.ZERO else Vector2.DOWN
	for a in ARMS:
		for side: float in [1.0, -1.0]:
			var deg := a.x + 7.0 * sin(t * 11.0 + a.x)
			var root := -dir * r * a.z
			root.y *= SQUASH
			out.append([root, dir.rotated(deg_to_rad(deg) * side).angle(), a.y, side])
	return out
