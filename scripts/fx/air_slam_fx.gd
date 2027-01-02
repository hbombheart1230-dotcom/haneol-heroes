class_name AirSlamFx
extends Node2D
## 띄워서 패기 내리꽂기 그림 (AirJuggle.slam·착지, 값은 AirJuggleData): 내리꽂힌 몸이 땅에 닿을 때 3타가 친 높이에서 발까지
## 세로 먹 자취 한 획 + 발밑 흙먼지 한 장 + 짧은 흔들림. 그림만 — 판정·이동은 AirJuggle/EnemyAir.
## 12-16 Codex 그림 검토: 내리꽂기가 앞으로 치는 호처럼만 보여 아래로 꽂힌 것이 안 읽힘 → 붓 그림 둘 (기본 도형 없음).
## 그리기: 적 하나 내리꽂기마다 이 노드 하나, 획 1 + 먼지 1 (slam_life초 동안만).
## 띄울 때 (AirLook, 20.9 '위로 띄워야지'): 발에서 위로 자라는 밝은 흙기둥 한 획 + 발밑 흙먼지 한 장 — 내리꽂기(먹, 위→아래)와 반대.

const META := &"air_slam_h"
## [자리(발), 높이(px, 0 = 먼지), 나이, 솟음(참 = 띄움 흙기둥), 남길 몫(thin이 붙인다)] — 곧장 위·아래 (12-17, 좌우 비킴 없음)
var _marks: Array = []
var data: AirJuggleData


## 3타가 공중 적을 내리꽂음: 맞은 높이만 적어 둔다 (그 뒤 3타 칼 박힘 멈춤 동안 그리면 부채 그림에 묻혀 사라짐, 12-16 Codex).
static func on_slam(en: Enemy, h: float) -> void:
	if en and is_instance_valid(en):
		en.set_meta(META, h)


## 내리꽂힌 몸이 땅에 닿음: 맞은 높이 → 발 세로 먹 자취 + 발밑 흙먼지 + 흔들림 (같은 순간에 함께).
static func on_land(en: Enemy) -> AirSlamFx:
	var h := 0.0
	if en and is_instance_valid(en) and en.has_meta(META):
		h = float(en.get_meta(META))
		en.remove_meta(META)
	var fx := _of(en)
	if fx:
		if h > 0.0:
			fx._marks.append([en.global_position, h, 0.0, false])
		fx._marks.append([en.global_position, 0.0, 0.0, false])
		_shake(fx.data.slam_shake)
	return fx


## 여럿이 함께 떨어져도 화면은 한 번 몫까지만 (40, 크리티컬 흔들림과 같은 규칙. 다섯이면 18px까지 쌓였다).
static func _shake(amount: float) -> void:
	var fb := Feedback.instance
	if fb:
		fb.add_trauma(ImpactFx.capped_trauma(fb.trauma, amount, amount))


## 땅에서 처음 띄움: 발에서 peak(그린 높이)까지 up_column_rise초 동안 자라는 흙기둥 + 발밑 흙먼지 (흔들림 없음 — 뇌진격 자기 흔들림).
static func on_launch(en: Enemy, peak: float) -> AirSlamFx:
	var fx := _of(en)
	if fx:
		fx._marks.append([en.global_position, peak, 0.0, true])
		fx._marks.append([en.global_position, 0.0, 0.0, false])
	return fx


## at 둘레 r(px) 안의 흙먼지를 k만큼만 남기고 옅게 (솟는 바위 앞을 먼지가 덮지 않게, 메인 12-27). 다른 자리의 먼지, 띄움 흙기둥과 먹 자취는 그대로.
static func thin(parent: Node, at: Vector2, r: float, k: float) -> void:
	for c in parent.get_children() if parent else []:
		var fx := c as AirSlamFx
		if fx == null:
			continue
		for m: Array in fx._marks:
			if m.size() == 4 and float(m[1]) <= 0.0 and at.distance_to(m[0]) <= r:
				m.append(k)


static func _of(en: Enemy) -> AirSlamFx:
	var d := AirJuggleData.get_default()
	var parent := en.get_parent() if en and is_instance_valid(en) else null
	if parent == null or (d.slam_streak_tex == null and d.slam_dust_tex == null):
		return null
	var fx := AirSlamFx.new()
	fx.data = d
	parent.add_child(fx)
	return fx


func _ready() -> void:
	top_level = true  # 자국은 땅에 남는다
	z_index = data.slam_z  # 3타 부채 그림 위 (밑이면 부채에 묻혀 안 읽힘)


func _process(delta: float) -> void:
	var keep: Array = []
	for m in _marks:
		m[2] += delta
		if m[2] < data.slam_life:
			keep.append(m)
	_marks = keep
	if _marks.is_empty():
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	for m in _marks:
		var col := data.slam_ink
		col.a *= 1.0 - clampf(float(m[2]) / maxf(data.slam_life, 0.001), 0.0, 1.0)
		var at: Vector2 = m[0]
		var h: float = m[1]
		if bool(m[3]) and data.slam_streak_tex:  # 띄움 흙기둥: 발에서 위로 자란다 (밝은 흙빛)
			var grow := clampf(float(m[2]) / maxf(data.up_column_rise, 0.001), 0.0, 1.0)
			var len := h * (1.0 - (1.0 - grow) * (1.0 - grow))
			var uc := data.up_column_color
			uc.a *= 1.0 - clampf(float(m[2]) / maxf(data.slam_life, 0.001), 0.0, 1.0)
			draw_set_transform(at + Vector2(0.0, -len * 0.5), PI * 0.5)
			draw_texture_rect(data.slam_streak_tex, Rect2(-len * 0.5, -data.up_column_width * 0.5, len, data.up_column_width), false, uc)
		elif h > 0.0 and data.slam_streak_tex:  # 자취: 맞은 높이 → 발 (곧장 아래)
			var top := Vector2(0.0, -h)
			var n := top.length()
			draw_set_transform(at + top * 0.5, top.angle())
			draw_texture_rect(data.slam_streak_tex, Rect2(-n * 0.5, -data.slam_streak_width * 0.5, n, data.slam_streak_width), false, col)
		elif h <= 0.0 and data.slam_dust_tex:  # 발밑 흙먼지 (밝은 흙빛: 어두운 부채·적 몸 위에서 읽힘, 나이 따라 퍼짐)
			var dc := data.slam_dust_color
			dc.a *= 1.0 - clampf(float(m[2]) / maxf(data.slam_life, 0.001), 0.0, 1.0)
			if m.size() > 4:
				dc.a *= float(m[4])
			var s := data.slam_dust_size * (1.0 + 0.5 * clampf(float(m[2]) / maxf(data.slam_life, 0.001), 0.0, 1.0))
			draw_set_transform(at, 0.0, Vector2(1.0, 0.45))
			draw_texture_rect(data.slam_dust_tex, Rect2(-s * 0.5, -s * 0.5, s, s), false, dc)
	draw_set_transform(Vector2.ZERO)
