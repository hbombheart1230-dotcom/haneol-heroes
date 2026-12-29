class_name GwFloorLook
extends RefCounted
## 그 자리의 무대 바닥이 화면에 보이는 색을 땅 그림의 재질에 싣는다 (gw_floor.gdshaderinc의 값): 들린 땅, 솟는 바위의 획이 함께 쓴다.

const GRADE: Array[StringName] = [&"detail_tex", &"detail_strength", &"map_px", &"detail_px", &"value_mult", &"saturation", &"contrast", &"pivot", &"shadow_tint", &"light_tint", &"tint_mix", &"tint_split"]


## 무대 바닥 그림과 그 색 보정을 싣는다 (Arena.MapLayer와 같은 자리·같은 값). 지도가 없으면 바닥 색만.
static func dress(m: ShaderMaterial, fx: Node, at: Vector2) -> void:
	var arena := fx.get_parent().get_node_or_null(^"Arena") as Arena
	if arena == null:
		m.set_shader_parameter("floor_tint", Color(0.58, 0.4, 0.17))
		return
	if not arena.has_map():
		m.set_shader_parameter("floor_tint", arena.theme.floor_base if arena.theme else Ink.PAPER)
		return
	var map := arena.map
	var size := Vector2.ONE * map.tile_px if map.tile_px > 0.0 else map.rect.size
	if map.tile_px > 0.0:
		size.y *= float(map.texture.get_height()) / maxf(map.texture.get_width(), 1.0)
	m.set_shader_parameter("has_floor", true)
	m.set_shader_parameter("floor_tex", map.texture)
	m.set_shader_parameter("floor_tint", map.tint)
	m.set_shader_parameter("floor_at", (map.to_local(at) - map.rect.position) / size)
	m.set_shader_parameter("floor_step", Vector2.ONE / size)
	var edge := arena.edge
	if edge and edge.visible and edge.texture:  # 바닥 위 어둠 한 겹: 빠지면 판만 허옇게 뜬다
		m.set_shader_parameter("over_tex", edge.texture)
		m.set_shader_parameter("over", edge.modulate.a)
		m.set_shader_parameter("over_at", (edge.to_local(at) - edge.rect.position) / edge.rect.size)
		m.set_shader_parameter("over_step", Vector2.ONE / edge.rect.size)
	var grade := map.material as ShaderMaterial
	if grade:
		m.set_shader_parameter("graded", true)
		for k: StringName in GRADE:
			var v: Variant = grade.get_shader_parameter(k)
			if v != null:
				m.set_shader_parameter(k, v)
