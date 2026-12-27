class_name RocketFanPlan
extends RefCounted
## 주화 부채의 계획 (33, 순수 계산 — 시험이 직접 읽는다): 발마다 떠나는 때·방향·흔들림·길이·연기 길이. 쓸어 가는 부채는 판정 부채(SetPieceFan)의 때 몫을 그대로 쓴다.

## 쓸어 가는 부채 + 마지막 한꺼번에: 떠나는 때(u), 방향(라디안), 흔들림 크기·빠르기·위상, 길이, 연기 시간, 연기 반폭.
static func rockets(d: RocketFanSceneData, fan: SetPieceFan) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = d.seed_value
	var out := {"at": PackedFloat32Array(), "dir": PackedFloat32Array(), "amp": PackedFloat32Array(), "hz": PackedFloat32Array(), "ph": PackedFloat32Array(), "len": PackedFloat32Array(), "life": PackedFloat32Array(), "half": PackedFloat32Array(), "finale": PackedInt32Array()}
	for i in d.rockets + d.finale:
		var fin := i >= d.rockets
		var r: float
		var at: float
		if fin:
			r = (i - d.rockets + rng.randf()) / float(maxi(d.finale, 1))
			at = d.finale_u + rng.randf_range(-d.finale_spread, d.finale_spread)
		else:
			r = (i + rng.randf_range(-0.4, 0.4)) / float(maxi(d.rockets - 1, 1))
			at = lerpf(fan.from_u, fan.to_u, clampf(r, 0.0, 1.0))
		var deg := lerpf(d.fan_from_deg, d.fan_to_deg, clampf(r, 0.0, 1.0)) + rng.randf_range(-d.jitter_deg, d.jitter_deg)
		if rng.randf() < d.crooked_share:
			deg += rng.randf_range(-d.crooked_deg, d.crooked_deg)
		out["at"].append(at)
		out["dir"].append(deg_to_rad(deg))
		out["amp"].append(rng.randf_range(0.3, 1.0) * d.wobble)
		out["hz"].append(rng.randf_range(d.wobble_hz.x, d.wobble_hz.y))
		out["ph"].append(rng.randf() * TAU)
		out["len"].append(rng.randf_range(d.rocket_len.x, d.rocket_len.y))
		out["life"].append(rng.randf_range(d.smoke_life.x, d.smoke_life.y))
		out["half"].append(rng.randf_range(d.smoke_width.x, d.smoke_width.y))
		out["finale"].append(1 if fin else 0)
	return out


## 떠난 지 tau초 된 주화의 자리 (px, 화면 왼쪽 위 기준)와 앞쪽 방향.
static func pos(d: RocketFanSceneData, r: Dictionary, i: int, tau: float, size: Vector2) -> Vector2:
	var a: float = r["dir"][i]
	var dir := Vector2.from_angle(a)
	var side := dir.orthogonal()
	var run := tau * d.speed * size.x
	var wob: float = r["amp"][i] * sin(tau * r["hz"][i] + r["ph"][i]) * minf(1.0, tau * 4.0)
	return d.origin * size + dir * run + side * wob


## 이 주화가 살아 있는 동안 (초): 화면 밖으로 reach_w까지 + 연기가 걷히는 시간.
static func life(d: RocketFanSceneData, r: Dictionary, i: int) -> float:
	return d.reach_w / d.speed + r["life"][i]
