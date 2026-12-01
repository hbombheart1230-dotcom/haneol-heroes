class_name BossFrenzyAura
extends Node2D
## 광폭 우두머리 몸에 두르는 먹 기운 (BossFrenzyData.aura_*): 몸 뒤에 짙은 먹 원이 천천히 숨 쉬듯 커졌다 작아진다.
## 붉은색은 예고 전용이라 쓰지 않는다. 알파 0이면 붙이지 않는다.

var color: Color
var radius: float = 60.0
var hz: float = 1.6
var _t := 0.0


static func attach(e: Enemy, d: BossFrenzyData) -> BossFrenzyAura:
	if d.aura_color.a <= 0.0:
		return null
	var a := BossFrenzyAura.new()
	a.color = d.aura_color
	a.radius = e.body_radius * e.size_mult * d.aura_scale
	a.hz = d.aura_pulse_hz
	e.add_child(a)
	e.move_child(a, 0)  # 몸 그림(자식들)보다 먼저 그린다 = 뒤에 깔린다 (z는 그대로: 바닥보다 위)
	return a


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var k := 0.5 + 0.5 * sin(_t * TAU * hz)
	for i in 3:  # 바깥으로 옅어지는 먹 번짐 세 겹
		var r := radius * (0.7 + 0.18 * i) * (0.92 + 0.08 * k)
		draw_circle(Vector2.ZERO, r, Color(color, color.a * (0.55 - 0.15 * i) * (0.8 + 0.2 * k)))
