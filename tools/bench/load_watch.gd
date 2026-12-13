extends RefCounted
## 벤치·측정 전용 (1물결 멈칫 12-13): 싸움이 시작된 뒤 처음 불러온 자원(캐시에 새로 들어온 경로)을 시각과 함께 찾는다.
## tools/perf/hitch_events.gd와 같은 방식 (그 디렉터리·확장자의 파일 중 시작 때 캐시에 없던 것을 매 프레임 확인).

const LOAD_DIRS := ["res://assets", "res://data", "res://scenes", "res://scripts", "res://shaders"]
const LOAD_EXT := ["gd", "tscn", "scn", "tres", "res", "png", "webp", "jpg", "ogg", "wav", "mp3", "ttf", "otf", "gdshader", "svg"]

var _paths: Array[String] = []


## 싸움 시작: 아직 캐시에 없는 경로만 쥔다.
func start() -> void:
	_paths.clear()
	for d in LOAD_DIRS:
		_walk(d)
	_paths = _paths.filter(func(p: String) -> bool: return not ResourceLoader.has_cached(p))


## 이 프레임까지 새로 캐시에 들어온 경로들.
func poll() -> PackedStringArray:
	var out := PackedStringArray()
	var rest: Array[String] = []
	for p in _paths:
		if ResourceLoader.has_cached(p):
			out.append(p)
		else:
			rest.append(p)
	if not out.is_empty():
		_paths = rest
	return out


func _walk(dir: String) -> void:
	for f in DirAccess.get_files_at(dir):
		if LOAD_EXT.has(f.get_extension()):
			_paths.append(dir.path_join(f))
	for sub in DirAccess.get_directories_at(dir):
		_walk(dir.path_join(sub))
