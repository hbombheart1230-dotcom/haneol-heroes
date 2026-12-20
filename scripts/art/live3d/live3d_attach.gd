class_name Live3DAttach
extends RefCounted
## Live3DHeroData.attachments를 모델 뼈에 붙인다 (Live3DRig.setup, 모델을 세계에 넣은 뒤).
## 뼈마다 BoneAttachment3D 하나 + 그림 판(Sprite3D) 하나. 같은 SubViewport 안이라 그리기 호출은 2D 쪽에서 늘지 않는다.

const NODE_PREFIX := "Attach_"


## 붙인 판 수 (시험용). 뼈대·뼈가 없으면 그 항목은 건너뛴다.
static func apply(model: Node3D, d: Live3DHeroData) -> int:
	if model == null or d == null or d.attachments.is_empty():
		return 0
	var skel := model.get_node_or_null(d.skeleton_path) as Skeleton3D
	if skel == null:
		var found := model.find_children("*", "Skeleton3D", true, false)
		skel = found[0] as Skeleton3D if not found.is_empty() else null
	if skel == null:
		return 0
	var n := 0
	for a: Live3DAttachData in d.attachments:
		if a == null or a.texture == null or skel.find_bone(a.bone) < 0:
			continue
		var ba := BoneAttachment3D.new()
		ba.name = NODE_PREFIX + a.bone + str(n)
		ba.bone_name = a.bone
		skel.add_child(ba)
		ba.add_child(sprite(a, skel))
		n += 1
	return n


## 그림 판: 높이 a.height (뼈대 배율을 되돌려 세계 m 그대로), 투명은 섞기, 양면.
static func sprite(a: Live3DAttachData, skel: Skeleton3D = null) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = a.texture
	var k := skel.global_transform.basis.get_scale().y if skel and skel.is_inside_tree() else 1.0
	s.pixel_size = a.height / maxf(float(a.texture.get_height()), 1.0) / maxf(k, 0.0001)
	s.position = a.offset / maxf(k, 0.0001)
	s.rotation_degrees = a.rotation_degrees
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y if a.face_camera_y else BaseMaterial3D.BILLBOARD_DISABLED
	s.shaded = a.shaded
	s.double_sided = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return s
