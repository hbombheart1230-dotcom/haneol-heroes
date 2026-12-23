class_name TrapJaws
extends RefCounted
## 이만주의 쇠덫을 붓 획으로 그린다 (12-23, 그림 파일 없음 — 필살 답 덫과 '사냥 덫' 기술이 함께 쓴다): 이빨 두 줄이 앞뒤로 벌어져 누웠다가
## 가운데로 세워져 맞물린다. 벌어진 정도 하나(open 1 = 누움, 0 = 다물림)로 모양이 정해지는 순수 그리기.

const TEETH := 8


## 한 줄 (half -1 = 뒤, 1 = 앞). lit 0~1 = 밝아짐.
static func row(b: BrushRibbons, at: Vector2, r: float, open: float, half: float, d: HuntTrapData, lit: float = 0.0, fade: float = 1.0) -> void:
	var flat := clampf(open, 0.0, 1.15)
	var up := 1.0 - minf(flat, 1.0)
	var rim := PackedVector2Array()
	for i in 13:
		var a := PI * i / 12.0
		rim.append(at + Vector2(cos(a) * r, sin(a) * r * (0.5 * flat * half - 0.62 * up)))
	if lit > 0.0:
		b.ribbon(rim, _flat(13, 22.0), _tint(13, Color(d.frost, 0.5 * lit * fade)))
	b.ribbon(rim, _flat(13, 12.0), _tint(13, Color(d.iron, fade)))
	for i in TEETH:
		var a := PI * (i + 0.5 + (0.25 if half > 0.0 else -0.05)) / (TEETH + 0.3)
		var root := at + Vector2(cos(a) * r, sin(a) * r * (0.5 * flat * half - 0.62 * up))
		var out := Vector2(cos(a) * 0.25, -0.75 + 0.35 * half)  # 누웠을 땐 위·바깥으로
		var shut := Vector2(-cos(a) * 0.5, 0.95 if half > 0.0 else 0.8)  # 다물리면 가운데 아래로 물고 들어간다
		var way := out.lerp(shut, up).normalized() * r * (0.42 + 0.16 * sin(a))
		b.ribbon(PackedVector2Array([root, root + way * 0.45, root + way]), PackedFloat32Array([15.0, 11.0, 0.0]), _tint(3, Color(d.iron, fade)))
		b.ribbon(PackedVector2Array([root, root + way * 0.45, root + way * 0.94]), PackedFloat32Array([7.0, 5.5, 0.0]), _tint(3, Color(d.steel.lerp(d.frost, 0.25 + 0.75 * lit), fade)))
	b.ribbon(rim, _flat(13, 3.5), _tint(13, Color(d.steel.lerp(d.frost, 0.35 + 0.65 * lit), fade)))


## 덫 밑 얼어붙은 바닥: 사방으로 뻗은 서릿금.
static func frost(b: BrushRibbons, at: Vector2, r: float, d: HuntTrapData, grow: float, fade: float) -> void:
	for i in 9:
		var a := TAU * i / 9.0 + 0.4 * sin(i * 2.3)
		var long := r * (1.35 + 0.35 * sin(i * 4.1)) * grow
		var way := Vector2(cos(a), sin(a) * 0.55)
		var bend := way.orthogonal() * 0.12 * sin(i * 3.7)
		b.ribbon(PackedVector2Array([at + way * r * 0.2, at + (way * 0.6 + bend) * long, at + way * long]), PackedFloat32Array([9.0, 6.0, 0.0]), _tint(3, Color(d.steel.lerp(d.frost, 0.55), 0.5 * fade)))


## 가짜 눈더미: 이빨 없는 둥근 둔덕.
static func mound(b: BrushRibbons, at: Vector2, r: float, d: HuntTrapData, fade: float) -> void:
	for lay: Array in [[1.0, 0.0, 26.0, d.steel.lerp(d.frost, 0.45)], [0.72, -12.0, 24.0, d.steel.lerp(d.frost, 0.75)], [0.42, -24.0, 20.0, d.frost]]:
		var pts := PackedVector2Array()
		for i in 9:
			var a := PI * i / 8.0
			pts.append(at + Vector2(-cos(a) * r * float(lay[0]), float(lay[1]) + 10.0 - sin(a) * r * 0.3))
		b.ribbon(pts, PackedFloat32Array([6.0, 16.0, float(lay[2]), float(lay[2]), float(lay[2]), float(lay[2]), float(lay[2]), 16.0, 4.0]), _tint(9, Color(lay[3], 0.95 * fade)))


## 다물리는 움직임: 닫히기 시작한 뒤 t초의 벌어진 정도 (콱 닫히고 조금 튀었다 멎는다).
static func snap(t: float) -> float:
	if t <= 0.0:
		return 1.0
	return maxf(1.0 - t / 0.05, 0.0) if t < 0.05 else 0.16 * exp(-(t - 0.05) * 16.0) * absf(sin((t - 0.05) * 40.0))


static func _flat(n: int, w: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(n)
	a.fill(w)
	return a


static func _tint(n: int, c: Color) -> PackedColorArray:
	var a := PackedColorArray()
	a.resize(n)
	a.fill(c)
	return a
