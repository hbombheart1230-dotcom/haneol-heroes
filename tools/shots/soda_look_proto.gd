extends Node2D
## 소다 '불타는 배 거인' 모습 시안 A (12-20, 분석용 — 합치지 않음): 몸에 붙은 화약 그을음 연기 + 검붉은 잉걸.
## 사임당 틀: 코드 붓 띠(BrushStrip, brush_stroke 그림)가 그어지고(draw-on) → 머물다 → 위로 흩어진다. 기본 도형 없음.
## 불꽃(주황·노랑)은 시마즈 '불' 몫이라 쓰지 않는다: 그을음 먹빛 연기 + 갈라진 틈의 검붉은 잉걸만.
## 그리기: 연기 띠 한 묶음(1, ink_wash) + 잉걸 금 한 묶음(1) = 그리기 호출 2.

const WASH := preload("res://assets/vfx/ink_wash.png")  # 부드러운 먹 번짐 (연기)
## 몸 화면 키 (세계 px, 12-20 실측 소다 661).
var h: float = 660.0
var _t: float = 0.0
## 연기 나는 자리 (발 기준, 키 비율)와 위상.
var plumes: Array = [
	[Vector2(-0.2, -0.74), 0.0], [Vector2(0.22, -0.72), 0.45], [Vector2(0.04, -0.86), 0.8],
	[Vector2(-0.3, -0.5), 1.3], [Vector2(0.3, -0.46), 1.7],
]
## 잉걸 자리 (키 비율): 어깨·가슴 갈라진 틈·치마 끝.
var embers: PackedVector2Array = PackedVector2Array([
	Vector2(-0.18, -0.68), Vector2(0.2, -0.66), Vector2(-0.08, -0.58), Vector2(0.1, -0.55),
	Vector2(-0.22, -0.3), Vector2(0.24, -0.28), Vector2(-0.12, -0.16), Vector2(0.14, -0.12),
	Vector2(0.0, -0.4), Vector2(-0.26, -0.42), Vector2(0.28, -0.4), Vector2(0.05, -0.2),
])
const SOOT := Color(0.2, 0.17, 0.16, 0.75)  # 그을음 연기: 검은 갑옷·어두운 바닥 위에서도 읽히는 회갈 먹빛
const EMBER := Color(0.58, 0.07, 0.04, 0.95)
const EMBER_CORE := Color(0.88, 0.26, 0.08, 0.9)
const CYCLE := 2.4


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var s := BrushStrip.new()
	for p in plumes:
		var k := fposmod(_t / CYCLE + float(p[1]) / CYCLE, 1.0)
		_plume(s, (p[0] as Vector2) * h, k, float(p[1]))
	s.flush(self, WASH)
	var b := InkBatch.new()  # 잉걸: 갑옷 틈을 따라 꺾인 가는 붓 금 (덩어리 대신 — 덩어리는 맞음 얼룩처럼 읽혔다)
	for i in embers.size():
		var f := 0.55 + 0.45 * sin(_t * (3.0 + i * 0.7) + i * 1.9)
		var at := embers[i] * h
		var seg_len := h * (0.035 + 0.015 * float(i % 3))
		var p0 := at
		for j in 3:
			var ang := -0.6 + 1.2 * fposmod(sin(float(i * 7 + j * 3)) * 43758.5, 1.0) + (0.0 if j % 2 == 0 else PI * 0.5)
			var p1 := p0 + Vector2.from_angle(ang) * seg_len / 3.0
			b.stroke(p0, p1, h * 0.012, Color(EMBER, EMBER.a * 0.6 * f))  # 번진 테
			b.stroke(p0, p1, h * 0.005, Color(EMBER_CORE, EMBER_CORE.a * f))  # 가운데 빛
			p0 = p1
	b.flush(self)


## 연기 띠 하나: k 0~0.35 그어짐(밑에서 위로), 0.35~0.7 머묾, 0.7~1 위로 흩어지며 옅어짐.
func _plume(s: BrushStrip, base: Vector2, k: float, seed: float) -> void:
	var grow := clampf(k / 0.35, 0.0, 1.0)
	var fade := 1.0 - clampf((k - 0.7) / 0.3, 0.0, 1.0)
	var lift := maxf(k - 0.7, 0.0) * h * 0.25
	var length := h * 0.5
	var n := 12
	s.cut()
	for i in n + 1:
		var u := float(i) / n
		if u > grow:
			break
		var y := -u * length - lift
		var x := sin(u * 5.0 + seed * 3.0 + _t * 1.3) * h * 0.035 * u + u * h * 0.05 * sin(seed * 7.0)
		var w := h * lerpf(0.1, 0.3, u)
		var at := base + Vector2(x, y)
		var a := SOOT.a * fade * (1.0 - u * 0.85)
		var c := Color(SOOT, a)
		s.pair(at - Vector2(w * 0.5, 0), at + Vector2(w * 0.5, 0), u, c, c)
