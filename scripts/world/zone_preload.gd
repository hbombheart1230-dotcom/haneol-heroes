class_name ZonePreload
extends RefCounted
## 다음 구역 배 그림 미리 읽기 (2026-12-02 물결 전환 멈칫): 구역 넘기 한가운데 ZoneLook.apply가 2048×3072 배 그림을
## load()로 그 자리에서 읽어 한 프레임이 73~78ms (클라우드 헤드리스, 폰 1.38초) 멈췄다. 구역에 들어서면 다음 구역 그림을
## 뒤에서(ResourceLoader 스레드) 읽어 두고, 넘길 때 take()로 받는다. 읽어 둔 것을 쥐고 있어야 캐시에서 빠지지 않는다.

var _held := {}  # 경로 → Texture2D (읽는 중이면 null)


## 뒤에서 읽기 시작 (빈 경로·없는 파일·이미 부탁한 것은 그냥 둔다).
func request(path: String) -> void:
	if path == "" or _held.has(path) or not ResourceLoader.exists(path):
		return
	if ResourceLoader.has_cached(path):
		_held[path] = load(path)
		return
	if ResourceLoader.load_threaded_request(path) == OK:
		_held[path] = null


## 부탁한 것이면 그것을 (아직 읽는 중이면 끝날 때까지 기다림), 아니면 그 자리에서 load.
func take(path: String) -> Texture2D:
	if _held.has(path):
		var t: Texture2D = _held[path]
		_held.erase(path)
		if t == null:
			t = ResourceLoader.load_threaded_get(path) as Texture2D
		if t:
			return t
	return load(path) as Texture2D


func pending() -> Array:
	return _held.keys()


func clear() -> void:
	_held.clear()
