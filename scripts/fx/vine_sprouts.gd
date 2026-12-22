class_name VineSprouts
extends RefCounted
## 덩굴에 돋는 잎과 덩굴손 (코드 붓 획, PilsalVineView): 잎 = 먹이 짙은 반쪽 + 옅은 반쪽 + 비운 잎맥, 덩굴손 = 말려 드는 가는 획.

## 포도잎 반쪽 둘레 (잎자루 0 → 잎끝 1, 옆은 +y).
const HALF: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(-0.12, 0.2), Vector2(-0.05, 0.44), Vector2(0.12, 0.36), Vector2(0.22, 0.62), Vector2(0.38, 0.4), Vector2(0.56, 0.5), Vector2(0.68, 0.2), Vector2(1.05, 0.0)]
const DARK := Color(0.05, 0.15, 0.07)
const LIGHT := Color(0.27, 0.42, 0.16)
const VEIN := 0.035
const CURL := 11


## 잎 하나: at에서 dir 쪽으로 px 크기 (grow 0~1 = 돋은 몫).
static func leaf(b: BrushRibbons, at: Vector2, dir: Vector2, px: float, grow: float, alpha: float) -> void:
	if grow <= 0.02:
		return
	var x := dir * px * grow
	var y := dir.orthogonal() * px * minf(grow, 1.0)  # 돋을 때 넘치는 몫은 길이로만
	for s: float in [1.0, -1.0]:
		var p := PackedVector2Array([at + x * 0.42 + y * VEIN * s])
		for h in HALF:
			p.append(at + x * h.x + y * (h.y + VEIN) * s)
		b.fan(p, Color(LIGHT if s > 0.0 else DARK, alpha))


## 덩굴손 하나: dir로 뻗다 turn 쪽으로 말린다.
static func tendril(b: BrushRibbons, at: Vector2, dir: Vector2, turn: float, px: float, grow: float, color: Color) -> void:
	if grow <= 0.02:
		return
	var pts := PackedVector2Array([at])
	var wide := PackedFloat32Array([px * 0.13])
	var cols := PackedColorArray([color])
	var a := dir.angle()
	var p := at
	for i in range(1, CURL + 1):
		var u := float(i) / CURL
		if u > grow + 0.09:
			break
		a += turn * lerpf(0.05, 0.95, u * u)  # 끝으로 갈수록 꼭 말림
		p += Vector2.from_angle(a) * px * lerpf(0.24, 0.1, u)
		pts.append(p)
		wide.append(px * lerpf(0.13, 0.04, u))
		cols.append(color)
	b.ribbon(pts, wide, cols)
