class_name PhaseLook
extends RefCounted
## 우두머리 단계 전환 때 바닥 색 입힘 바꾸기 (BossPhaseData.look, 노량 지옥 "동틀 녘").
## 바닥 지도(Arena.map)의 floor_grade 셰이더 값만 fade초에 걸쳐 옮긴다: 그리기 호출·노드는 늘지 않는다.
## 지도에 셰이더가 없으면 (색 입힘이 꺼진 무대) 새로 입힌다. 빛 웅덩이·소품 빛은 그대로.

const FLOATS := ["value_mult", "saturation", "contrast", "pivot", "tint_mix", "tint_split"]
const COLORS := ["shadow_tint", "light_tint"]


static func apply(sp: Node, look: StageLook, fade: float) -> void:
	if look == null or sp == null or sp.get_parent() == null:
		return
	var arena := sp.get_parent().get_node_or_null("Arena") as Arena
	if arena == null or arena.map == null:
		return
	var m := arena.map.material as ShaderMaterial
	if m == null or fade <= 0.0:
		arena.map.grade(look.value_mult, look.saturation, look)
		return
	var tw := arena.create_tween().set_parallel(true)
	for p in FLOATS:
		tw.tween_method(func(v: float) -> void: m.set_shader_parameter(p, v), float(m.get_shader_parameter(p)), float(look.get(p)), fade)
	for p in COLORS:
		var from: Variant = m.get_shader_parameter(p)
		tw.tween_method(func(v: Color) -> void: m.set_shader_parameter(p, v), from if from is Color else Color.WHITE, look.get(p) as Color, fade)


## 시험·보고용: 지금 지도에 입힌 값 (없으면 빈 사전).
static func current(sp: Node) -> Dictionary:
	var arena := sp.get_parent().get_node_or_null("Arena") as Arena if sp and sp.get_parent() else null
	var m := arena.map.material as ShaderMaterial if arena and arena.map else null
	var out := {}
	if m:
		for p in FLOATS + COLORS:
			out[p] = m.get_shader_parameter(p)
	return out
