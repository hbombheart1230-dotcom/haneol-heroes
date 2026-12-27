class_name VfxLongDecal
extends RefCounted
## 방향 쪽으로 길쭉한 그림 (SkillVfxData.decal_long, 33): 그림이 어느 각으로 돌아 있든 치는 쪽으로만 늘어난다. 폭은 그대로.


## 그림 한 장의 자리 (돌리기 전): 1이면 자리만.
static func place(it: Dictionary) -> Transform2D:
	var long: float = (it["data"] as SkillVfxData).decal_long
	var at: Vector2 = it["pos"]
	if long == 1.0:
		return Transform2D(0.0, at)
	var a := float(it.get("aim", 0.0))
	return Transform2D(a, at) * Transform2D(0.0, Vector2(long, 1.0), 0.0, Vector2.ZERO) * Transform2D(-a, Vector2.ZERO)
