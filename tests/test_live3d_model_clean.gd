extends GdUnitTestSuite
## 실시간 3D 모델 장면이 깨끗한지 (12-16 세그폴트): 소품 장면(horn.glb)의 노드를 pack_model이 가져와 인스턴스와 같은 이름 노드가
## 두 번 저장되면, 만들 때 한 쪽이 이름 찾기 밖에 남아 지울 때 고아로 샌다 (요동 나팔수 Mesh — 뒤 시험이 signal 11로 죽었다).


func _models() -> Array:
	var out := []
	for d in DirAccess.get_directories_at("res://assets/live3d"):
		var p := "res://assets/live3d/%s/model.scn" % d
		if ResourceLoader.exists(p):
			out.append(p)
	return out


func _dup_siblings(n: Node, out: Array) -> void:
	var names := {}
	for c in n.get_children(true):
		if names.has(c.name):
			out.append(str(n.get_path()) + "/" + c.name)
		names[c.name] = true
		_dup_siblings(c, out)


func test_no_model_has_two_siblings_with_one_name() -> void:
	var bad := []
	for p in _models():
		var m: Node = (load(p) as PackedScene).instantiate()
		var dups := []
		_dup_siblings(m, dups)
		if not dups.is_empty():
			bad.append("%s %s" % [p, dups])
		m.free()
	assert_array(bad).is_empty()


func test_no_model_leaves_an_orphan_when_freed() -> void:
	var bad := []
	for p in _models():
		var ps := load(p) as PackedScene
		var before := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
		ps.instantiate().free()
		if Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) != before:
			bad.append(p)
	assert_array(bad).is_empty()
