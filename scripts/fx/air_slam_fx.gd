class_name AirSlamFx
extends Node2D
## 띄워서 패기 내리꽂기 그림 (AirJuggle.slam·착지, 값은 AirJuggleData): 3타가 공중 잡몹을 칠 때 맞은 높이에서 발까지
## 세로 먹 자취 한 획, 땅에 닿을 때 발밑 먹 먼지 한 장 + 짧은 흔들림. 그림만 — 판정·이동은 AirJuggle/EnemyAir.
## 12-16 Codex 그림 검토: 내리꽂기가 앞으로 치는 호처럼만 보여 아래로 꽂힌 것이 안 읽힘 → 붓 그림 둘 (기본 도형 없음).
## 그리기: 적 하나 내리꽂기마다 이 노드 하나, 획 1 + 먼지 1 (slam_life초 동안만).

## [자리(발), 높이(px, 0 = 먼지), 나이]
var _marks: Array = []
var data: AirJuggleData


## 3타가 공중 적을 내리꽂음: 맞은 높이 h에서 발까지 세로 자취.
static func on_slam(en: Enemy, h: float) -> AirSlamFx:
	var fx := _of(en)
	if fx:
		fx._marks.append([en.global_position, h, 0.0])
	return fx


## 내리꽂힌 몸이 땅에 닿음: 발밑 먹 먼지 + 흔들림.
static func on_land(en: Enemy) -> AirSlamFx:
	var fx := _of(en)
	if fx:
		fx._marks.append([en.global_position, 0.0, 0.0])
		Feedback.shake(fx.data.slam_shake)
	return fx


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
		if h > 0.0 and data.slam_streak_tex:  # 세로 자취: 맞은 높이 → 발
			draw_set_transform(at + Vector2(0.0, -h * 0.5), PI * 0.5)
			draw_texture_rect(data.slam_streak_tex, Rect2(-h * 0.5, -data.slam_streak_width * 0.5, h, data.slam_streak_width), false, col)
		elif h <= 0.0 and data.slam_dust_tex:  # 발밑 먹 먼지 (나이 따라 조금 퍼짐)
			var s := data.slam_dust_size * (1.0 + 0.4 * clampf(float(m[2]) / maxf(data.slam_life, 0.001), 0.0, 1.0))
			draw_set_transform(at, 0.0, Vector2(1.0, 0.45))
			draw_texture_rect(data.slam_dust_tex, Rect2(-s * 0.5, -s * 0.5, s, s), false, col)
	draw_set_transform(Vector2.ZERO)
