class_name ArrowRainPlan
extends RefCounted
## 요동 화살 비의 계획 (33, 순수 계산 — 시험이 직접 읽는다): 차례마다 맡는 띠(화면 높이를 차례 수로 나눔)와 닿는 때, 화살 한 발씩의 꽂힘 자리·때·떨어지는 시간·길이·기울기.

## 차례 k(0부터)가 맡는 높이 띠 (화면 높이 몫, 위 → 아래, 위아래 margin 밖까지).
static func band(d: ArrowRainSceneData, k: int) -> Vector2:
	var tot := 0.0
	var acc := 0.0
	for i in d.volleys.size():
		var w := d.band_weights[i] if i < d.band_weights.size() else 1.0
		tot += w
		if i < k:
			acc += w
	var wk := d.band_weights[k] if k < d.band_weights.size() else 1.0
	var lo := -d.margin
	var span := 1.0 + d.margin * 2.0
	return Vector2(lo + span * acc / tot, lo + span * (acc + wk) / tot)


## 차례 k가 닿는 때: 판정 획이 그 띠 가운데에 닿는 때와 같다 (그림과 판정이 같은 순간).
static func volley_u(d: ArrowRainSceneData, s: SetPieceStroke, k: int, size: Vector2) -> float:
	var b := band(d, k)
	return s.land_u(Vector2(0.5, (b.x + b.y) * 0.5) * size, size)


## 화살 전부 (차례 순): 꽂힘 자리(화면 몫), 때 어긋남(초), 떨어지는 시간, 길이, 기울기(라디안), 차례, 꽂힌 뒤 떨림 방향(±1).
static func arrows(d: ArrowRainSceneData) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = d.seed_value
	var land := PackedVector2Array()
	var off := PackedFloat32Array()
	var fall := PackedFloat32Array()
	var length := PackedFloat32Array()
	var lean := PackedFloat32Array()
	var volley := PackedInt32Array()
	var wob := PackedFloat32Array()
	for k in d.volleys.size():
		var b := band(d, k)
		for j in d.volleys[k]:
			land.append(Vector2(rng.randf_range(-d.margin, 1.0 + d.margin), rng.randf_range(b.x, b.y)))
			off.append(rng.randf_range(-d.jitter, d.jitter))
			fall.append(rng.randf_range(d.fall_time.x, d.fall_time.y))
			length.append(rng.randf_range(d.arrow_len.x, d.arrow_len.y))
			lean.append(deg_to_rad(d.lean_base_deg + rng.randf_range(-d.lean_deg, d.lean_deg)))
			volley.append(k)
			wob.append(1.0 if rng.randf() < 0.5 else -1.0)
	return {"land": land, "off": off, "fall": fall, "length": length, "lean": lean, "volley": volley, "wob": wob}
