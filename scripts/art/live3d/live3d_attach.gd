class_name Live3DAttach
extends RefCounted
## Live3DHeroData.attachments를 모델 뼈에 붙인다 (Live3DRig.setup, 모델을 세계에 넣은 뒤).
## 뼈마다 BoneAttachment3D 하나 + 그림 판(Sprite3D) 하나. 같은 SubViewport 안이라 그리기 호출은 2D 쪽에서 늘지 않는다.
## reveal_on_giant 판(12-20 모용희 얼음 거인)은 받침(Node3D) 위에 바닥을 맞춰 두고 숨겼다가, reveal(k)로 바닥에서부터 돋운다.

const NODE_PREFIX := "Attach_"
## 모델에 남기는 돋움 판 목록 (받침 Node3D, 자료) — reveal이 찾는다.
const REVEAL_META := &"attach_reveal"
## 한 판이 다 돋는 데 쓰는 몫 (커지는 구간 0~1 중).
const REVEAL_SPAN := 0.45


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
	var reveals: Array = []
	for a: Live3DAttachData in d.attachments:
		if a == null or a.texture == null or skel.find_bone(a.bone) < 0:
			continue
		var ba := BoneAttachment3D.new()
		ba.name = NODE_PREFIX + a.bone + str(n)
		ba.bone_name = a.bone
		skel.add_child(ba)
		var s := sprite(a, skel)
		if a.reveal_on_giant:
			var base := Node3D.new()  # 받침: 판 바닥 = 받침 자리, 키우면 바닥에서부터 돋는다
			base.position = s.position
			s.position = Vector3.ZERO
			s.offset.y = float(a.texture.get_height()) * 0.5
			base.add_child(s)
			ba.add_child(base)
			reveals.append([base, a])
		else:
			ba.add_child(s)
		n += 1
	if not reveals.is_empty():
		model.set_meta(REVEAL_META, reveals)
		set_reveal(model, 0.0)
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
	s.flip_h = a.flip_h
	if a.on_top:
		s.no_depth_test = true
		s.render_priority = 1
	s.double_sided = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return s


## 적의 돋움 판을 커진 정도 k (0~1)에 맞춘다 (GiantForm._set_size, 3D 그림을 다시 붙일 때). 3D가 아니면 아무것도 안 한다.
static func reveal(e: Enemy, k: float) -> void:
	var rig := EnemySprite3D.rig_of(e) if e else null
	var pivot := MetaRef.valid(rig.get("pivot")) as Node3D if rig else null
	if pivot == null:
		return
	for m in pivot.get_children():
		set_reveal(m, k)


static func set_reveal(model: Node, k: float) -> void:
	if model == null or not model.has_meta(REVEAL_META):
		return
	for pair: Array in model.get_meta(REVEAL_META):
		var base := pair[0] as Node3D
		if not is_instance_valid(base):
			continue
		var g := grow(k, (pair[1] as Live3DAttachData).reveal_at)
		base.visible = g > 0.0
		base.scale = Vector3.ONE * maxf(g, 0.001)


## 순수 로직: 판 하나의 돋움 배율 — 제 차례(at)부터 REVEAL_SPAN 동안 0 → 1.12 → 1 (끝에 살짝 넘쳤다 자리 잡음).
static func grow(k: float, at: float) -> float:
	var u := clampf((k - at) / REVEAL_SPAN, 0.0, 1.0)
	if u <= 0.0:
		return 0.0
	return u * 1.12 / 0.8 if u < 0.8 else lerpf(1.12, 1.0, (u - 0.8) / 0.2)
