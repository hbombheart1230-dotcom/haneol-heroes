extends RefCounted
## 실시간 3D 동작 나무 (AnimationTree, Godot 기본 기능):
##   몸: 동작마다 [동작 → TimeSeek] → Transition(섞기 blend_time) → TimeScale ─┐
##   윗몸: 같은 구조(섞기 upper_blend_time) ─────────────────────────────────┴→ Blend2(윗몸 뼈만) → 출력
## 서서 칠 때는 몸이 공격 동작, 달리며 칠 때는 몸 = 달리기 + 윗몸 = 공격 (Blend2 0 → 1).
## 동작마다 TimeSeek를 두고 Transition이 입력을 처음으로 되돌리지 않게 한다: 바꿀 때 시작 시각을 직접 준다
## (Transition의 되돌리기가 seek보다 나중이라 기술 동작을 맞닿는 칸 앞부터 틀 수 없었다).


## 쌍둥이 입력 이름 꼬리: 같은 동작을 처음부터 다시 틀 때 번갈아 써서 끝 자세 → 첫 자세가 뚝 튀지 않고 섞인다.
const AGAIN := "_again"


static func seek_param(branch: String, anim: String) -> String:
	return "parameters/%s_%s_seek/seek_request" % [branch, anim]


static func build(model: Node, d: Live3DHeroData, lib: AnimationLibrary) -> AnimationTree:
	var t := AnimationTree.new()
	t.name = "Live3DTree"
	model.add_child(t)
	t.root_node = NodePath("..")
	t.add_animation_library(&"live", lib)
	var bt := AnimationNodeBlendTree.new()
	var names: Array[String] = []
	for k in lib.get_animation_list():
		names.append(String(k))
		if bool(d.clip(String(k)).get("again", false)):
			names.append(String(k) + AGAIN)
	for branch in ["body", "upper"]:
		var tr := AnimationNodeTransition.new()
		tr.xfade_time = d.blend_time if branch == "body" else d.upper_blend_time
		tr.allow_transition_to_self = true
		for k in names:
			tr.add_input(k)
		bt.add_node(branch, tr)
		for i in names.size():
			tr.set_input_reset(i, false)
			var an := AnimationNodeAnimation.new()
			an.animation = StringName("live/%s" % names[i].trim_suffix(AGAIN))
			var node := "%s_%s" % [branch, names[i]]
			bt.add_node(node, an)
			bt.add_node(node + "_seek", AnimationNodeTimeSeek.new())
			bt.connect_node(node + "_seek", 0, node)
			bt.connect_node(branch, i, node + "_seek")
		bt.add_node(branch + "_ts", AnimationNodeTimeScale.new())
		bt.connect_node(branch + "_ts", 0, branch)
	var layer := AnimationNodeBlend2.new()
	layer.filter_enabled = true
	for bone in d.upper_bones:
		layer.set_filter_path(NodePath("%s:%s" % [d.skeleton_path, bone]), true)
	bt.add_node("layer", layer)
	bt.connect_node("layer", 0, "body_ts")
	bt.connect_node("layer", 1, "upper_ts")
	bt.connect_node("output", 0, "layer")
	t.tree_root = bt
	t.active = true
	return t
