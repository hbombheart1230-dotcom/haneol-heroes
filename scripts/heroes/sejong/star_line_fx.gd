class_name StarLineFx
extends MeshInstance2D
## 성좌진 별 사이의 줄 (36, 사용자 12-28 "세종 성좌진 아래 흰색 선 뭐야?"): 흰 빛 띠 대신 별에서 별로 그어지는 먹 붓 한 획.
## 긋는 동안과 치는 순간에만 획 안이 금빛으로 달고, 곧 먹만 남아 결을 따라 마른다. 줄 하나 = 그리기 한 번. 그림만.

const SEG := 8

var d: ConstellationLightData
var _t := 0.0


## a → b로 한 획. thick = 맞는 폭이 굵어진 배. 화면(Feedback)이 없으면 null.
static func spawn(p_d: ConstellationLightData, a: Vector2, b: Vector2, thick: float) -> StarLineFx:
	var f := Feedback.instance
	if f == null or f.fx == null or f.fx.get_parent() == null:
		return null
	var fx := StarLineFx.new()
	fx.d = p_d
	f.fx.get_parent().add_child(fx)
	fx.global_position = a
	fx.mesh = SjBrushMesh.ribbons([path(b - a, p_d.stroke_bow)])
	fx.material = SjBrushMesh.material({"kind": 1, "thick": p_d.stroke_px * thick, "fly": p_d.stroke_draw, "tail": 1.0, "ink": StarThread.INK})
	SjBrushMesh.under(fx)
	fx._look()
	return fx


## 붓으로 그은 줄이라 조금 휜다 (좌우는 줄마다).
static func path(to: Vector2, bow: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var side := to.orthogonal() * bow * (1.0 if VfxRng.f() < 0.5 else -1.0)
	for i in SEG:
		var k := float(i) / (SEG - 1)
		out.append(to * k + side * sin(PI * k))
	return out


## 금빛이 남은 몫: 치는 순간 1 → 먹 0.
func lit() -> float:
	return 1.0 - smoothstep(d.stroke_draw, d.stroke_draw + d.stroke_lit, _t)


func _process(delta: float) -> void:
	_t += delta
	if _t >= d.stroke_life:
		queue_free()
		return
	_look()


func _look() -> void:
	var m := material as ShaderMaterial
	var k := lit()
	m.set_shader_parameter("age", _t)
	m.set_shader_parameter("gold", d.stroke_wet.lerp(d.stroke_gold, k))
	m.set_shader_parameter("deep", Color(StarThread.INK, 1.0).lerp(d.stroke_deep, k))
	m.set_shader_parameter("hot", d.stroke_wet.lerp(d.stroke_hot, k))
	m.set_shader_parameter("heat", 0.5 * k)
	m.set_shader_parameter("gone", clampf((_t - d.stroke_life + d.stroke_dry) / d.stroke_dry, 0.0, 1.0))
