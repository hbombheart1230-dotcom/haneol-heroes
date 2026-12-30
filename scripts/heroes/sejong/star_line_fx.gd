class_name StarLineFx
extends MeshInstance2D
## 성좌진 별 사이의 줄 (36, 사용자 12-28 "세종 성좌진 아래 흰색 선 뭐야?"): 흰 빛 띠 대신 떨어지는 별의 꼬리를 옆으로 그은 듯 양 끝이 뽑히는 붓 한 획.
## 몸은 별과 같은 연노랑, 먹은 한쪽 가장자리에만 가늘게. 적을 치고 나면 가는 쪽부터 성기게 갈라지며 마른다. 줄 하나 = 그리기 한 번. 그림만.

const SEG := 8
const GROUP := &"star_lines"
const FLASH := 0.18  ## 같은 줄이 거듭 칠 때 밝아졌다 식는 초

var d: ConstellationLightData
var _t := 0.0
var _to := Vector2.ZERO
var _flash := FLASH
var again := false  ## 거듭 반짝임으로 다시 켜진 획
var _thick := 16.0  ## 획의 반 굵기 (px)
var rests := false  ## 그은 뒤 가늘어져 실선으로 남는다 (0장은 그대로 마른다)
var _age := 0.0     ## 처음 그은 뒤 흐른 초 (거듭 반짝여도 안 되돌아간다)


## a → b로 한 획. thick = 획의 반 굵기 (px). 화면(Feedback)이 없으면 null.
static func spawn(p_d: ConstellationLightData, a: Vector2, b: Vector2, thick: float, p_rests := false) -> StarLineFx:
	var f := Feedback.instance
	if f == null or f.fx == null or f.fx.get_parent() == null:
		return null
	for old: StarLineFx in f.get_tree().get_nodes_in_group(GROUP):  # 거듭 반짝임: 위에 또 긋지 않고 있던 획이 밝아지며 다시 젖는다 (겹치면 짚단으로 뭉쳤다). 영웅이 움직이면 시작점만 조금 다르다
		if old._to.distance_squared_to(b) < 1.0 and old.global_position.distance_to(a) <= p_d.finish_clear + 1.0:
			old._flash = 0.0
			old.again = true
			old._t = minf(old._t, p_d.stroke_draw)
			old._look()
			return old
	var fx := StarLineFx.new()
	fx.d = p_d
	fx._to = b
	fx._thick = thick
	fx.rests = p_rests
	fx.add_to_group(GROUP)
	fx.process_mode = Node.PROCESS_MODE_PAUSABLE  # 판(ALWAYS) 바로 아래: 패를 고르는 동안 함께 멈춘다 (SkillContext.add_to_world와 같게)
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
	_age += delta
	_flash += delta
	if _t >= d.stroke_life:
		queue_free()
		return
	_look()


func _look() -> void:
	var m := material as ShaderMaterial
	m.set_shader_parameter("age", _t)
	var heat := maxf(1.0 - _flash / FLASH, 0.0)
	var press := sin(PI * clampf((_t - d.stroke_draw) / maxf(d.stroke_press_time, 0.01), 0.0, 1.0)) if not again else heat * d.stroke_again  # 거듭 칠 때는 치는 틀에 가장 굵다
	var thin := lerpf(1.0, d.stroke_rest, smoothstep(0.0, d.stroke_rest_time, _age - d.stroke_draw)) if rests else 1.0
	m.set_shader_parameter("thick", _thick * thin * (1.0 + d.stroke_press * press))
	m.set_shader_parameter("heat", heat * (d.stroke_again_heat if again else 1.0))
	m.set_shader_parameter("gone", clampf((_t - d.stroke_life + d.stroke_dry) / maxf(d.stroke_dry, 0.01), 0.0, 1.0))
