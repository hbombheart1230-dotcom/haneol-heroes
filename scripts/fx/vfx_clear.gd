class_name VfxClear
extends RefCounted
## 한 자리에 남은 기술 그림을 서둘러 걷는다 (32 짝패 '피어난 그림': 화폭의 먹이 꽃으로 바뀐다). 고른 그림(datas)만, center에서 near 안의 것만.
## 진하기는 끊기지 않고 지금 값에서 secs초 만에 0으로 간다. 피해·판정과 상관없다.


static func hurry(datas: Array, center: Vector2, near: float, secs: float) -> int:
	var f := Feedback.instance
	if f == null or f.decals == null:
		return 0
	var n := 0
	for list: Array in [f.decals._items, f.decals.pieces._sets, f.decals.ground._items]:
		for it: Dictionary in list:
			if datas.has(it.get("data")) and (it["pos"] as Vector2).distance_to(center) <= near:
				var to := rushed(float(it["t"]), float(it["life"]), secs)
				it["t"] = to.x
				it["life"] = to.y
				n += 1
	return n


## (지난 초, 수명)을 secs초 뒤에 끝나게 바꾼 값. 다 간 몫(t / 수명)은 그대로라 진하기가 튀지 않는다. 이미 더 빨리 끝나면 그대로.
static func rushed(t: float, life: float, secs: float) -> Vector2:
	var left := life - t
	if left <= secs or left <= 0.0:
		return Vector2(t, life)
	var whole := secs * life / left
	return Vector2(whole - secs, whole)
