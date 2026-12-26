class_name WindPassFx
extends Node2D
## 필살이 스쳐 가는 바람 한 줄기 (PilsalResult.dodged): 붓털 다발 셋이 휘며 지나간다. 게임 시간으로 흐르고 저절로 사라진다.

const LIFE := 0.42
const LENGTH := 460.0
const ALPHA := 1.4  ## 짧게 한 번이라 흐르는 바람보다 진하게

var look: BossWindLookData
var _t := 0.0
var _ink := WindHairs.new()


static func add(parent: Node, d: BossWindLookData, at: Vector2, along: Vector2) -> WindPassFx:
	if parent == null or d == null:
		return null
	var v := WindPassFx.new()
	v.look = d
	v.top_level = true
	v.z_index = 2
	parent.add_child(v)
	v.global_position = at
	v.rotation = along.angle()
	return v


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	_ink.clear()
	var k := _t / LIFE
	for i in 3:
		var head := (1.0 + look.length) * minf(k * 1.25 - 0.1 * i, 1.0)
		var mid := PackedVector2Array()
		var fade := PackedFloat32Array()
		for n in WindHairs.POINTS:
			var u := head - look.length * (1.0 - float(n) / float(WindHairs.POINTS - 1))
			var x := clampf(u, 0.0, 1.0)
			mid.append(Vector2((x - 0.5) * LENGTH, (float(i) - 1.0) * 24.0 - sin(x * PI) * look.bend * (0.7 + 0.3 * i)))
			fade.append(ALPHA * WindHairs.ends(u))
		_ink.bundle(look, mid, fade, Vector2.DOWN, look.pass_mid if i == 1 and look.pass_mid.a > 0.0 else look.tint_a, i)
	_ink.flush(self)
