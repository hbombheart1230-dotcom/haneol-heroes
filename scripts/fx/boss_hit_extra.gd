class_name BossHitExtra
extends RefCounted
## 맞는 순간(BossHitFx)에 얹는 것 (33): 내려찍은 쪽으로 갈라지는 땅 (AxeSplitFx), 4단계의 한 겹 더, 표시 터짐의 등급 무게. 그림만.


static func after(n: BossHitFx, h: BossHitData, e: Enemy, at: Vector2, radius: float, inner: float, tier: int) -> void:
	if n == null or h == null:
		return
	var more := FxWeightData.data().again(tier)
	if more > 0:
		n.hit(at, radius * FxWeightData.data().again_radius, inner)
	if h.split == null:
		return
	var way := at - e.global_position
	n.add_child(AxeSplitFx.make(h.split, at, way if way.length() > 1.0 else e.attack.aim_dir, radius, more > 0))


## 표시가 터질 때: 친 적의 등급으로 (표시는 strike를 거치지 않아 33 첫 손질에서 빠졌다).
static func mark(h: BossHitData, at: Vector2, radius: float, source: Enemy) -> void:
	var tier := FxWeightData.tier_of(source, source.attack.data) if is_instance_valid(source) and source.attack and source.attack.data else 0
	var w := FxWeightData.data()
	var n := BossHitFx.play(w.hit(h, tier), at, radius)
	if n and w.again(tier) > 0:
		n.hit(at, radius * w.again_radius)
