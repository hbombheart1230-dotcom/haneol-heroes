class_name ClawRake
extends Node2D
## 묵포공 앞발 할퀴기 (12-23 메인 "벌 빼고 발톱 네 줄만"): 부채 판정 안에 발톱 네 줄이 한 번에 그어졌다가 꼬리부터 마른다.
## 네 줄이 나란히 비껴 나가고, 가운데가 굵고 양 끝이 뾰족하다. 먹 테 · 호박 몸 · 밝은 심. 그리기 한 번.

const SEGS := 18

var d: ClawRakeData
var aim := Vector2.RIGHT
var radius := 230.0
var half := 0.96
var side := 1.0
var _t := 0.0
var _brush := BrushRibbons.new()


static func play(parent: Node, data: ClawRakeData, origin: Vector2, dir: Vector2, p_radius: float, deg: float, p_side: float) -> ClawRake:
	if parent == null or data == null:
		return null
	var c := ClawRake.new()
	c.d = data
	c.aim = dir.normalized()
	c.radius = p_radius
	c.half = deg_to_rad(deg) * 0.5
	c.side = p_side
	c.z_index = 5
	parent.add_child(c)
	c.global_position = origin
	return c


func life() -> float:
	return d.stagger * (d.radii.size() - 1) + d.draw_on + d.hold + d.dry


## 줄 i의 자리 (u 0 처음 → 1 끝). 굵기까지 넣어도 부채 안이다.
func at(i: int, u: float) -> Vector2:
	var r := radius * minf(d.radii[i] * (1.0 + d.slant * (u - 0.5)), 1.0) - d.width * 0.5
	return aim.rotated(lerpf(-half, half, 0.5 + (u - 0.5) * d.sweep) * side) * r


func _process(delta: float) -> void:
	_t += delta
	if _t >= life():
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	_brush.clear()
	for lay: Array in [[1.0, d.ink], [0.7, d.body], [0.26, d.core]]:
		for i in d.radii.size():
			var t := _t - d.stagger * i
			if t <= 0.0:
				continue
			var k := clampf(t / d.draw_on, 0.0, 1.0)
			var tip := 1.0 - (1.0 - k) * (1.0 - k)
			var tail := pow(clampf((t - d.draw_on - d.hold) / d.dry, 0.0, 1.0), 1.4)
			if tail >= tip:
				continue
			var pts := PackedVector2Array()
			var wide := PackedFloat32Array()
			var col := PackedColorArray()
			for s in SEGS + 1:
				var q := float(s) / SEGS
				pts.append(at(i, lerpf(tail, tip, q)))
				wide.append(d.width * float(lay[0]) * pow(sin(PI * lerpf(0.02, 0.98, pow(q, 1.25))), 0.7) * (1.0 - 0.45 * tail))
				col.append(lay[1])
			_brush.ribbon(pts, wide, col)
	_brush.flush(self)
