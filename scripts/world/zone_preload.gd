class_name ZonePreload
extends RefCounted
## 다음 구역 배 그림 미리 읽기 (2026-12-02 물결 전환 멈칫): 구역 넘기 한가운데 ZoneLook.apply가 2048×3072 배 그림을
## load()로 그 자리에서 읽어 한 프레임이 73~78ms (클라우드 헤드리스, 폰 1.38초) 멈췄다. 구역에 들어서면 다음 구역 그림을
## 뒤에서(ResourceLoader 스레드) 읽어 두고, 넘길 때 take()로 받는다. 읽어 둔 것을 쥐고 있어야 캐시에서 빠지지 않는다.

var _held := {}  # 경로 → 읽은 것 (읽는 중이면 null). 배 그림(Texture2D)과 3D 모델(PackedScene)
## 비울 때 아직 읽는 중이던 부탁들: 다 읽히면(기다리지 않고) 받아서 놓는다. 비우는 자리에서 끝날 때까지 기다리면 그 틀이 멈췄다
## (S20 다시 하기: main._ready가 기본 무대 모델을 부탁하고 바로 begin_run이 다른 무대로 비움 → ~0.66초, 끊김 12-05).
static var _drain: Array[String] = []


## 뒤에서 읽기 시작 (빈 경로·없는 파일·이미 부탁한 것은 그냥 둔다).
func request(path: String) -> void:
	drain()
	if path == "" or _held.has(path) or not ResourceLoader.exists(path):
		return
	if _drain.has(path):  # 놓으려던 부탁을 다시: 새로 부탁하지 않고 그대로 이어 받는다
		_drain.erase(path)
		_held[path] = null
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


## 부탁한 것을 받아 쥔 채로 둔다 (판 내내 여러 번 쓰는 것: 3D 적 모델, EnemySprite3D.warm). 부탁 안 했으면 null.
## 아직 읽는 중이면 끝날 때까지 기다린다 (보통 판 시작에 부탁해 우두머리가 나올 땐 끝나 있다).
func keep(path: String) -> Resource:
	if not _held.has(path):
		return null
	if _held[path] == null:
		_held[path] = ResourceLoader.load_threaded_get(path)
	return _held[path]


func pending() -> Array:
	return _held.keys()


## 비운다 (무대 바뀜). 읽는 중이던 부탁도 받아서 놓는다 — 받지 않은 부탁은 엔진이 쥐고 있어 그림이 판 내내 남는다 (독립 검토 0013251c).
## 다 읽힌 것은 바로, 아직 읽는 중인 것은 _drain에 두었다가 끝나면 받는다 (기다리지 않는다).
func clear() -> void:
	for path in _held:
		if _held[path] == null:
			if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				if not _drain.has(path):
					_drain.append(path)
			else:
				ResourceLoader.load_threaded_get(path)
	_held.clear()
	drain()


## 놓으려던 부탁 가운데 다 읽힌 것을 받아서 놓는다 (읽는 중인 것은 그대로 둠, 기다리지 않음).
static func drain() -> void:
	for i in range(_drain.size() - 1, -1, -1):
		if ResourceLoader.load_threaded_get_status(_drain[i]) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			ResourceLoader.load_threaded_get(_drain[i])
			_drain.remove_at(i)
