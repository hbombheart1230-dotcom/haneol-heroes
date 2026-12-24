class_name ZoneLook
extends RefCounted
## 구역 바닥 입히기 (ZoneHop, 한산 판옥선 → 중형선 → 대장선): 구역마다 다른 배 그림, 소품 켜고 끄기, 막는 것, 빛 웅덩이.
## 같은 전장 영역(StageTheme.background_rect)에 그린 배 그림을 바꿔 끼운다 (바닥 결·먹선은 무대 StageLook 그대로).


## 구역의 배 그림 경로 (구역에 없으면 무대 것).
static func path_of(z: ZoneData, st: StageTheme) -> String:
	if z == null:
		return ""
	return z.background_path if z.background_path != "" or st == null else st.background_path


## pre: 미리 읽어 둔 배 그림 (ZonePreload, 없으면 그 자리에서 load).
static func apply(arena: Arena, z: ZoneData, st: StageTheme, pre: ZonePreload = null) -> void:
	if arena == null or z == null or st == null:
		return
	var path := path_of(z, st)
	var look := z.look if z.look else st.look
	GroundHitFx.zone_kind = z.floor_kind
	if arena.map and path != "" and ResourceLoader.exists(path):
		arena.map.texture = pre.take(path) if pre else load(path) as Texture2D
		arena.map.grade(st.floor_value, st.floor_saturation, look)  # 배마다 색 입힘 (무대 하나로 입히면 세 배가 같은 빛이 된다)
		if arena.map.material:
			(arena.map.material as ShaderMaterial).set_shader_parameter("map_px", arena.map.rect.size)
		arena.map.queue_redraw()
	if arena.edge:  # 무대 지도에 맞춘 겹침 그림(옛 도면 선): 안 쓰는 구역(겹침 0)에서는 끈다 (경복궁 월대 계단에 보라 모눈으로 비쳤다, 12-24)
		arena.edge.visible = look == null or (look.overlay_texture != null and look.overlay_alpha > 0.0)
	if arena.props:
		arena.props.visible = z.props
	var items: Array = arena.props.items if arena.props and z.props else []
	if arena.obstacles:
		var list := (st.map_blockers if z.background_path == "" else z.blockers).duplicate()
		if z.props and arena.props:
			list.append_array(Obstacles.from_props(arena.props.items, st))
		list.append_array(ZoneLandmarkData.all_blockers(z.landmarks))
		arena.obstacles.build(list)
	if arena.landmarks:
		arena.landmarks.setup(z.landmarks)
	if arena.occluders and arena.map:  # 무대 지도 구역은 무대 것, 구역 그림이면 구역 것 (둑은 없으면 무대 것)
		var own := z.background_path == ""
		if arena.bank:
			var area := z.walk_area if z.walk_area.size() >= 3 else st.walk_area  # ZoneHop._apply와 같은 걷는 영역
			arena.bank.setup(z.edge_bank if z.edge_bank else st.edge_bank, area)
		arena.occluders.setup(st.occluder if own else z.occluder, arena.map, arena.map.texture, arena.map.rect, arena.map.material, items, st, z.landmarks)
	if arena.lights and arena.map:
		arena.lights.setup(look, arena.map.rect, items, st.prop_textures, st.seed)
