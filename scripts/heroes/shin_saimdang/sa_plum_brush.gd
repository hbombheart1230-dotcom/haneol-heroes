class_name SaPlumBrush
extends RefCounted
## 매화를 그 자리에서 붓으로 그리는 조각 (32): 부드럽게 휘는 갈먹 가지 하나, 다섯 꽃잎과 금빛 수술의 꽃 하나. 튀는 꽃잎(SaPlumFormFx)과 넓게(PlumTree)가 같이 쓴다.
## 가지는 SaBrushBatch.STREAK, 꽃은 PETAL로 flush한다 (저마다 그리기 한 번). 가지 색은 매화 그림(plum.png)의 줄기에서 뽑은 것이라 한 그루로 보인다.

const PETAL := preload("res://assets/vfx/plum_petal.png")
const PINK := Color(1.9, 1.45, 1.65)
const PALE := Color(2.3, 2.0, 2.1)
const GOLD := Color(2.6, 2.4, 0.9)
const CALYX := Color(0.45, 0.3, 0.4)
const BUD_FAN: Array[float] = [-0.42, 0.42, 0.0]
## 가지의 세 겹 [색, 굵기의 몫, 한쪽으로 비낀 몫]: 짙은 테, 회갈색 몸, 옅은 결.
const BARK: Array[Color] = [Color(0.11, 0.1, 0.115), Color(0.27, 0.225, 0.235), Color(0.5, 0.43, 0.42, 0.75)]
const INK_BARK: Array[Color] = [Color(0.04, 0.033, 0.042), Color(0.05, 0.042, 0.052), Color(0.17, 0.145, 0.16, 0.5)]  ## 먹빛 가지 (튀는 꽃잎: 회갈색은 흙바닥에서 흐렸다, 메인 12-26)
const THICK: Array[float] = [1.0, 0.66, 0.24]
const LEAN: Array[float] = [0.0, 0.0, -0.16]


## 휘는 점들 knots를 잇는 가지: 굵은 뿌리에서 가는 끝까지 붓 획 한 번. from~to = 길의 보이는 몫.
static func branch(b: SaBrushBatch, knots: PackedVector2Array, thick: float, alpha: float, from: float, to: float, bark: Array[Color] = BARK) -> void:
	if to - from < 0.01 or alpha <= 0.01:
		return
	var way := SaBrushBatch.curve(knots)
	var n := way.size()
	for layer in bark.size():
		var path := way
		if LEAN[layer] != 0.0:
			path = way.duplicate()
			for i in n:
				var side := (way[mini(i + 1, n - 1)] - way[maxi(i - 1, 0)]).orthogonal().normalized()
				path[i] += side * thick * LEAN[layer] * lerpf(1.0, 0.2, float(i) / (n - 1))
		b.ribbon(path, thick * THICK[layer], Color(bark[layer], bark[layer].a * alpha), from, to)


## 잔가지: 조금 휘어 뻗는다 (bend = 휘는 쪽).
static func twig(b: SaBrushBatch, at: Vector2, go: Vector2, bend: float, thick: float, alpha: float, from: float, to: float, bark: Array[Color] = BARK) -> void:
	branch(b, PackedVector2Array([at, at + go * 0.5 + go.orthogonal() * 0.16 * bend, at + go]), thick, alpha, from, to, bark)


## 꽃 하나. open 벌어진 몫 (0~1), gone 바깥으로 흩어지는 몫 (0~1), squash 기울어 납작한 몫, lean 납작한 쪽의 각 (옆을 보는 꽃).
static func bloom(b: SaBrushBatch, at: Vector2, size: float, turn: float, squash: float, open: float, gone: float, alpha: float = 1.0, lean: float = 0.0) -> void:
	if open <= 0.0 or gone >= 1.0:
		return
	var pop := sqrt(open)
	var spread := open + 0.25 * sin(open * PI)
	var flat := Vector2(1.0, squash)
	for i in 5:
		var way := turn + TAU * i / 5.0
		var out := (Vector2.from_angle(way) * flat).rotated(lean)
		if lean != 0.0:
			way = out.angle()
		b.piece(at + out * size * (0.27 * spread + 0.7 * gone), Vector2(0.56, 0.34 + 0.24 * spread) * size * pop * lerpf(0.8, 1.0, out.length()),
			way + gone * 2.0, Color(PINK if i % 2 == 0 else PALE, (1.0 - gone) * alpha))
	for i in 4:  # 금빛 수술
		var way := turn + 0.6 + TAU * i / 4.0
		b.piece(at + (Vector2.from_angle(way) * flat).rotated(lean) * size * (0.07 + 0.3 * gone), Vector2(0.17, 0.1) * size * pop, way, Color(GOLD, (1.0 - gone) * alpha))


## 봉오리: 다문 꽃잎 셋과 짙은 꽃받침. way = 가지가 뻗는 쪽.
static func bud(b: SaBrushBatch, at: Vector2, size: float, way: float, open: float, gone: float, alpha: float = 1.0) -> void:
	if open <= 0.0 or gone >= 1.0:
		return
	var s := size * sqrt(open)
	for i in 3:
		var w := way + BUD_FAN[i]
		b.piece(at + Vector2.from_angle(w) * size * (0.24 + 0.5 * gone), Vector2(0.6 if i == 2 else 0.5, 0.34) * s, w, Color(PALE if i == 2 else PINK, (1.0 - gone) * alpha))
	b.piece(at + Vector2.from_angle(way) * size * 0.04, Vector2(0.3, 0.26) * s, way, Color(CALYX, (1.0 - gone) * alpha))
