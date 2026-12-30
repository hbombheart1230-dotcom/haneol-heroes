extends GdUnitTestSuite
## 실시간 3D 몸의 세모 상한 (S20 12-23: 정예 몸 하나가 19~38만이라 셋이 함께 서면 한 틀 60만, 필살 때 163~177ms 멈칫).
## 새 모델이 넘으면 tools/live3d/decimate_models.gd로 줄인다 (모습은 앞뒤 판으로 확인).
## 무늬가 뭉개지면 색을 점으로 옮기지 말고 그림을 다시 굽는다: rebake_prep.gd → rebake_albedo.py.

const MOST := 50000
## 사람과 말이 함께인 몸. 여진 기마 75000 → 76000: 손에 쥔 칼과 등의 활 소품(2742)이 더해져서 (12-30).
const RIDER := {"fg_rider": 76000}
## 원래대로 둔 몸 (12-23): 줄이면 활 당길 때 활 안쪽 면에 어두운 줄이 남는다 (그림을 다시 구워도).
const WAITING := {"yodong_archer": 153000}


func test_every_live_body_is_within_budget() -> void:
	var seen := {}
	for f in DirAccess.get_files_at("res://data/live3d"):
		var d := load("res://data/live3d/" + f) as Live3DHeroData if f.ends_with(".tres") else null
		if d == null or seen.has(d.model_path) or not ResourceLoader.exists(d.model_path):
			continue
		seen[d.model_path] = true
		var n: Node = auto_free((load(d.model_path) as PackedScene).instantiate())
		var tris := 0
		for m: Node in [n] + n.find_children("*", "MeshInstance3D", true, false):
			if m is MeshInstance3D and m.mesh is ArrayMesh:
				for s in m.mesh.get_surface_count():
					tris += m.mesh.surface_get_array_index_len(s) / 3
		var id := d.model_path.get_base_dir().get_file()
		assert_int(tris).override_failure_message("%s %d" % [id, tris]).is_between(1, WAITING.get(id, RIDER.get(id, MOST)))
	assert_int(seen.size()).is_greater(30)
