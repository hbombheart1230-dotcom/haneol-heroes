extends RefCounted
## 굽기 도구의 동작 이름 찾기·맞추기와 다른 파일 동작 가져오기 (bake_sprites.gd에서 나눔, 400줄 — 동작 같음).
## bake_sprites.gd가 같은 이름의 정적 함수로 넘겨 준다 (시험·clip_sheet·stride가 그 이름을 쓴다).


## 애니메이션 이름 찾기. src는 "a|b|c" 후보 목록일 수 있다 (앞 후보 우선).
## 후보마다 정확히 같은 이름 → 대소문자 무시 포함 순으로 찾는다 (가져오기 때 이름이 조금 바뀌는 경우).
static func find_anim(ap: AnimationPlayer, src: String, quiet: bool = false) -> String:
	for cand in src.split("|", false):
		if ap.has_animation(cand):
			return cand
		for anim_name in ap.get_animation_list():  # 가져오기 때 바뀐 이름 ("Run 2" → "Run_02")
			if normalize_name(anim_name) == normalize_name(cand):
				return anim_name
		for anim_name in ap.get_animation_list():
			if name_matches(anim_name, cand):
				return anim_name
	if not quiet:
		push_error("animation not found: %s (have %s)" % [src, ap.get_animation_list()])
	return ""


## 비교용 이름: 소문자, 영문·숫자만, 숫자 앞 0 제거 ("Run_02" = "Run 2", "Left_Slash" = "Left Slash").
static func normalize_name(n: String) -> String:
	var re := RegEx.create_from_string("[a-z]+|[0-9]+")
	var out := ""
	for m in re.search_all(n.to_lower()):
		var part := m.get_string()
		out += str(part.to_int()) if part.is_valid_int() else part
	return out


## 후보가 이름 속 어떤 단어의 앞부분이면 일치 (Running_A ← run, Soldier_Idle ← die 아님).
## 단어 = 영문자 덩어리, 낙타 표기도 나눈다 (HitReaction → hit, reaction). tools/ai3d의 name_matches와 같다.
static func name_matches(anim_name: String, cand: String) -> bool:
	var re := RegEx.create_from_string("[A-Z]?[a-z]+|[A-Z]+(?![a-z])")
	for m in re.search_all(anim_name):
		if m.get_string().to_lower().begins_with(cand.to_lower()):
			return true
	return false


## 동작이 다른 .glb에 따로 있으면 (웹에서 동작별로 받은 파일) 같은 뼈대로 보고 가져와 붙인다.
static func import_anim(ap: AnimationPlayer, from_path: String, src: String, key: String, aim: bool = false) -> String:
	if from_path.get_extension() in ["res", "tres"]:  # 다른 뼈대에서 이 뼈대로 옮겨 둔 동작 (tools/live3d/retarget_clip.gd)
		if not ap.has_animation_library(&"ext"):
			ap.add_animation_library(&"ext", AnimationLibrary.new())
		ap.get_animation_library(&"ext").add_animation(key, (load(from_path) as Animation).duplicate(true))
		return "ext/" + key
	var other: Node = (load(from_path) as PackedScene).instantiate()
	var oap := other.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var found := ""
	if oap:
		found = find_anim(oap, src, true)
		var clips := Array(oap.get_animation_list()).filter(func(n: StringName) -> bool: return n != &"RESET")
		if found == "" and clips.size() == 1:
			found = clips[0]  # 동작 하나만 든 파일이면 이름과 상관없이 그것
		if found == "":
			push_error("animation not found in %s: %s (have %s)" % [from_path, src, clips])
	var result := ""
	if found != "":
		if not ap.has_animation_library(&"ext"):
			ap.add_animation_library(&"ext", AnimationLibrary.new())
		var anim := oap.get_animation(found).duplicate(true) as Animation
		if aim:  # 뼈 축·기본 자세가 다른 뼈대: 방향을 맞춰 옮긴다 (tools/live3d/retarget_clip.gd)
			anim = _aimed(anim, ap, other, oap)
		else:
			ClipRetarget.apply(anim, ap, other)  # 다른 뼈대 파일(웹 SmartRigArmature)의 동작
		ap.get_animation_library(&"ext").add_animation(key, anim)
		result = "ext/" + key
	other.free()
	return result


## 원본 장면의 뼈대 동작을 이 모델 뼈대에 방향까지 맞춰 새로 만든다.
static func _aimed(anim: Animation, ap: AnimationPlayer, other: Node, oap: AnimationPlayer) -> Animation:
	var re: GDScript = load("res://tools/live3d/retarget_clip.gd")
	var root := ap.get_node(ap.root_node)
	var dst := root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var src := other.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var src_root := oap.get_node(oap.root_node)
	var out: Animation = re.retarget(anim, String(src_root.get_path_to(src)), src, re._model_xf(src_root, src),
		dst, re._model_xf(root, dst), 30.0, true)
	var skel := String(root.get_path_to(dst))
	for i in out.get_track_count():
		out.track_set_path(i, NodePath(skel + ":" + out.track_get_path(i).get_concatenated_subnames()))
	return out
