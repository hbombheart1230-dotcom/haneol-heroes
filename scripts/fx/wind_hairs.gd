class_name WindHairs
extends RefCounted
## 바람 붓털 다발 (BossWindView · PilsalTyphoonView): 가는 붓털 몇 가닥이 나란히 휘어 흐른다. 전부 그리기 한 번 (BrushRibbons).
## 곧고 납작한 막대·넓고 비치는 획은 칼날로 읽혀 쓰지 않는다 (12-25 사용자 "파란 칼날 모양").

const PHI := 0.618034
const POINTS := 11

var _ink := BrushRibbons.new()


func clear() -> void:
	_ink.clear()


func flush(c: CanvasItem) -> void:
	_ink.flush(c)


## 길 양 끝에서 옅게 (u = 길의 0~1).
static func ends(u: float) -> float:
	return clampf(u / 0.12, 0.0, 1.0) * clampf((1.0 - u) / 0.12, 0.0, 1.0)


## 흐른 길 flow에서 다발 i의 머리 자리 (길의 몫, 1 + length에서 되돌아온다).
static func head(flow: float, i: int, length: float) -> float:
	return fposmod(flow * (0.85 + 0.3 * fposmod(float(i) * 0.37, 1.0)) + float(i) * PHI, 1.0 + length)


## 다발 하나: 가운데 길 mid (POINTS점, 꼬리 → 머리), fade = 점마다 진하기. 털마다 시작·굵기가 다르고, 꼬리에서 벌어졌다 머리에서 모인다.
func bundle(d: BossWindLookData, mid: PackedVector2Array, fade: PackedFloat32Array, side: Vector2, c: Color, i: int) -> void:
	for h in d.hairs:
		var r := fposmod(float(i * 7 + h) * PHI, 1.0)
		var ofs := (float(h) - float(d.hairs - 1) * 0.5) * d.hair_gap
		var skip := int(r * float(POINTS) * 0.45)
		var pts := PackedVector2Array()
		var wide := PackedFloat32Array()
		var cols := PackedColorArray()
		for k in range(skip, POINTS):
			var s := float(k - skip) / float(maxi(POINTS - 1 - skip, 1))
			pts.append(mid[k] + side * ofs * lerpf(1.7, 0.6, s))
			wide.append(d.width * (0.45 + 0.75 * r) * sin(PI * clampf(s * 0.92 + 0.04, 0.0, 1.0)))
			cols.append(Color(c, d.alpha * fade[k] * (0.3 + 0.7 * s) * (0.55 + 0.45 * r)))
		_ink.ribbon(pts, wide, cols, float(i) * 71.0 + float(h) * 37.0)
