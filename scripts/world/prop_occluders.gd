class_name PropOccluders
extends Node2D
## 앞 가림 층 (PropOccluderData): 영웅이 큰 소품 밑동보다 위(뒤)에 서면 그 소품을 영웅 위에 반투명으로 다시 그린다.
## 지도에 그려진 소품은 지도 그림을 가림 틀로 오려(floor_grade 셰이더 use_cut, 지도와 같은 색 보정),
## 흩뿌린 그림 소품은 그 그림 그대로. 바뀔 때(켜짐·꺼짐·흐려지는 중)만 다시 그린다.
## 영웅 하나만 본다 (적은 지금처럼 늘 소품 위).

var data: PropOccluderData
var player: Node2D
## 칸마다: 세계 칸(밑동까지), 밑동 y, 그림(지도 소품이면 null → 지도), 지도 원본 칸.
var _boxes: Array[Rect2] = []
var _bases: PackedFloat32Array = PackedFloat32Array()
var _texs: Array[Texture2D] = []
var _alpha: PackedFloat32Array = PackedFloat32Array()
var _map: Node2D
var _map_tex: Texture2D
var _map_rect: Rect2
var _map_cut: CutLayer
var _prop_cut: CutLayer


func _ready() -> void:
	_map_cut = CutLayer.new()
	_map_cut.owner_layer = self
	_map_cut.use_parent_material = false
	add_child(_map_cut)
	_prop_cut = CutLayer.new()
	_prop_cut.owner_layer = self
	_prop_cut.props = true
	add_child(_prop_cut)
	set_physics_process(false)


## d가 없거나 칸이 없으면 끈다. map: 지도 층 (그림·칸·색 보정 재질), items: StageProps.scatter 결과 (흩뿌린 소품).
func setup(d: PropOccluderData, map: Node2D, map_tex: Texture2D, map_rect: Rect2, map_mat: Material, items: Array, t: StageTheme, landmarks: Array[ZoneLandmarkData] = []) -> void:
	data = d
	_boxes.clear()
	_bases.clear()
	_texs.clear()
	_map = map
	_map_tex = map_tex
	_map_rect = map_rect
	if d and d.mask and map_tex and map_rect.has_area():
		var m := (map_mat as ShaderMaterial).duplicate() as ShaderMaterial if map_mat is ShaderMaterial else null
		if m:
			m.set_shader_parameter("cut_mask", d.mask)
			m.set_shader_parameter("use_cut", true)
		_map_cut.material = m
		for b in d.boxes:
			_add(Rect2(b.x, b.y, b.z - b.x, b.w - b.y), b.w, null)
	if d and d.include_props and t:
		for it in items:
			if it[1] != 2:
				continue
			var tex: Texture2D = t.prop_textures[it[3]]
			if tex and t.solid_props.has(tex.resource_path.get_file().get_basename()):
				var p: Vector2 = it[0]
				_add(StageProps.picture_rect(p, tex.get_size() * float(it[2])), p.y, tex)
	if d:  # 구역 표지 (ZoneLandmarkData): 영웅이 밑동 뒤에 서면 흩뿌림 큰 소품처럼 반투명으로 다시 그린다
		for l in landmarks:
			if l and l.texture:
				_add(l.rect(), l.position.y, l.texture)
	_alpha = PackedFloat32Array()
	_alpha.resize(_boxes.size())
	z_index = d.z if d else 0
	set_physics_process(not _boxes.is_empty())
	_map_cut.queue_redraw()
	_prop_cut.queue_redraw()


func _add(box: Rect2, base: float, tex: Texture2D) -> void:
	_boxes.append(box)
	_bases.append(base)
	_texs.append(tex)


## 순수 계산 (시험용): 발 위치 foot이 칸 box(밑동 base) 뒤에서 그 그림에 걸치나.
static func behind(foot: Vector2, box: Rect2, base: float, d: PropOccluderData) -> bool:
	return foot.y < base and foot.y > box.position.y - d.hero_height * 0.5 \
		and foot.x > box.position.x - d.side_pad and foot.x < box.end.x + d.side_pad


func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		var main := get_parent().get_parent() if get_parent() else null
		var p: Variant = main.get("player") if main and "player" in main else null  # 풀린 것을 as로 바꾸지 않게 (test_freed_cast)
		player = p if is_instance_valid(p) and p is Node2D else null
		if player == null:
			return
	var foot := player.global_position
	var step := delta / maxf(data.fade_time, 0.001)
	var map_dirty := false
	var prop_dirty := false
	for i in _boxes.size():
		var want := data.alpha if behind(foot, _boxes[i], _bases[i], data) else 0.0
		var a := move_toward(_alpha[i], want, step * data.alpha)
		if a != _alpha[i]:
			_alpha[i] = a
			if _texs[i] == null:
				map_dirty = true
			else:
				prop_dirty = true
	if map_dirty:
		_map_cut.queue_redraw()
	if prop_dirty:
		_prop_cut.queue_redraw()


## 켜진(조금이라도 보이는) 칸 수 — 시험·그리기 비용 확인용.
func shown_count() -> int:
	var n := 0
	for a in _alpha:
		if a > 0.0:
			n += 1
	return n


class CutLayer extends Node2D:
	var owner_layer: PropOccluders
	var props := false

	func _draw() -> void:
		var o := owner_layer
		for i in o._boxes.size():
			if o._alpha[i] <= 0.0 or (o._texs[i] != null) != props:
				continue
			var box: Rect2 = o._boxes[i]
			if props:
				draw_texture_rect(o._texs[i], box, false, Color(1, 1, 1, o._alpha[i]))
				continue
			var tex_size := o._map_tex.get_size()
			var src := Rect2((box.position - o._map_rect.position) / o._map_rect.size * tex_size, box.size / o._map_rect.size * tex_size)
			draw_texture_rect_region(o._map_tex, box, src, Color(1, 1, 1, o._alpha[i]))
