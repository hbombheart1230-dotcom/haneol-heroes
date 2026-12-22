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
## 대장 원소 그림 (FrenzyElementData, 12-22): 있으면 먹 번짐 세 겹·금빛 고리 대신 원소 고리 그림 + 먹 번짐 한 겹, 외침 획도 원소 그림.
var el: FrenzyElementData
## 거인 기운(GiantAura)이 붙은 대장: 몸 둘레는 거인 기운 몫 (두 배 안 되게) — 원소 그림은 외침 획만.
var giant := false
var _batch := InkBatch.new()
## 몸 앞을 지나는 조각 (떼 날기만).
var _front: Node2D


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
	a.el = element_of(e)
	if a.el:
		a.ring_color = Color(0, 0, 0, 0)  # 금빛 고리 없앰 (원소 대장만)
		a.giant = is_instance_valid(MetaRef.live(e, GiantAura.META))
		glow(e, a.el.body_glow, a.el.body_glow_from)
	e.add_child(a)
	if a.el and a.el.mote_tex and a.el.mote_mode == 1 and not a.giant:  # 떼 날기: 셋에 하나는 몸 앞으로 지나간다
		a._front = Node2D.new()
		a._front.name = "BossFrenzyMotes"
		e.add_child(a._front)
		a._front.draw.connect(a._draw_motes.bind(a._front, true))
	e.move_child(a, 0)  # 몸 그림(자식들)보다 먼저 그린다 = 뒤에 깔린다 (z는 그대로: 바닥보다 위)
	return a


## 원소 광폭 그림: 대장 원소가 켜져 있고 그 벌에 frenzy가 있을 때만 (원소 없는 우두머리는 null = 예전 그림).
static func element_of(e: Enemy) -> FrenzyElementData:
	var fx := e.data.attack_fx if e != null and e.data != null else null
	return fx.element_set().frenzy if BossElementFx.on(fx) else null


## 몸에 올라오는 원소 불빛 (실시간 3D 적 재질 enemy_live, 없는 재질이면 아무 일도 안 함).
static func glow(e: Enemy, c: Color, from: float) -> void:
	var m := (e.sprite.material if e.sprite else null) as ShaderMaterial
	if m == null or c.a <= 0.0:
		return
	m.set_shader_parameter("glow_color", c)
	m.set_shader_parameter("glow_from", from)


## 외침 동안 크게 번진다 (seconds초에 걸쳐 1.8배 → 1배).
func flare(seconds: float) -> void:
	_flare_total = maxf(seconds, 0.01)
	_flare_left = _flare_total


func _process(delta: float) -> void:
	_t += delta
	_flare_left = maxf(_flare_left - delta, 0.0)
	queue_redraw()
	if _front:
		_front.queue_redraw()


func _draw() -> void:
	var k := 0.5 + 0.5 * sin(_t * TAU * hz)
	var swell := (0.92 + 0.08 * k) * (1.0 + 0.8 * _flare_left / _flare_total)
	if el:
		_draw_element(k, swell)
	else:
		for i in 3:  # 바깥으로 옅어지는 먹 번짐 세 겹
			var r := radius * (0.7 + 0.18 * i) * swell
			InkPaint.wash(self, Vector2.ZERO, r * 1.12, Color(color, color.a * (0.62 - 0.15 * i) * (0.8 + 0.2 * k)))  # 먹 번짐 세 겹
	if burst > 0 and _flare_left > 0.0:  # 외침: 붓 획이 몸에서 바깥으로 튀어 나가며 옅어진다 (같은 그림 한 장을 연달아 — 한 묶음으로 그린다)
		var p := 1.0 - _flare_left / _flare_total
		_batch.clear()
		var thick := el.burst_thick if el and el.burst_tex else 0.22
		for i in burst:
			var ang := TAU * (i + 0.37 * (i % 3)) / burst - PI * 0.5
			var reach := radius * (0.45 + 0.75 * ease(p, 0.35))
			var length := radius * (0.55 - 0.25 * p) * (0.8 + 0.4 * ((i * 7) % 5) / 4.0)
			var col := burst_gold if i % 3 == 0 else burst_ink
			if el and el.burst_tex:
				col = el.burst_tint  # 원소 그림 제 색 (금색 없음)
			_batch.stamp(Transform2D(ang, Vector2.from_angle(ang) * reach),
				Rect2(Vector2(-length, -length * thick) * 0.5, Vector2(length, length * thick)), Color(col, col.a * (1.0 - p)))
		_batch.flush(self, el.burst_tex if el and el.burst_tex else InkPaint.STROKE)  # 붓 획 모두 그리기 호출 하나
	if ring_color.a > 0.0:  # 금빛 고리: 박자에 맞춰 밝아졌다 옅어지고, 외침 동안 크게
		var rr := ring_radius * (1.0 + 0.5 * _flare_left / _flare_total) * (0.96 + 0.06 * k)
		var lit := Color(ring_color, ring_color.a * (0.6 + 0.4 * k))
		InkPaint.stamp(self, InkPaint.RING, Vector2.ZERO, 1.1, Vector2.ONE * 2.0 * (rr + ring_width * 2.0), Color(ring_color, lit.a * 0.4))  # 번지는 바깥 획
		for j in 3:  # 고리 그림은 한쪽이 아주 가늘어, 셋을 돌려 겹쳐 가는 자리를 흩는다
			InkPaint.stamp(self, InkPaint.RING, Vector2.ZERO, TAU * j / 3.0, Vector2.ONE * 2.0 * (rr + ring_width * 0.35 * j), lit)


## 원소 몸 둘레: 먹 번짐 한 겹 + 천천히 도는 원소 고리 그림 한 장 (거인이면 둘 다 거인 기운 몫이라 없음).
func _draw_element(k: float, swell: float) -> void:
	if giant:
		return
	if el.under_alpha > 0.0:
		InkPaint.wash(self, Vector2.ZERO, radius * 0.95 * swell, Color(color, color.a * el.under_alpha * (0.8 + 0.2 * k)))
	if el.mote_tex:
		_draw_motes(self, false)
	elif el.aura_tex:
		var d := ring_radius * 2.0 * el.aura_size * swell  # 예전 금빛 고리 자리 (그림 띠가 반지름 ~0.8에 있어 aura_size 1.3이면 띠 ≈ 그 고리)
		InkPaint.stamp(self, el.aura_tex, Vector2.ZERO, _t * el.aura_spin, Vector2(d, d), Color(1, 1, 1, el.aura_alpha * (0.75 + 0.25 * k)))


## 몸 기운 조각들 (한 그림을 한 묶음 = 그리기 호출 하나, 떼 날기는 몸 앞 몫까지 둘). 자리는 판정 반지름이 아니라 그려진 몸
## (GuardIcon.head_top·half_width)에 맞춘다 — 반지름으로 잡으면 큰 몸 그림 뒤에 다 가려진다 (12-22 촬영).
## 조각마다 i로 정한 값만 쓴다 (전역 난수 없음 — 시뮬 결정성).
func _draw_motes(canvas: CanvasItem, front: bool) -> void:
	var e := get_parent() as Enemy
	if e == null:
		return
	var g := GuardIconData.get_default()
	var half := Vector2(GuardIcon.half_width(e, g), -GuardIcon.head_top(e, g))  # x = 몸 반 너비, y = 발에서 머리 위까지
	_batch.clear()
	for i in maxi(el.mote_count, 1):
		if el.mote_mode == 1 and (i % 3 == 0) != front:
			continue
		var m := mote_at(i, _t, half, el)
		var ln: float = m["len"] * (1.0 + 0.25 * _flare_left / _flare_total)
		if el.mote_mode == 0:
			_lick(Transform2D(m["rot"], m["pos"]), ln, i, el.mote_alpha * float(m["alpha"]))
			continue
		_batch.stamp(Transform2D(m["rot"], m["pos"]), Rect2(Vector2(-ln, -ln * el.mote_thick) * 0.5, Vector2(ln, ln * el.mote_thick)),
			Color(1, 1, 1, el.mote_alpha * float(m["alpha"])))
	_batch.flush(canvas, el.mote_tex)


## 불길 한 갈래 (12-22 메인 "딱지처럼 보임"): 그림 한 장을 길이로 잘라, 뿌리는 옅게 몸에 녹이고 끝으로 갈수록 물결치게 휜다. 같은 묶음 (그리기 호출 그대로).
const LICK_CUTS := 7


func _lick(xf: Transform2D, ln: float, i: int, alpha: float) -> void:
	var wide := ln * el.mote_thick * 0.5
	var last: Array = []
	for k in LICK_CUTS + 1:
		var u := float(k) / LICK_CUTS
		var bend := lick_bend(u, _t, i) * ln
		var c := Color(1, 1, 1, alpha * smoothstep(0.0, el.mote_root, u))
		var x := (u - 0.5) * ln
		var now := [xf * Vector2(x, bend - wide), xf * Vector2(x, bend + wide), u, c]
		if k > 0:
			_batch.tex_quad(PackedVector2Array([last[0], now[0], now[1], last[1]]), PackedColorArray([last[3], c, c, last[3]]),
				PackedVector2Array([Vector2(last[2], 0), Vector2(u, 0), Vector2(u, 1), Vector2(last[2], 1)]))
		last = now


## 갈래 i가 뿌리에서 u(0~1)만큼 간 자리의 옆 휨 (길이 몫, 순수 계산): 뿌리 0, 끝으로 갈수록 크게, 물결이 뿌리 → 끝으로 흐른다.
static func lick_bend(u: float, t: float, i: int) -> float:
	return u * u * (0.13 * sin(t * 9.0 - u * 4.5 + i * 1.9) + 0.05 * sin(t * 15.0 - u * 8.0 + i * 0.7))


## 조각 i의 t초 자리·돌림·길이·진하기 (순수 계산). body: x = 몸 반 너비, y = 몸 키.
static func mote_at(i: int, t: float, body: Vector2, d: FrenzyElementData) -> Dictionary:
	var a := _h(i, 1.0)
	var b := _h(i, 2.0)
	var ln := body.y * d.mote_size * (0.8 + 0.4 * b)
	if d.mote_mode == 0:  # 치솟기: 등·어깨·옆구리 (뿌리는 몸 뒤에 숨음)에서 솟는다. 가쪽일수록 아래에서 나와 바깥으로 기울고, 길이가 제각각이라 관처럼 안 보인다
		var ph := fposmod(t * d.mote_rate * (0.8 + 0.4 * a) + a, 1.0)
		var side := 2.0 * (i + 0.5) / maxi(d.mote_count, 1) - 1.0
		var pos := Vector2(side * body.x * 1.35, -body.y * (0.72 - 0.34 * absf(side) + 0.32 * ph))
		return {"pos": pos, "rot": -PI * 0.5 + side * 0.65 + 0.12 * sin(t * 5.0 + i), "len": ln * (0.65 + 0.5 * a) * (0.75 + 0.5 * sin(PI * ph)), "alpha": sin(PI * ph)}
	# 떼 날기: 가로·세로 빠르기가 달라 길이 서로 엇갈린다 (한 바퀴 도는 고리가 서지 않는다)
	var wx := d.mote_rate * (0.7 + 0.7 * a)
	var wy := d.mote_rate * (1.1 + 0.8 * b)
	var span := Vector2(body.x * (1.2 + 0.9 * b), body.y * (0.3 + 0.3 * a))
	var at := Vector2(sin(wx * t + TAU * a), sin(wy * t + TAU * b))
	var go := Vector2(cos(wx * t + TAU * a) * wx * span.x, cos(wy * t + TAU * b) * wy * span.y)
	return {"pos": Vector2(0, -body.y * 0.5) + at * span, "rot": go.angle(), "len": ln, "alpha": 1.0}


static func _h(i: int, s: float) -> float:
	return fposmod(sin(i * 12.9898 + s * 78.233) * 43758.5453, 1.0)
