class_name CannonLob
extends RefCounted
## 포탄 한 발을 포물선 자리에 붓 그림으로 (ShotLobData): 바닥 그림자 → 먹 자취 → 종이빛 번짐 → 먹 방울 포탄 → 빛 한 점.
## 그림 세 장(번짐 WASH·꼬리 TAIL·방울 DOT)마다 InkBatch 하나 (ShotInk) — 포탄 여러 발이어도 그리기 호출 셋. 빨강은 쓰지 않는다 (예고 원만).


## 예고가 left초 남았을 때 날아가는 몫 (0~1), 아직 안 보이면 -1.
static func progress(left: float, d: ShotLobData) -> float:
	if d == null or d.flight <= 0.0 or left > d.flight:
		return -1.0
	return clampf(1.0 - left / d.flight, 0.0, 1.0)


## t(0~1) 때 포탄 자리 (from → to 바닥 위로 포물선).
static func at(from: Vector2, to: Vector2, t: float, d: ShotLobData) -> Vector2:
	return from.lerp(to, t) - Vector2(0.0, d.height * 4.0 * t * (1.0 - t))


static func paint(ink: ShotInk, from: Vector2, to: Vector2, t: float, d: ShotLobData) -> void:
	if t < 0.0:
		return
	var ground := from.lerp(to, t)
	var pos := at(from, to, t, d)
	var r := d.ball_radius
	var sr := r * (0.8 + 0.7 * t)
	ink.wash(ground, Vector2(sr * 1.4, sr * 0.6), 0.0, Color(d.shadow_color, d.shadow_color.a * (0.4 + 0.6 * t)))
	var back := at(from, to, maxf(t - d.trail_part, 0.0), d)
	if back.distance_to(pos) > 2.0:
		ink.tail(pos, back, d.trail_width, d.trail_color)
	ink.wash(pos, Vector2.ONE * r * d.halo_mult * 1.4, 0.0, d.halo_color)
	ink.dot(pos, r, d.ball_color)
	ink.dot(pos + Vector2(-r * 0.35, -r * 0.35), r * 0.3, d.shine_color)
