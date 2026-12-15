extends GdUnitTestSuite
## 3D 모델이 내보내기에서 빠지는 파일에 기대지 않는지 (12-15 S20: 칼·창 소품 장면이 assets/models/*에 있어
## 정예 6종이 폰에서만 "모델을 못 읽음 → 구운 그림" + 등장 멈칫 280~300ms. PC·lane은 파일이 있어 못 잡았다).
## Android 내보내기 설정의 exclude_filter를 그대로 읽어, 모든 3D 설정이 가리키는 모델의 의존(끝까지)을 맞춰 본다.

const PRESETS := "res://export_presets.cfg"


func test_live3d_models_only_use_exported_files() -> void:
	var excl := _android_excludes()
	assert_bool(excl.has("assets/models/*")).override_failure_message("exclude_filter를 못 읽음").is_true()
	var bad: Array = []
	var n := 0
	for f in DirAccess.get_files_at("res://data/live3d"):
		if not f.ends_with(".tres"):
			continue
		var d := load("res://data/live3d/" + f) as Live3DHeroData
		if d == null or d.model_path == "" or not ResourceLoader.exists(d.model_path):
			continue
		n += 1
		_walk(d.model_path, {}, excl, bad)
		for c in d.clips:  # 동작 파일도
			var cf := String((c as Dictionary).get("file", ""))
			if cf != "":
				_walk(cf, {}, excl, bad)
	assert_int(n).is_greater(40)
	assert_array(bad).override_failure_message("내보내기에서 빠지는 파일에 기댐: %s" % [bad]).is_empty()


func _walk(path: String, seen: Dictionary, excl: PackedStringArray, bad: Array) -> void:
	if seen.has(path):
		return
	seen[path] = true
	for e in excl:
		if path.trim_prefix("res://").match(e):
			bad.append(path)
	# 파일이 있어야 (12-15 뿔나팔: glb 가져오기가 뽑은 그림 jpg를 커밋에서 빠뜨림 → PC엔 있고 lane·폰엔 없음.
	# lane은 커밋된 파일만 받으니 여기서 없음으로 잡힌다)
	if not FileAccess.file_exists(path):  # 원본 파일 자체 (.import만 남아도 ResourceLoader.exists는 참이라 그것으론 못 잡음)
		bad.append(path + " (없음)")
	for dep in ResourceLoader.get_dependencies(path):
		var p := dep.get_slice("::", 2) if dep.contains("::") else dep
		if p.begins_with("uid://"):
			p = ResourceUID.get_id_path(ResourceUID.text_to_id(p))
		if p != "":
			_walk(p, seen, excl, bad)


## export_presets.cfg의 Android 설정 exclude_filter (쉼표로 나눈 무늬).
func _android_excludes() -> PackedStringArray:
	var cfg := ConfigFile.new()
	cfg.load(PRESETS)
	for s in cfg.get_sections():
		if s.ends_with(".options") or not cfg.has_section_key(s, "platform"):
			continue
		if String(cfg.get_value(s, "platform")) == "Android":
			var out := PackedStringArray()
			for part in String(cfg.get_value(s, "exclude_filter", "")).split(","):
				if part.strip_edges() != "":
					out.append(part.strip_edges())
			return out
	return PackedStringArray()
