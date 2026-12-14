class_name Bloom
extends RefCounted
## 빛 번짐 (BloomData): 판 시작(MainWiring, 스위치 적용 뒤)에 WorldEnvironment 하나를 붙인다. 꺼져 있으면 아무것도 안 함 (비용 0).

const PATH := "res://data/feel/bloom.tres"
const NODE := &"BloomEnv"


static func attach(m: Node, d: BloomData = null) -> WorldEnvironment:
	if d == null:
		d = load(PATH) as BloomData if ResourceLoader.exists(PATH) else null
	if m == null or d == null or not d.enabled or d.environment == null:
		return null
	var old := m.get_node_or_null(NodePath(NODE)) as WorldEnvironment
	if old:
		return old
	var w := WorldEnvironment.new()
	w.name = NODE
	w.environment = d.environment
	m.add_child(w)
	if d.hdr_2d and m.get_viewport():
		m.get_viewport().use_hdr_2d = true
	return w
