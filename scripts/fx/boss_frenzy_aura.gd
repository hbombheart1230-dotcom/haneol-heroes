class_name BossFrenzyAura
extends Node2D
## 광폭 우두머리 몸에 두르는 먹 기운 (BossFrenzyData.aura_*): 몸 뒤에 짙은 먹 원이 천천히 숨 쉬듯 커졌다 작아진다.
## 붉은색은 예고 전용이라 쓰지 않는다. 알파 0이면 붙이지 않는다.

var color: Color
var radius: float = 60.0
var hz: float = 1.6
## 몸 둘레 금빛 고리 (광폭 동안 계속, 사용자 시험판 11 "하나도 안 보여"): 색(알파 0이면 없음)·두께·반지름.
var ring_color: Color = Color(0, 0, 0, 0)
var ring_width: float = 6.0
var ring_radius: float = 40.0
var _t := 0.0
## 외침 동안 크게 번졌다 가라앉음 (BossFrenzyRoar.start → flare).
var _flare_left := 0.0
var _flare_total := 1.0
## 외침 동안 바깥으로 튀는 붓 획 (BossFrenzyData.burst_*): 수·먹색·금색 (번갈아). 0이면 없음.
var burst: int = 0
var burst_ink: Color
var burst_gold: Color
var _batch := InkBatch.new()


static func attach(e: Enemy, d: BossFrenzyData) -> BossFrenzyAura:
	if d.aura_color.a <= 0.0 and d.ring_color.a <= 0.0:
		return null
	var a := BossFrenzyAura.new()
	a.name = "BossFrenzyAura"
	a.color = d.aura_color
	a.radius = e.body_radius * EnemySprite.look(e) * d.aura_scale
	a.hz = d.aura_pulse_hz
	a.ring_color = d.ring_color
	a.ring_width = d.ring_width
	a.ring_radius = e.body_radius * EnemySprite.look(e) * d.ring_scale
	a.burst = d.burst_strokes
	a.burst_ink = d.burst_color
	a.burst_gold = d.burst_gold
	e.add_child(a)
	e.move_child(a, 0)  # 몸 그림(자식들)보다 먼저 그린다 = 뒤에 깔린다 (z는 그대로: 바닥보다 위)
	return a


## 외침 동안 크게 번진다 (seconds초에 걸쳐 1.8배 → 1배).
func flare(seconds: float) -> void:
	_flare_total = maxf(seconds, 0.01)
	_flare_left = _flare_total


func _process(delta: float) -> void:
	_t += delta
	_flare_left = maxf(_flare_left - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	var k := 0.5 + 0.5 * sin(_t * TAU * hz)
	for i in 3:  # 바깥으로 옅어지는 먹 번짐 세 겹
		var r := radius * (0.7 + 0.18 * i) * (0.92 + 0.08 * k) * (1.0 + 0.8 * _flare_left / _flare_total)
		InkPaint.wash(self, Vector2.ZERO, r * 1.12, Color(color, color.a * (0.62 - 0.15 * i) * (0.8 + 0.2 * k)))  # 먹 번짐 세 겹
	if burst > 0 and _flare_left > 0.0:  # 외침: 붓 획이 몸에서 바깥으로 튀어 나가며 옅어진다 (같은 그림 한 장을 연달아 — 한 묶음으로 그린다)
		var p := 1.0 - _flare_left / _flare_total
		_batch.clear()
		for i in burst:
			var ang := TAU * (i + 0.37 * (i % 3)) / burst - PI * 0.5
			var reach := radius * (0.45 + 0.75 * ease(p, 0.35))
			var length := radius * (0.55 - 0.25 * p) * (0.8 + 0.4 * ((i * 7) % 5) / 4.0)
			var col := burst_gold if i % 3 == 0 else burst_ink
			_batch.stamp(Transform2D(ang, Vector2.from_angle(ang) * reach),
				Rect2(Vector2(-length, -length * 0.22) * 0.5, Vector2(length, length * 0.22)), Color(col, col.a * (1.0 - p)))
		_batch.flush(self, InkPaint.STROKE)  # 붓 획 모두 그리기 호출 하나 (stamp는 획마다 변환이라 하나씩 들었다: 광폭 평균 222 → 235)
	if ring_color.a > 0.0:  # 금빛 고리: 박자에 맞춰 밝아졌다 옅어지고, 외침 동안 크게
		var rr := ring_radius * (1.0 + 0.5 * _flare_left / _flare_total) * (0.96 + 0.06 * k)
		var lit := Color(ring_color, ring_color.a * (0.6 + 0.4 * k))
		InkPaint.stamp(self, InkPaint.RING, Vector2.ZERO, 1.1, Vector2.ONE * 2.0 * (rr + ring_width * 2.0), Color(ring_color, lit.a * 0.4))  # 번지는 바깥 획
		for j in 3:  # 고리 그림은 한쪽이 아주 가늘어, 셋을 돌려 겹쳐 가는 자리를 흩는다
			InkPaint.stamp(self, InkPaint.RING, Vector2.ZERO, TAU * j / 3.0, Vector2.ONE * 2.0 * (rr + ring_width * 0.35 * j), lit)
