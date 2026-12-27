class_name PhaseLook
extends RefCounted
## 우두머리 단계 전환 때 바닥 색 입힘 바꾸기 (BossPhaseData.look, 노량 지옥 "동틀 녘").
## 바닥 지도(Arena.map)의 floor_grade 셰이더 값만 fade초에 걸쳐 옮긴다: 그리기 호출·노드는 늘지 않는다.
## 지도에 셰이더가 없으면 (색 입힘이 꺼진 무대) 새로 입힌다. 빛 웅덩이·소품 빛은 그대로.

const FLOATS := ["value_mult", "saturation", "contrast", "pivot", "tint_mix", "tint_split"]
const COLORS := ["shadow_tint", "light_tint"]


const OWNER := &"phase_look_owner"
const BEFORE := &"phase_look_before"  # 처음 바꾸기 전 값 (restore)
const FADING := &"phase_look_tween"


## by = 바닥 색을 바꾸는 대장. 바닥 색은 한꺼번에 하나: 먼저 바꾼 대장이 살아 있는 동안 다른 대장은 못 바꾼다 (대장 둘, 메인 12-24).
static func apply(sp: Node, look: StageLook, fade: float, by: Enemy = null) -> void:
	if look == null or sp == null or sp.get_parent() == null:
		return
	var arena := sp.get_parent().get_node_or_null("Arena") as Arena
	if arena == null or arena.map == null:
		return
	if by:
		var held := MetaRef.live(arena, OWNER) as Enemy
		if held and held != by and held.health and not held.health.is_dead():
			return
		arena.set_meta(OWNER, by)
	var m := arena.map.material as ShaderMaterial
	if not arena.has_meta(BEFORE):
		arena.set_meta(BEFORE, current(sp))
	if m == null:  # 색 입힘이 꺼진 무대: 새로 입힌다
		arena.map.grade(look.value_mult, look.saturation, look)
		return
	var tw := arena.create_tween().set_parallel(true) if fade > 0.0 else null
	if tw:
		arena.set_meta(FADING, tw)
	for p in FLOATS + COLORS:  # 같은 재질에 값만 (바닥 결 detail_texture 등 다른 값은 그대로)
		var to: Variant = look.get(p)
		var from: Variant = m.get_shader_parameter(p)
		if tw == null or from == null or typeof(from) != typeof(to):  # 처음 입히는 값(look 없이 입힌 지도)은 바로
			m.set_shader_parameter(p, to)
		elif to is Color:
			tw.tween_method(func(v: Color) -> void: m.set_shader_parameter(p, v), from, to, fade)
		else:
			tw.tween_method(func(v: float) -> void: m.set_shader_parameter(p, v), float(from), float(to), fade)


## 처음 색으로 되돌린다 (한 판에서 대장이 이어질 때, 적장 사냥 12-27). 바뀐 적이 없으면 그대로.
static func restore(sp: Node) -> void:
	var arena := sp.get_parent().get_node_or_null("Arena") as Arena if sp and sp.get_parent() else null
	if arena == null or arena.map == null or not arena.has_meta(BEFORE):
		return
	var tw: Variant = arena.get_meta(FADING, null)
	if tw is Tween:
		(tw as Tween).kill()
	var was: Dictionary = arena.get_meta(BEFORE)
	for k in [BEFORE, FADING, OWNER]:
		if arena.has_meta(k):
			arena.remove_meta(k)
	if was.is_empty():
		arena.map.material = null
		return
	for p in was:
		(arena.map.material as ShaderMaterial).set_shader_parameter(p, was[p])


## 시험·보고용: 지금 지도에 입힌 값 (없으면 빈 사전).
static func current(sp: Node) -> Dictionary:
	var arena := sp.get_parent().get_node_or_null("Arena") as Arena if sp and sp.get_parent() else null
	var m := arena.map.material as ShaderMaterial if arena and arena.map else null
	var out := {}
	if m:
		for p in FLOATS + COLORS:
			out[p] = m.get_shader_parameter(p)
	return out
