class_name GroundThings
extends RefCounted
## 바닥에 놓여 몸 아래 층에 그려지는 것들이 차지한 네모 (세계 좌표): 단지·탕약·화약통·엄폐·풀숲·타는 불, 서 있는 큰 소품과 표지.
## 납작한 장식(밧줄, 바퀴, 널)은 안 센다: 그것까지 피하면 들릴 땅이 없다.
## 바닥을 들어 올리는 그림(GwLiftedGround)이 이것들을 덮지 않게 묻는다. 그림만, 판정 없음.

const POTION := Vector2(66.0, 72.0)  ## 탕약 사발과 김 (BreakableField._draw_potion)


## area에 걸친 것들. main = Arena와 Breakables가 달린 노드.
static func in_area(main: Node, area: Rect2) -> Array[Rect2]:
	var all: Array[Rect2] = []
	if main == null:
		return all
	_breakables(main.get_node_or_null(^"Breakables") as BreakableField, all)
	var arena := main.get_node_or_null(^"Arena") as Arena
	if arena:
		_props(arena, all)
		if arena.hazards:
			for h in arena.hazards.get_children():
				_hazard(h, all)
	return all.filter(func(r: Rect2) -> bool: return r.intersects(area))


static func _breakables(field: BreakableField, out: Array[Rect2]) -> void:
	if field == null or field.data == null:
		return
	if field.data.texture:
		var ts := field.data.texture.get_size()
		for p in field.jars:
			out.append(StageProps.picture_rect(p, Vector2(ts.x / ts.y, 1.0) * field.data.display_height))
	for pot in field.potions:
		var size: Vector2 = POTION * field.data.heal_scale_of(pot.get("tier", 0))
		out.append(Rect2((pot.pos as Vector2) - size * Vector2(0.5, 0.65), size))


static func _props(arena: Arena, out: Array[Rect2]) -> void:
	if arena.props and arena.props.visible and arena.props.theme:
		for it in arena.props.items:
			if int(it[1]) != 2:
				continue
			var tex := arena.props.theme.prop_textures[int(it[3])]
			if arena.props.theme.solid_props.has(tex.resource_path.get_file().get_basename()):
				out.append(_body(StageProps.picture_rect(it[0], tex.get_size() * float(it[2]))))
	if arena.landmarks:
		for l in arena.landmarks.items:
			if l and l.texture:
				out.append(_body(l.rect()))


## 그림 한 장으로 놓인 것들 (납작한 것도): [그림, 네모 (세계 좌표), 그림자 진하기, 밑동, 아직 있나]. 들린 땅 위에 그대로 다시 그리는 데 쓴다 (GwSlabThings).
static func pictures(main: Node) -> Array:
	var out := []
	var arena := main.get_node_or_null(^"Arena") as Arena if main else null
	if arena and arena.props and arena.props.visible and arena.props.theme:
		var t := arena.props.theme
		for it in arena.props.items:
			if int(it[1]) == 2:
				var tex := t.prop_textures[int(it[3])]
				out.append([tex, StageProps.picture_rect(it[0], tex.get_size() * float(it[2])), t.prop_shadow, it[0], Callable()])
	if arena and arena.landmarks and arena.landmarks.visible:
		for l in arena.landmarks.items:
			if l and l.texture:
				out.append([l.texture, l.rect(), l.shadow, l.position, Callable()])
	var field := main.get_node_or_null(^"Breakables") as BreakableField if main else null
	if field and field.data and field.data.texture:
		var ts := field.data.texture.get_size()
		for p in field.jars:
			out.append([field.data.texture, StageProps.picture_rect(p, Vector2(ts.x / ts.y, 1.0) * field.data.display_height), 1.0, p, func() -> bool: return field.jars.has(p)])
	return out


## 그림 둘레의 빈 데를 뺀 몸통.
static func _body(r: Rect2) -> Rect2:
	return r.grow_individual(-r.size.x * 0.18, -r.size.y * 0.18, -r.size.x * 0.18, -r.size.y * 0.1)


static func _hazard(h: Node, out: Array[Rect2]) -> void:
	if h is GrassFire:
		var g := (h as GrassFire).grid
		var side := Vector2.ONE * g.data.cell
		for i in g.size():
			if (g.state[i] == FireGrid.State.BURNING or i == (h as GrassFire).ember):
				out.append(Rect2(g.at[i] - side * 0.5, side))
	elif h is PowderKegs:
		var k := h as PowderKegs
		for i in k.plan.at.size():
			if k.plan.alive(i):
				out.append(KegDraw.body_rect(k.data, k.plan.at[i]))
	elif h is StoneCover:
		var c := h as StoneCover
		for i in c.state.at.size():
			if not c.state.is_broken(i):
				var r := c.state.radius[i]
				out.append(Rect2(c.state.at[i] - Vector2(r, r * 2.0), Vector2(r * 2.0, r * 2.5)))
	elif h is GrassHide:
		for p in (h as GrassHide).data.patches:
			out.append(Rect2(p.x - p.z * 0.8, p.y - p.z * 0.8, p.z * 1.6, p.z * 1.6))
