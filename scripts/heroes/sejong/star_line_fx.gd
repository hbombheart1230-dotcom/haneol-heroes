class_name StarLineFx
extends MeshInstance2D
## 성좌진 별 사이의 줄 (36, 사용자 12-28 "세종 성좌진 아래 흰색 선 뭐야?"): 흰 빛 띠 대신 별에서 굵게 나서 다음 별로 가늘어지는 붓 한 획.
## 몸은 별과 같은 금빛, 가장자리만 얇은 먹. 적을 치고 나면 가는 쪽부터 성기게 갈라지며 마른다. 줄 하나 = 그리기 한 번. 그림만.

const SEG := 8
const GROUP := &"star_lines"
const FLASH := 0.12  ## 같은 줄이 거듭 칠 때 밝아졌다 식는 초

var d: ConstellationLightData
var _t := 0.0
var _to := Vector2.ZERO
var _flash := FLASH


## a → b로 한 획. thick = 획의 반 굵기 (px). 화면(Feedback)이 없으면 null.
static func spawn(p_d: ConstellationLightData, a: Vector2, b: Vector2, thick: float) -> StarLineFx:
	var f := Feedback.instance
	if f == null or f.fx == null or f.fx.get_parent() == null:
		return null
	for old: StarLineFx in f.get_tree().get_nodes_in_group(GROUP):  # 거듭 반짝임: 위에 또 긋지 않고 있던 획이 한 번 밝아진다 (겹치면 짚단으로 뭉쳤다)
		if old.global_position.distance_squared_to(a) < 1.0 and old._to.distance_squared_to(b) < 1.0 and old._t < p_d.stroke_life - p_d.stroke_dry * 0.5:
			old._flash = 0.0
			return old
	var fx := StarLineFx.new()
	fx.d = p_d
	fx._to = b
	fx.add_to_group(GROUP)
	f.fx.get_parent().add_child(fx)
	fx.global_position = a
	fx.mesh = SjBrushMesh.ribbons([path(b - a, p_d.stroke_bow)])
	fx.material = SjBrushMesh.material({"kind": 2, "thick": thick, "size": a.distance_to(b), "fly": p_d.stroke_draw, "rim": p_d.stroke_rim,
		"hot": p_d.stroke_core, "gold": p_d.stroke_gold, "deep": p_d.stroke_deep, "ink": Color(StarThread.INK, 1.0)})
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


func _process(delta: float) -> void:
	_t += delta
	_flash += delta
	if _t >= d.stroke_life:
		queue_free()
		return
	_look()


func _look() -> void:
	var m := material as ShaderMaterial
	m.set_shader_parameter("age", _t)
	m.set_shader_parameter("heat", maxf(1.0 - _flash / FLASH, 0.0))
	m.set_shader_parameter("gone", clampf((_t - d.stroke_life + d.stroke_dry) / d.stroke_dry, 0.0, 1.0))
