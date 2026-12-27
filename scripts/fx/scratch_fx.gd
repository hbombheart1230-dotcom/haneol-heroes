class_name ScratchFx
extends Node2D
## 잎 터짐 (33, ScratchData): 마름모 조각. 그림만.

var data: ScratchData
var _leaves: Array = []  # [시작, 속도, 돌기, 크기]
var _t := 0.0


## 한 자리에서 잎만 사방으로.
static func burst(parent: Node, d: ScratchData, at: Vector2) -> ScratchFx:
	if parent == null or d == null or d.leaves <= 0:
		return null
	var n := ScratchFx._make(parent, d, at)
	for i in d.leaves:
		var way := Vector2.from_angle(TAU * (i + VfxRng.f() * 0.6) / d.leaves)
		n._leaf(way * 46.0, way)
	return n


static func _make(parent: Node, d: ScratchData, at: Vector2) -> ScratchFx:
	var n := ScratchFx.new()
	n.data = d
	parent.add_child(n)
	n.global_position = at
	BossHitFx.below_bodies(parent, n)
	return n


func _leaf(at: Vector2, way: Vector2) -> void:
	_leaves.append([at, way * data.leaf_fly * (0.4 + 0.8 * VfxRng.f()), (VfxRng.f() - 0.5) * 9.0, data.leaf_px * (0.6 + 0.7 * VfxRng.f())])


func _process(delta: float) -> void:
	_t += delta
	if _t >= data.leaf_life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := clampf(_t / maxf(data.leaf_life, 0.01), 0.0, 1.0)
	if k >= 1.0:
		return
	var go := (1.0 - (1.0 - k) * (1.0 - k)) * data.leaf_life
	var col := data.leaf
	col.a *= 1.0 - k * k
	for l: Array in _leaves:
		var at: Vector2 = l[0] + l[1] * go + Vector2(0.0, 60.0 * k * k)
		var ax: Vector2 = Vector2.from_angle((l[1] as Vector2).angle() + l[2] * go) * l[3] * 0.5
		var w: Vector2 = ax.orthogonal() * 0.34
		draw_colored_polygon(PackedVector2Array([at - ax, at - ax * 0.2 + w, at + ax, at - w]), col)
