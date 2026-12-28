class_name ArrowRainPlan
extends RefCounted
## 요동 화살 비의 계획 (33 → 36, 순수 계산 — 시험이 직접 읽는다): 차례마다 맡는 띠(화면 높이를 차례 수로 나눔)와 닿는 때, 화살 한 발씩의 꽂힘 자리·때·길이·기울기.
## 36: 화살은 몇 발씩 떼 지어 떨어지고 (떼마다 한쪽으로 함께 기움), 크기는 셋 (굵은 것·보통·가는 것).

const SIZES := [1.45, 1.0, 0.7]  ## 굵은 것 · 보통 · 가는 것 (길이 배율)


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


## 화살 전부 (차례 순): 꽂힘 자리(화면 몫), 때 어긋남(초), 떨어지는 시간, 길이, 기울기(라디안), 차례, 꽂힌 뒤 떨림 방향(±1), 떼 번호.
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
	var clump := PackedInt32Array()
	var c := 0
	for k in d.volleys.size():
		var b := band(d, k)
		var left := d.volleys[k]
		while left > 0:
			var n := mini(rng.randi_range(d.clump.x, d.clump.y), left)
			left -= n
			# 떼의 가운데는 고르게 흩는다 (황금비 줄): 빈 구석도, 한데 몰린 곳도 없게
			var mid := Vector2(lerpf(-d.margin, 1.0 + d.margin, fposmod(c * 0.754878 + 0.3, 1.0)), lerpf(b.x, b.y, fposmod(c * 0.569840 + 0.5, 1.0)))
			var late := rng.randf_range(-d.jitter, d.jitter)
			var tilt := rng.randf_range(-d.lean_deg, d.lean_deg) * 0.6
			var turn := rng.randf() * TAU
			for j in n:
				var out := Vector2.from_angle(turn + j * 2.39996) * sqrt(float(j) / n) * d.clump_room
				land.append(Vector2(mid.x + out.x, clampf(mid.y + out.y, b.x, b.y)))
				off.append(late * 0.6 + rng.randf_range(-d.jitter, d.jitter) * 0.4)
				fall.append(rng.randf_range(d.fall_time.x, d.fall_time.y))
				var kind := 0 if j == 0 and c % 2 == 0 else (2 if j % 3 == 2 else 1)
				length.append(rng.randf_range(d.arrow_len.x, d.arrow_len.y) * SIZES[kind])
				lean.append(deg_to_rad(d.lean_base_deg + tilt + rng.randf_range(-d.lean_deg, d.lean_deg) * 0.4))
				volley.append(k)
				wob.append(1.0 if rng.randf() < 0.5 else -1.0)
				clump.append(c)
			c += 1
	return {"land": land, "off": off, "fall": fall, "length": length, "lean": lean, "volley": volley, "wob": wob, "clump": clump}
