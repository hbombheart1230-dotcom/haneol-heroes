class_name ZoneGate
extends Node2D
## 구역 넘는 자리의 문 (ZoneGateData): 구역에 들어설 때 넘는 자리마다 성한 문을 세우고, ZoneHop이 뛰어오르는 순간
## smash로 가까운 문을 부서진 그림으로 바꾼다 (+ 조각). Arena 자식 (지도·소품 위, 적·영웅은 y 정렬로 함께).
## 데이터·그림이 없으면 아무것도 세우지 않는다.

const NAME := "ZoneGate"

var data: ZoneGateData
## 지금 서 있는 문 (Sprite2D), 부서진 것 포함.
var gates: Array[Sprite2D] = []


## Arena의 문 층 (없으면 만든다).
static func layer(arena: Node) -> ZoneGate:
	var g := arena.get_node_or_null(NAME) as ZoneGate
	if g == null:
		g = ZoneGate.new()
		g.name = NAME
		g.y_sort_enabled = true
		arena.add_child(g)
	return g


## 이 구역의 넘는 자리마다 성한 문을 세운다 (앞 구역 문은 지운다). 다음 구역이 없거나 그림이 없으면 비운다.
func show_for(z: ZoneData, d: ZoneGateData, has_next: bool) -> void:
	clear()
	data = d
	if z == null or d == null or d.intact == null or not has_next:
		return
	var dir := z.exit_dir.normalized() if z.exit_dir != Vector2.ZERO else Vector2.UP
	for e in z.exits:
		var s := Sprite2D.new()
		s.texture = d.intact
		s.centered = false
		s.offset = Vector2(-d.intact.get_width() * 0.5, -d.intact.get_height())  # 발이 아래 가운데
		s.scale = Vector2.ONE * (d.height / maxf(d.intact.get_height(), 1.0))
		s.position = e + dir * d.ahead
		add_child(s)
		PropShadow.fit_sprite(s)  # 구워 둔 바닥 그림자 (12-24)
		gates.append(s)


func clear() -> void:
	for s in gates:
		if is_instance_valid(s):
			s.queue_free()
	gates.clear()


## 뛰는 자리(at)에서 가장 가까운 성한 문을 부순다 (reach 밖이면 그대로). 부순 문을 돌려준다 (없으면 null).
func smash(at: Vector2, dir: Vector2) -> Sprite2D:
	if data == null:
		return null
	var best: Sprite2D = null
	for s in gates:
		if is_instance_valid(s) and s.texture == data.intact and s.position.distance_to(at) <= data.reach \
				and (best == null or s.position.distance_to(at) < best.position.distance_to(at)):
			best = s
	if best == null:
		return null
	if data.broken:
		best.texture = data.broken
		best.offset = Vector2(-data.broken.get_width() * 0.5, -data.broken.get_height())
		best.scale = Vector2.ONE * (data.height / maxf(data.intact.get_height(), 1.0))  # 같은 배율 (부서진 그림은 낮아도 됨)
		PropShadow.fit_sprite(best)
	else:
		best.visible = false
	if data.break_vfx:
		Feedback.vfx_burst(data.break_vfx, best.position, dir)
	if data.pop_scale != 1.0 and data.pop_time > 0.0 and best.visible and is_inside_tree():
		var s0 := best.scale
		var tw := best.create_tween()
		tw.tween_property(best, "scale", s0 * data.pop_scale, data.pop_time * 0.4)
		tw.tween_property(best, "scale", s0, data.pop_time * 0.6)
	return best
