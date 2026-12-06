extends GdUnitTestSuite
## 자료 파일(.tres) 안 ext_resource·sub_resource id 겹침 지킴이 (18.1): 가지를 합칠 때 양쪽 줄을 다 두면
## 같은 id가 둘 생기고, Godot은 말없이 뒤의 것을 쓴다 (초충도 2 메뚜기 대형이 1장 것으로 돌아가 있던 것).

const DIRS := ["res://data/stages", "res://data/enemies", "res://data/formations"]


func _collect(dir: String, into: PackedStringArray) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() == "tres":
			into.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_collect(dir.path_join(d), into)


func test_resource_ids_are_unique_in_each_file() -> void:
	var files := PackedStringArray()
	for d in DIRS:
		_collect(d, files)
	assert_int(files.size()).is_greater(50)
	var re := RegEx.create_from_string("(?m)^\\[(?:ext|sub)_resource [^\\]\\n]* id=\"([^\"]+)\"")
	var bad := PackedStringArray()
	for p in files:
		var seen := {}
		for m in re.search_all(FileAccess.get_file_as_string(p)):
			var id := m.get_string(1)
			if seen.has(id):
				bad.append("%s: %s" % [p, id])
			seen[id] = true
	assert_array(Array(bad)).override_failure_message("같은 id가 둘: " + ", ".join(bad)).is_empty()
