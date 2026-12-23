extends GdUnitTestSuite
## 실시간 3D 몸의 세모 상한 (S20 12-23: 정예 몸 하나가 19~38만이라 셋이 함께 서면 한 틀 60만, 필살 때 163~177ms 멈칫).
## 새 모델이 넘으면 tools/live3d/decimate_models.gd로 줄인다 (모습은 앞뒤 판으로 확인).

const MOST := 50000
## 사람과 말이 함께인 몸.
const RIDER := {"fg_rider": 75000}
## 아직 못 줄인 몸 (12-23): 색만 점으로 옮기니 얼굴·갑옷 무늬가 뭉개져 원래대로 돌렸다. 그림을 다시 구워 줄이면 여기서 뺀다.
const WAITING := {"yodong_archer": 153000, "yodong_rider_horse": 377000, "mk_squirrel": 193000, "noryang_ninja": 90000, "noryang_ironclad": 71000, "tsushima_chief": 66000, "myeong_shadow": 54000}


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
