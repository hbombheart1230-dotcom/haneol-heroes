class_name SaPlumBrush
extends RefCounted
## 매화를 그 자리에서 붓으로 그리는 조각 (32): 꺾인 먹 가지 하나, 다섯 꽃잎과 금빛 수술의 꽃 하나. 튀는 꽃잎(SaPlumFormFx)과 넓게(PlumTree)가 같이 쓴다.
## 가지는 SaBrushBatch.LINE, 꽃은 PETAL로 flush한다 (저마다 그리기 한 번).

const PETAL := preload("res://assets/vfx/plum_petal.png")
const PINK := Color(1.9, 1.45, 1.65)
const PALE := Color(2.3, 2.0, 2.1)
const GOLD := Color(2.6, 2.4, 0.9)
const BARK := Color(0.17, 0.08, 0.2)


## 꺾이는 점들 knots를 잇는 가지: 갈라진 뿌리에서 뾰족한 끝까지 붓 획 한 번. 꺾이는 자리 앞뒤로 점을 두어 먹이 찢기지 않는다.
static func branch(b: SaBrushBatch, knots: PackedVector2Array, thick: float, alpha: float, from: float, to: float) -> void:
	var way := PackedVector2Array([knots[0]])
	for i in range(1, knots.size()):
		way.append(knots[i - 1].lerp(knots[i], 0.12))
		way.append(knots[i - 1].lerp(knots[i], 0.88))
	way.append(knots[-1])
	b.ribbon(way, thick, Color(BARK, alpha), from, to)


## 잔가지: 조금 휘어 뻗는다.
static func twig(b: SaBrushBatch, at: Vector2, go: Vector2, thick: float, alpha: float, from: float, to: float) -> void:
	b.ribbon(PackedVector2Array([at, at + go * 0.5 + go.orthogonal() * 0.12, at + go]), thick, Color(BARK, alpha), from, to)


## 꽃 하나. open 벌어진 몫 (0~1), gone 바깥으로 흩어지는 몫 (0~1), squash 기울어 납작한 몫.
static func bloom(b: SaBrushBatch, at: Vector2, size: float, turn: float, squash: float, open: float, gone: float, alpha: float = 1.0) -> void:
	if open <= 0.0 or gone >= 1.0:
		return
	var pop := sqrt(open)
	var spread := open + 0.25 * sin(open * PI)
	var flat := Vector2(1.0, squash)
	for i in 5:
		var way := turn + TAU * i / 5.0
		var out := Vector2.from_angle(way) * flat
		b.piece(at + out * size * (0.27 * spread + 0.7 * gone), Vector2(0.62, 0.3 + 0.22 * spread) * size * pop * lerpf(0.8, 1.0, out.length()),
			way + gone * 2.0, Color(PINK if i % 2 == 0 else PALE, (1.0 - gone) * alpha))
	for i in 4:  # 금빛 수술
		var way := turn + 0.6 + TAU * i / 4.0
		b.piece(at + Vector2.from_angle(way) * flat * size * (0.07 + 0.3 * gone), Vector2(0.17, 0.1) * size * pop, way, Color(GOLD, (1.0 - gone) * alpha))
